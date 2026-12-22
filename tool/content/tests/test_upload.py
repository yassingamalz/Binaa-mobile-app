"""BK-120: tool/content/upload.py against a fake Supabase server on 127.0.0.1.

No real server is contacted. Bundles and the key are fictional.
"""
from __future__ import annotations

import contextlib
import hashlib
import http.server
import io
import json
import os
import shutil
import sys
import tempfile
import threading
import unittest
import unittest.mock

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import publish  # noqa: E402
import upload as u  # noqa: E402

FAKE_KEY = "fictional-test-key"
OBJECT = "/storage/v1/object/content-media/"
RPC = "/rest/v1/rpc/import_content_bundle"
NAME = "ACT-FICTIONAL-0901@1"


class FakeSupabase(http.server.ThreadingHTTPServer):
    daemon_threads = True

    def __init__(self):
        super().__init__(("127.0.0.1", 0), Handler)
        self.objects: dict[str, bytes] = {}
        self.types: dict[str, str] = {}
        self.imported: dict[tuple, dict] = {}
        self.log: list[tuple[str, str]] = []
        self.auth: list[tuple] = []
        # Answers given instead of the normal one, first in first out:
        # (method, status, body); status 0 closes the connection without an answer,
        # status -1 does the work and then closes the connection (lost answer).
        self.faults: list[tuple] = []
        self.legacy_duplicate = False
        self.hide_once: set[str] = set()

    @property
    def url(self) -> str:
        return f"http://127.0.0.1:{self.server_address[1]}"

    def handle_error(self, request, client_address):
        pass


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def answer(self, status: int, body=b"", headers=()):
        if not isinstance(body, bytes):
            body = json.dumps(body).encode()
        self.send_response(status)
        for k, value in headers:
            self.send_header(k, value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def handle_all(self):
        s: FakeSupabase = self.server
        data = self.rfile.read(int(self.headers.get("Content-Length") or 0))
        s.log.append((self.command, self.path))
        s.auth.append((self.headers.get("apikey"), self.headers.get("Authorization")))
        lost = False
        if s.faults and s.faults[0][0] == self.command:
            _, status, body = s.faults.pop(0)
            if status == 0:
                self.close_connection = True
                return
            if status == -1:
                lost = True
            else:
                headers = [("Location", s.url + "/elsewhere")] if 300 <= status < 400 else []
                self.answer(status, body, headers)
                return
        result = self.work(s, data)
        if lost:
            self.close_connection = True
            return
        self.answer(*result)

    def work(self, s: FakeSupabase, data: bytes):
        if self.headers.get("apikey") != FAKE_KEY and not (self.headers.get("apikey") or "").startswith("eyJ"):
            return 401, {"message": "Invalid API key"}
        if self.path.startswith(OBJECT):
            name = self.path[len(OBJECT):]
            if self.command == "HEAD":
                if name in s.hide_once:
                    s.hide_once.discard(name)
                    return 404, b""
                return (200, s.objects[name]) if name in s.objects else (400, b"")
            if self.headers.get("x-upsert") != "false":
                return 500, {"message": "the test expects no overwrite"}
            if name in s.objects:
                body = {"statusCode": "409", "error": "Duplicate", "message": "The resource already exists"}
                return (400 if s.legacy_duplicate else 409), body
            s.objects[name] = data
            s.types[name] = self.headers.get("Content-Type")
            return 200, {"Key": "content-media/" + name}
        if self.path == RPC and self.command == "POST":
            bundle = json.loads(data)["p_bundle"]
            for a in bundle["assets"]:
                if a["storagePath"] not in s.objects:
                    return 400, {"code": "TEST", "message": "imported before its files"}
            key = (bundle["activityId"], bundle["version"])
            status = "unchanged" if key in s.imported else "imported"
            s.imported[key] = bundle
            return 200, {"status": status, "activityId": key[0], "version": key[1]}
        return 404, {"message": "not found"}

    do_GET = do_HEAD = do_POST = do_PUT = handle_all


def make_bundle(out: str, name: str = NAME, files=(b"fictional picture 1", b"fictional picture 2"), **changes) -> dict:
    activity_id, version = name.split("@")
    activity = {"activityId": activity_id, "version": int(version), "review": {"status": "approved"}, "note": "نص تجريبي"}
    activity.update(changes)
    assets = []
    for i, data in enumerate(files):
        sha = hashlib.sha256(data).hexdigest()
        ext = ".mp3" if data.startswith(b"audio") else ".webp"
        path = os.path.join(out, "storage", "global", sha + ext)
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "wb") as f:
            f.write(data)
        assets.append({"file": f"shared/images/test/{i}{ext}", "storagePath": f"global/{sha}{ext}", "sha256": sha,
                       "bytes": len(data), "audioOrigin": "recorded" if ext == ".mp3" else None})
    bundle = {"bundleFormat": 1, "activityId": activity_id, "version": int(version), "activity": activity,
              "configSha256": hashlib.sha256(publish.canonical_json(activity).encode()).hexdigest(), "assets": assets}
    save(out, name, bundle)
    return bundle


def save(out: str, name: str, bundle) -> None:
    os.makedirs(os.path.join(out, "bundles"), exist_ok=True)
    with open(os.path.join(out, "bundles", name + ".json"), "w", encoding="utf-8") as f:
        json.dump(bundle, f, ensure_ascii=False)


class UploadCase(unittest.TestCase):
    def setUp(self):
        self.out = tempfile.mkdtemp(prefix="upload-")
        self.addCleanup(shutil.rmtree, self.out, True)
        self.server = FakeSupabase()
        # Short poll: shutdown() waits for it.
        threading.Thread(target=self.server.serve_forever, args=(0.01,), daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)
        self.waits: list[float] = []
        patcher = unittest.mock.patch.object(u.Client.__init__, "__defaults__", (5, 10, self.waits.append))
        patcher.start()
        self.addCleanup(patcher.stop)

    def run_cli(self, *args: str, env=None) -> int:
        env = {u.ENV_URL: self.server.url, u.ENV_KEY: FAKE_KEY} if env is None else env
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf), contextlib.redirect_stderr(buf):
            try:
                code = u.main([*args, "--out", self.out], env=env)
            except SystemExit as e:
                code = e.code
        self.text = buf.getvalue()
        for secret in (FAKE_KEY, self.server.url):
            self.assertNotIn(secret, self.text)
        return code

    def methods(self) -> list[str]:
        return [m if p.startswith(OBJECT) else "RPC" for m, p in self.server.log]


class Upload(UploadCase):
    def test_uploads_files_then_imports(self):
        bundle = make_bundle(self.out, files=(b"fictional picture", b"audio fictional"))
        self.assertEqual(self.run_cli(NAME), 0, self.text)
        self.assertEqual(self.methods(), ["HEAD", "POST", "HEAD", "POST", "RPC"])
        self.assertEqual(self.server.objects, {a["storagePath"]: d for a, d in zip(bundle["assets"], (b"fictional picture", b"audio fictional"))})
        self.assertEqual(sorted(self.server.types.values()), ["audio/mpeg", "image/webp"])
        self.assertEqual(self.server.imported[("ACT-FICTIONAL-0901", 1)], bundle)
        self.assertIn("2 file(s) uploaded, 0 already there; imported", self.text)

    def test_second_run_skips_files(self):
        make_bundle(self.out)
        self.run_cli(NAME)
        self.server.log.clear()
        self.assertEqual(self.run_cli(NAME), 0, self.text)
        self.assertEqual(self.methods(), ["HEAD", "HEAD", "RPC"])
        self.assertIn("0 file(s) uploaded, 2 already there; unchanged", self.text)

    def test_all_uploads_a_shared_file_once(self):
        make_bundle(self.out)
        make_bundle(self.out, "ACT-FICTIONAL-0902@3")
        self.assertEqual(self.run_cli("--all"), 0, self.text)
        self.assertEqual(self.methods(), ["HEAD", "POST", "HEAD", "POST", "RPC", "RPC"])
        self.assertEqual(set(self.server.imported), {("ACT-FICTIONAL-0901", 1), ("ACT-FICTIONAL-0902", 3)})

    def test_g3_fixture_bundle(self):
        name = f"{publish.G3_ACTIVITY}@1"
        with open(os.path.join(publish.G3_BUNDLES, name + ".json"), encoding="utf-8") as f:
            bundle = json.load(f)
        save(self.out, name, bundle)
        os.makedirs(os.path.join(self.out, "storage", "global"))
        for a in bundle["assets"]:
            shutil.copyfile(os.path.join(publish.REPO, "content", a["file"]), os.path.join(self.out, "storage", a["storagePath"]))
        self.assertEqual(self.run_cli(name), 0, self.text)
        self.assertEqual(self.server.imported[(publish.G3_ACTIVITY, 1)], bundle)
        self.assertEqual({p: hashlib.sha256(d).hexdigest() for p, d in self.server.objects.items()},
                         {a["storagePath"]: a["sha256"] for a in bundle["assets"]})

    def test_dry_run_sends_nothing_and_needs_no_environment(self):
        make_bundle(self.out)
        self.assertEqual(self.run_cli(NAME, "--dry-run", env={}), 0, self.text)
        self.assertEqual(self.server.log, [])
        self.assertIn("nothing was sent", self.text)

    def test_dry_run_still_checks(self):
        make_bundle(self.out, review={"status": "draft"})
        self.assertEqual(self.run_cli(NAME, "--dry-run", env={}), 1)

    def test_key_headers(self):
        make_bundle(self.out, files=())
        self.run_cli(NAME)
        self.assertEqual(self.server.auth, [(FAKE_KEY, None)])
        self.server.auth.clear()
        jwt_like = "eyJ-fictional"
        self.run_cli(NAME, env={u.ENV_URL: self.server.url + "/", u.ENV_KEY: jwt_like + "\n"})
        self.assertEqual(self.server.auth, [(jwt_like, "Bearer " + jwt_like)])


class Refusals(UploadCase):
    """Local checks: nothing reaches the server."""

    def assert_refused(self, *args: str, text: str) -> None:
        self.assertEqual(self.run_cli(*(args or (NAME,))), 1, self.text)
        self.assertIn(text, self.text)
        self.assertEqual(self.server.log, [])

    def test_changed_file(self):
        bundle = make_bundle(self.out)
        path = os.path.join(self.out, "storage", *bundle["assets"][1]["storagePath"].split("/"))
        with open(path, "wb") as f:
            f.write(b"fictional picture X")  # same size, other bytes
        self.assert_refused(text="does not match its hash")

    def test_missing_file(self):
        bundle = make_bundle(self.out)
        os.remove(os.path.join(self.out, "storage", *bundle["assets"][0]["storagePath"].split("/")))
        self.assert_refused(text="is missing")

    def test_one_bad_bundle_stops_all(self):
        make_bundle(self.out)
        make_bundle(self.out, "ACT-FICTIONAL-0902@1", review={"status": "in_review"})
        self.assert_refused("--all", text="only approved")

    def test_bad_bundles(self):
        def change(key, value):
            return lambda b: b.__setitem__(key, value)

        def asset(key, value):
            return lambda b: b["assets"][0].__setitem__(key, value)

        cases = {
            "unsupported bundleFormat": change("bundleFormat", 2),
            "is different": change("version", 2),
            "configSha256": change("configSha256", "0" * 64),
            "not a content bundle": change("assets", None),
            "TTS": asset("audioOrigin", "tts"),
            "bad storagePath": asset("storagePath", "global/../../secret.webp"),
        }
        for text, mutate in cases.items():
            with self.subTest(text):
                bundle = make_bundle(self.out)
                mutate(bundle)
                save(self.out, NAME, bundle)
                self.assert_refused(text=text)

    def test_names(self):
        self.assert_refused(NAME, text="run publish.py first")
        self.assert_refused("--all", text="run publish.py first")
        self.assert_refused("../../x@1", text="expected <activityId>@<version>")
        self.assertEqual(self.run_cli(), 2)
        self.assertEqual(self.run_cli(NAME, "--all"), 2)


class Environment(UploadCase):
    def test_missing_or_bad_environment_stops(self):
        make_bundle(self.out)
        good = {u.ENV_URL: self.server.url, u.ENV_KEY: FAKE_KEY}
        cases = [
            ({}, f"{u.ENV_URL}, {u.ENV_KEY}"),
            ({**good, u.ENV_KEY: " "}, u.ENV_KEY),
            ({**good, u.ENV_KEY: "two words"}, u.ENV_KEY),
            ({**good, u.ENV_URL: "http://project.example.test"}, "https"),
            ({**good, u.ENV_URL: "https://user:pw@project.example.test"}, "plain project URL"),
            ({**good, u.ENV_URL: "https://project.example.test/rest/v1"}, "plain project URL"),
            ({**good, u.ENV_URL: "https://project.example.test:port"}, "plain project URL"),
            ({**good, u.ENV_URL: "project"}, "plain project URL"),
        ]
        for env, text in cases:
            with self.subTest(text=text, names=sorted(env)):
                self.assertEqual(self.run_cli(NAME, env=env), 2)
                self.assertIn(text, self.text)
                self.assertIn("Nothing was sent", self.text)
                self.assertNotIn("example.test", self.text)
        self.assertEqual(self.server.log, [])


class Failures(UploadCase):
    def test_temporary_errors_are_retried(self):
        make_bundle(self.out, files=(b"fictional picture",))
        self.server.faults = [("HEAD", 503, b""), ("HEAD", 0, b""), ("POST", 429, {"message": "slow down"}), ("POST", 0, b"")]
        self.assertEqual(self.run_cli(NAME), 0, self.text)
        self.assertEqual(self.waits, [1, 2, 1, 2])
        self.assertEqual(self.methods(), ["HEAD"] * 3 + ["POST"] * 3 + ["RPC"])

    def test_lost_answers_do_not_fail(self):
        """The upload and the import were done but the answer was lost: the retry sees that."""
        for legacy in (False, True):
            with self.subTest(legacy=legacy):
                self.server.legacy_duplicate = legacy
                self.server.objects.clear()
                self.server.imported.clear()
                make_bundle(self.out, files=(b"fictional picture",))
                self.server.faults = [("POST", -1, b"")]
                self.assertEqual(self.run_cli(NAME), 0, self.text)
                self.assertIn("1 already there; imported", self.text)
        self.server.faults = [("POST", -1, b"")]
        self.server.imported.clear()
        self.assertEqual(self.run_cli(NAME), 0, self.text)
        self.assertIn("unchanged", self.text)

    def test_gives_up(self):
        make_bundle(self.out)
        self.server.faults = [("HEAD", 503, b"")] * 9
        self.assertEqual(self.run_cli(NAME, "--attempts", "3"), 1)
        self.assertEqual(len(self.server.log), 3)
        self.assertIn("gave up after 3 attempts", self.text)

    def test_no_server(self):
        make_bundle(self.out)
        with unittest.mock.patch("urllib.request.OpenerDirector.open", side_effect=ConnectionRefusedError("refused")):
            self.assertEqual(self.run_cli(NAME, "--attempts", "2"), 1)
        self.assertEqual(self.waits, [1])

    def test_failed_upload_does_not_import(self):
        make_bundle(self.out)
        self.server.faults = [("HEAD", 400, b""), ("POST", 403, {"error": "Unauthorized", "message": f"bad {FAKE_KEY}"})]
        self.assertEqual(self.run_cli(NAME), 1)
        self.assertIn("HTTP 403 Unauthorized: bad ***", self.text)
        self.assertNotIn("RPC", self.methods())

    def test_refused_import_is_not_retried(self):
        make_bundle(self.out, files=())
        self.server.faults = [("POST", 400, {"code": "23514", "message": "engine X does not accept Y as the primary skill"})]
        self.assertEqual(self.run_cli(NAME), 1)
        self.assertEqual(self.methods(), ["RPC"])
        self.assertIn("23514: engine X does not accept Y", self.text)

    def test_unexpected_import_answer(self):
        for body in (b"", b"[]", {"status": "imported", "activityId": "ACT-OTHER-0001", "version": 1}):
            with self.subTest(body):
                make_bundle(self.out, files=())
                self.server.faults = [("POST", 200, body)]
                self.assertEqual(self.run_cli(NAME), 1)
                self.assertIn("unexpected answer", self.text)

    def test_stored_file_with_another_size(self):
        bundle = make_bundle(self.out, files=(b"fictional picture",))
        self.server.objects[bundle["assets"][0]["storagePath"]] = b"broken"
        self.assertEqual(self.run_cli(NAME), 1)
        self.assertIn("another size", self.text)
        self.assertEqual(self.methods(), ["HEAD"])

    def test_file_stored_by_another_run_meanwhile(self):
        bundle = make_bundle(self.out, files=(b"fictional picture",))
        path = bundle["assets"][0]["storagePath"]
        self.server.objects[path] = b"fictional picture"
        self.server.hide_once.add(path)
        self.assertEqual(self.run_cli(NAME), 0, self.text)
        self.assertEqual(self.methods(), ["HEAD", "POST", "HEAD", "RPC"])

    def test_redirect_is_refused(self):
        make_bundle(self.out)
        self.server.faults = [("HEAD", 302, b"")]
        self.assertEqual(self.run_cli(NAME), 1)
        self.assertIn("redirect", self.text)
        self.assertEqual(len(self.server.log), 1)


if __name__ == "__main__":
    unittest.main()
