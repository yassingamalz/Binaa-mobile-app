#!/usr/bin/env python3
"""BK-120: uploads built content bundles to Supabase and imports them.

Run from the repository root, after publish.py (Python 3.9+, standard library only):
    python3 tool/content/upload.py ACT-ODD_OBJECT-0002@1 --dry-run
    python3 tool/content/upload.py ACT-ODD_OBJECT-0002@1 [MORE ...] [--out DIR]
    python3 tool/content/upload.py --all

Environment (never a file or an argument, never printed):
    SUPABASE_URL                project URL, https (http only for this machine)
    SUPABASE_SERVICE_ROLE_KEY   server-side key: service_role JWT, or a secret
                                API key [Unverified on a real project]

Steps:
  1. checks every bundle <out>/bundles/<activityId>@<version>.json and its files
     <out>/storage/global/<sha256>.<ext>: format, config hash, review status
     "approved", no TTS, size and sha256 of each file. Nothing is sent when one
     bundle fails;
  2. uploads each file to the private bucket content-media under the same path,
     without overwriting. A file that is already there with the same size is skipped
     (the name is the content hash);
  3. calls public.import_content_bundle(p_bundle) once per bundle, only after all
     its files are stored. The import answers "imported" (version in review, W10
     follows) or "unchanged".
Running it again is safe. Network errors, timeouts, HTTP 408, 429 and 5xx are
retried (--attempts, waiting 1, 2, 4 ... seconds). Redirects are refused, so the
key never reaches another host.

--dry-run does step 1 only, sends nothing and needs no environment.
Exit code: 0 done, 1 refused or failed, 2 wrong arguments or missing environment.
"""
from __future__ import annotations

import argparse
import hashlib
import http.client
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import publish  # noqa: E402

ENV_URL = "SUPABASE_URL"
ENV_KEY = "SUPABASE_SERVICE_ROLE_KEY"
BUCKET = "content-media"
MIME = {".webp": "image/webp", ".png": "image/png", ".mp3": "audio/mpeg", ".m4a": "audio/mp4"}
BUNDLE_NAME = re.compile(r"ACT-[A-Z0-9_]+-[0-9]{4}@[1-9][0-9]*")
STORAGE_PATH = re.compile(r"global/([0-9a-f]{64})(\.[a-z0-9]+)")
LOCAL_HOSTS = ("localhost", "127.0.0.1", "::1")
RETRY_STATUS = (408, 429, 500, 502, 503, 504)


class UploadError(Exception):
    """The upload cannot start or go on; the message says why."""


class ConfigError(Exception):
    """The environment is missing or unusable."""


# --------------------------------------------------------------------------
# Step 1: local checks


def _sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def read_file(out: str, storage_path: str, sha256: str, size: int) -> bytes:
    """The bytes of one stored file; raises when they are not what the bundle says."""
    path = os.path.join(out, "storage", *storage_path.split("/"))
    try:
        with open(path, "rb") as f:
            data = f.read()
    except OSError:
        raise UploadError(f"storage/{storage_path} is missing: run publish.py again") from None
    if len(data) != size or _sha256(data) != sha256:
        raise UploadError(f"storage/{storage_path} does not match its hash and size: run publish.py again")
    return data


def load_bundle(out: str, name: str) -> dict:
    """Reads and checks one bundle and its files."""
    if not BUNDLE_NAME.fullmatch(name):
        raise UploadError(f"{name}: expected <activityId>@<version>, e.g. ACT-ODD_OBJECT-0002@1")
    try:
        with open(os.path.join(out, "bundles", name + ".json"), encoding="utf-8") as f:
            bundle = json.load(f)
    except OSError:
        raise UploadError(f"{name}: no bundle in {os.path.join(out, 'bundles')}; run publish.py first") from None
    except ValueError:
        raise UploadError(f"{name}: the bundle is not valid JSON") from None
    try:
        _check_bundle(out, name, bundle)
    except (KeyError, TypeError, AttributeError) as e:
        raise UploadError(f"{name}: not a content bundle ({type(e).__name__}: {e})") from None
    return bundle


def _check_bundle(out: str, name: str, bundle: dict) -> None:
    activity = bundle["activity"]
    if bundle["bundleFormat"] != publish.BUNDLE_FORMAT:
        raise UploadError(f"{name}: unsupported bundleFormat {bundle['bundleFormat']}")
    if not (name == f"{bundle['activityId']}@{bundle['version']}" == f"{activity['activityId']}@{activity['version']}"):
        raise UploadError(f"{name}: the activity ID or version inside the bundle is different")
    if bundle["configSha256"] != _sha256(publish.canonical_json(activity).encode("utf-8")):
        raise UploadError(f"{name}: configSha256 does not match the activity")
    if activity["review"]["status"] != "approved":
        raise UploadError(f"{name}: only approved activities are uploaded (FR-LIB-10, NFR-CONT-01)")
    for a in bundle["assets"]:
        if a["audioOrigin"] == "tts":
            raise UploadError(f"{name}: {a['file']} is TTS audio (NFR-CONT-04, D18)")
        m = STORAGE_PATH.fullmatch(a["storagePath"])
        if not m or m[1] != a["sha256"] or m[2] not in MIME:
            raise UploadError(f"{name}: bad storagePath for {a['file']}")
        read_file(out, a["storagePath"], a["sha256"], a["bytes"])


# --------------------------------------------------------------------------
# HTTP


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def _message(body: bytes) -> str:
    """Short error text of a Storage or PostgREST answer."""
    try:
        data = json.loads(body.decode("utf-8"))
        parts = [str(data[k]) for k in ("code", "error", "message") if data.get(k)]
    except (ValueError, AttributeError):
        return ""
    return " ".join(": ".join(parts).split())[:300]


class Client:
    def __init__(self, url: str, key: str, attempts: int = 5, timeout: float = 60, sleep=time.sleep):
        self._url = url
        self._key = key
        self._attempts = attempts
        self._timeout = timeout
        self._sleep = sleep
        handlers = [_NoRedirect]
        if url.startswith("http:"):  # this machine only: never through a proxy in clear text
            handlers.append(urllib.request.ProxyHandler({}))
        self._opener = urllib.request.build_opener(*handlers)

    @classmethod
    def from_env(cls, env, **options) -> "Client":
        url, key = env.get(ENV_URL, "").strip(), env.get(ENV_KEY, "").strip()
        missing = [n for n, value in ((ENV_URL, url), (ENV_KEY, key)) if not value]
        if missing:
            raise ConfigError(f"environment variable(s) not set: {', '.join(missing)}")
        try:
            u = urllib.parse.urlsplit(url)
            host, _ = u.hostname, u.port
        except ValueError:
            host = None
        if not host or u.username or u.password or u.path not in ("", "/") or u.query or u.fragment:
            raise ConfigError(f"{ENV_URL} must be the plain project URL, https://<host>")
        if u.scheme != "https" and not (u.scheme == "http" and host in LOCAL_HOSTS):
            raise ConfigError(f"{ENV_URL} must use https")
        if not re.fullmatch(r"[!-~]+", key):
            raise ConfigError(f"{ENV_KEY} has spaces or characters a key cannot have")
        return cls(f"{u.scheme}://{u.netloc}", key, **options)

    def scrub(self, text: str) -> str:
        """Defence in depth: an answer or error text never shows the key or the URL."""
        for secret in (self._key, self._url, urllib.parse.urlsplit(self._url).netloc):
            text = text.replace(secret, "***")
        return text

    def request(self, method: str, path: str, data: bytes | None = None, headers: dict | None = None):
        """(status, headers, body); retries what can be temporary."""
        all_headers = {"apikey": self._key, **(headers or {})}
        # A secret API key (sb_secret_...) is not a JWT and goes in apikey only.
        if self._key.startswith("eyJ"):
            all_headers["Authorization"] = f"Bearer {self._key}"
        what = f"{method} {path}"
        for attempt in range(1, self._attempts + 1):
            req = urllib.request.Request(self._url + path, data=data, headers=all_headers, method=method)
            try:
                with self._opener.open(req, timeout=self._timeout) as r:
                    return r.status, r.headers, r.read()
            except urllib.error.HTTPError as e:
                try:
                    body = e.read()
                except (OSError, http.client.HTTPException):
                    body = b""
                e.close()
                if 300 <= e.code < 400:
                    raise UploadError(f"{what}: the server answered with a redirect; check {ENV_URL}") from None
                if e.code not in RETRY_STATUS:
                    return e.code, e.headers, body
                problem = f"HTTP {e.code} {_message(body)}".strip()
            except (OSError, http.client.HTTPException) as e:  # URLError and timeouts are OSError
                reason = getattr(e, "reason", None) or e
                problem = f"{type(reason).__name__}: {reason}"
            problem = self.scrub(problem)
            if attempt == self._attempts:
                break
            wait = 2 ** (attempt - 1)
            print(f"  {what}: {problem}; retry {attempt}/{self._attempts - 1} in {wait} s", file=sys.stderr)
            self._sleep(wait)
        raise UploadError(f"{what}: {problem} (gave up after {self._attempts} attempts)")

    def _fail(self, what: str, status: int, body: bytes) -> UploadError:
        hint = f" (check {ENV_KEY})" if status in (401, 403) else ""
        return UploadError(self.scrub(f"{what}: HTTP {status} {_message(body)}".rstrip()) + hint)

    # -- Storage ------------------------------------------------------------

    def stored_size(self, storage_path: str) -> int | None:
        """Size of the stored file, None when it is not there, -1 when unknown."""
        path = f"/storage/v1/object/{BUCKET}/{storage_path}"
        status, headers, body = self.request("HEAD", path)
        if status == 200:
            length = headers.get("Content-Length") or ""
            return int(length) if length.isdigit() else -1
        # Storage answers 400 or 404 for a missing object; a real problem shows on upload.
        if status in (400, 404):
            return None
        raise self._fail(f"look up {storage_path}", status, body)

    def put(self, storage_path: str, data: bytes) -> bool:
        """Stores one file; False when it was already there."""
        size = self.stored_size(storage_path)
        if size is None:
            status, _, body = self.request(
                "POST",
                f"/storage/v1/object/{BUCKET}/{storage_path}",
                data,
                {
                    "Content-Type": MIME[os.path.splitext(storage_path)[1]],
                    "Cache-Control": "max-age=31536000",
                    "x-upsert": "false",
                },
            )
            if status in (200, 201):
                return True
            # Stored meanwhile: another run, or a first attempt whose answer was lost.
            if not (status == 409 or (status == 400 and _is_duplicate(body))):
                raise self._fail(f"upload {storage_path}", status, body)
            size = self.stored_size(storage_path)
        if size not in (-1, len(data)):
            raise UploadError(
                f"{storage_path} is already stored with another size ({size} instead of {len(data)} bytes): "
                "remove the broken file from the bucket by hand"
            )
        return False

    # -- Import -------------------------------------------------------------

    def import_bundle(self, bundle: dict) -> str:
        body = json.dumps({"p_bundle": bundle}, ensure_ascii=False).encode("utf-8")
        name = f"{bundle['activityId']}@{bundle['version']}"
        status, _, answer = self.request(
            "POST", "/rest/v1/rpc/import_content_bundle", body, {"Content-Type": "application/json"}
        )
        if status != 200:
            raise self._fail(f"import {name}", status, answer)
        try:
            result = json.loads(answer.decode("utf-8"))
            ok = (result["activityId"], result["version"]) == (bundle["activityId"], bundle["version"])
            if ok and result["status"] in ("imported", "unchanged"):
                return result["status"]
        except (ValueError, KeyError, TypeError):
            pass
        raise UploadError(f"import {name}: unexpected answer from the server")


def _is_duplicate(body: bytes) -> bool:
    """Older Storage versions answer HTTP 400 with statusCode "409" in the body."""
    try:
        data = json.loads(body.decode("utf-8"))
        return str(data.get("statusCode")) == "409" or data.get("error") == "Duplicate"
    except (ValueError, AttributeError):
        return False


# --------------------------------------------------------------------------
# Run


def all_bundles(out: str) -> list[str]:
    folder = os.path.join(out, "bundles")
    names = sorted(f[:-5] for f in os.listdir(folder) if f.endswith(".json")) if os.path.isdir(folder) else []
    if not names:
        raise UploadError(f"no bundle in {folder}; run publish.py first")
    return names


def upload(names: list[str], out: str, client: Client | None) -> None:
    """Checks all bundles, then uploads and imports them. No client: dry run."""
    bundles = [load_bundle(out, n) for n in dict.fromkeys(names)]
    done: set[str] = set()
    for bundle in bundles:
        name = f"{bundle['activityId']}@{bundle['version']}"
        new = present = sent = 0
        for a in bundle["assets"]:
            path = a["storagePath"]
            if path in done:
                continue
            done.add(path)
            data = read_file(out, path, a["sha256"], a["bytes"])
            if client is None:
                print(f"  would upload {path} ({a['file']}, {len(data)} bytes)")
                new, sent = new + 1, sent + len(data)
            elif client.put(path, data):
                print(f"  uploaded {path} ({a['file']}, {len(data)} bytes)")
                new, sent = new + 1, sent + len(data)
            else:
                present += 1
        if client is None:
            print(f"{name}: checked; would upload up to {new} file(s), {sent} bytes, then import")
        else:
            print(f"{name}: {new} file(s) uploaded, {present} already there; {client.import_bundle(bundle)}")


def main(argv: list[str] | None = None, env=None) -> int:
    ap = argparse.ArgumentParser(
        description="Upload built content bundles to Supabase and import them (BK-120).",
        epilog=f"Set {ENV_URL} and {ENV_KEY} in the environment (not needed with --dry-run).",
    )
    ap.add_argument("bundles", nargs="*", metavar="ACTIVITY@VERSION", help="bundles to upload, e.g. ACT-ODD_OBJECT-0002@1")
    ap.add_argument("--all", action="store_true", help="every bundle in the output folder")
    ap.add_argument("--out", default=publish.DEFAULT_OUT, help="folder written by publish.py (default: build/content-bundles)")
    ap.add_argument("--dry-run", action="store_true", help="check the bundles and files, send nothing")
    ap.add_argument("--attempts", type=int, default=5, choices=range(1, 11), metavar="1-10", help="attempts per request (default 5)")
    args = ap.parse_args(argv)
    if bool(args.bundles) == args.all:
        ap.error("give one or more ACTIVITY@VERSION, or --all")
    try:
        client = None if args.dry_run else Client.from_env(os.environ if env is None else env, attempts=args.attempts)
        upload(all_bundles(args.out) if args.all else args.bundles, args.out, client)
    except ConfigError as e:
        print(f"STOPPED: {e}. Nothing was sent.", file=sys.stderr)
        return 2
    except UploadError as e:
        print(f"FAILED: {e}", file=sys.stderr)
        return 1
    if args.dry_run:
        print("Dry run: nothing was sent.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
