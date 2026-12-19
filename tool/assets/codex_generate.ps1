<#
.SYNOPSIS
  Generate ONE image asset with Codex CLI, using the user's ChatGPT subscription (no paid API).

.DESCRIPTION
  Procedure and rules: design/asset-generation-codex.md. Lessons: docs/project/LESSONS_LEARNED.md section 10.

  Before generating, the script checks that:
    - OPENAI_API_KEY is not set (no paid API, ever);
    - Codex is logged in with ChatGPT (auth_mode chatgpt) on a paid plan (Free has no image_gen tool);
    - the login really works (a short codex exec call, because `codex login status` can say
      "Logged in" with an expired token).

  The generated file is written to a work folder OUTSIDE the repository. Claude checks it with
  check_asset.ps1 and by looking at it before anything is copied into the repository.

.EXAMPLE
  powershell -File tool/assets/codex_generate.ps1 -RequestId AR-028 -FileName banana.png `
      -Subject "a single ripe yellow banana." `
      -Refs apps/benaa_app/assets/illustrations/worlds/world_learning.png, apps/benaa_app/assets/illustrations/worlds/world_emotions.png
#>
param(
  [Parameter(Mandatory)] [string] $RequestId,          # e.g. AR-028
  [Parameter(Mandatory)] [string] $FileName,           # e.g. apple_red.png
  [Parameter(Mandatory)] [string] $Subject,            # the object part of the ChatGPT prompt in ASSET_REQUESTS.md
  [ValidateSet('A', 'B')] [string] $StyleBlock = 'B',  # block from design/asset-style.md section 2
  [string[]] $Refs = @(),                              # reference images (repository-relative or absolute)
  [int] $Size = 1024,
  [int] $PaddingPercent = 10,
  [switch] $Opaque,                                    # scenes: background wanted, no transparency
  [string] $WorkRoot = (Join-Path $env:USERPROFILE 'codex-image-work'),
  [switch] $SkipPreflight,
  [switch] $DryRun                                     # preflight + prompt file only, no generation
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path

function Get-CodexAuth {
  $authPath = Join-Path $env:USERPROFILE '.codex\auth.json'
  if (-not (Test-Path $authPath)) { throw "Codex is not logged in. Run: codex login --device-auth" }
  $a = Get-Content $authPath -Raw | ConvertFrom-Json
  $plan = $null
  if ($a.tokens.id_token) {
    $p = $a.tokens.id_token.Split('.')[1].Replace('-', '+').Replace('_', '/')
    while ($p.Length % 4) { $p += '=' }
    $claims = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($p)) | ConvertFrom-Json
    $plan = $claims.'https://api.openai.com/auth'.chatgpt_plan_type
  }
  [pscustomobject]@{ Mode = $a.auth_mode; HasApiKey = [bool]$a.OPENAI_API_KEY; Plan = $plan }
}

# --- preflight -------------------------------------------------------------
Remove-Item Env:OPENAI_API_KEY -ErrorAction SilentlyContinue
if (-not $SkipPreflight) {
  $auth = Get-CodexAuth
  if ($auth.Mode -ne 'chatgpt' -or $auth.HasApiKey) { throw "Codex must use 'Sign in with ChatGPT', not an API key (auth_mode=$($auth.Mode))." }
  if ($auth.Plan -eq 'free' -or -not $auth.Plan) { throw "ChatGPT plan is '$($auth.Plan)': image_gen needs Plus or higher. After changing plan: codex logout; codex login --device-auth" }
  $ErrorActionPreference = 'Continue'   # Windows PowerShell turns native stderr into errors
  $probe = codex exec --skip-git-repo-check --ephemeral -s read-only "Reply OK." 2>&1 | Out-String
  $ErrorActionPreference = 'Stop'
  if ($probe -match 'could not be refreshed|401 Unauthorized|Please log out') { throw "Codex login expired. Run: codex logout; codex login --device-auth" }
  Write-Host "Preflight OK: ChatGPT plan '$($auth.Plan)', no API key."
}

# --- prompt ----------------------------------------------------------------
$style = Get-Content (Join-Path $repo 'design\asset-style.md') -Raw
$label = if ($StyleBlock -eq 'A') { 'Block A' } else { 'Block B' }
$m = [regex]::Match($style, "\*\*$label[^\n]*\*\*\s*\r?\n> (?<b>[^\r\n]+)")
if (-not $m.Success) { throw "Style $label not found in design/asset-style.md" }
$styleText = $m.Groups['b'].Value.Trim()

$work = Join-Path $WorkRoot $RequestId
New-Item -ItemType Directory -Force (Join-Path $work 'refs'), (Join-Path $work 'logs') | Out-Null
$imageArgs = @()
$Refs = @($Refs | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ })   # powershell -File passes one string
foreach ($r in $Refs) {
  $src = if ([IO.Path]::IsPathRooted($r)) { $r } else { Join-Path $repo $r }
  $dst = Join-Path $work ('refs\' + (Split-Path $src -Leaf))
  Copy-Item $src $dst -Force
  $imageArgs += @('-i', $dst)
}
$bg = if ($Opaque) { 'with the background described in the prompt (no transparency)' } else { 'with a real transparent background (alpha channel), not a white or checkerboard background' }
$refLine = if ($Refs.Count) { "The attached images are reference assets from the same app. Match their family exactly (same rendering style, lighting, shading, colour softness)." } else { '' }

$prompt = @"
Generate exactly ONE image with your built-in image generation tool (image_gen).
Do not write code to draw it. Do not use any script, SDK or API fallback. If the built-in tool is not available, stop and say so.

$refLine

Image prompt:
$styleText $Subject

Output requirements:
- square ${Size}x${Size} PNG $bg
- subject centred with about $PaddingPercent% padding on every side
- copy the generated image into the current working directory as $FileName (resize to ${Size}x${Size} only if the generator returns another size)
Finally, reply with the absolute path of the saved file and its pixel size.
"@
$stem = [IO.Path]::GetFileNameWithoutExtension($FileName)
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$promptFile = Join-Path $work "logs\$stem-$stamp.prompt.txt"
$logFile = Join-Path $work "logs\$stem-$stamp.log"
$msgFile = Join-Path $work "logs\$stem-$stamp.answer.txt"
Set-Content $promptFile $prompt -Encoding utf8

if ($DryRun) { Write-Host "Dry run: prompt written to $promptFile"; Get-Content $promptFile -Raw | Write-Host; return }

# keep the previous attempt
$out = Join-Path $work $FileName
if (Test-Path $out) { Move-Item $out (Join-Path $work "logs\$stem-before-$stamp.png") }

# --- generate --------------------------------------------------------------
Write-Host "Generating $FileName in $work ..."
$ErrorActionPreference = 'Continue'
Get-Content $promptFile -Raw | codex exec --skip-git-repo-check --ephemeral -s workspace-write -C $work @imageArgs -o $msgFile - *> $logFile
$ErrorActionPreference = 'Stop'
$answer = if (Test-Path $msgFile) { Get-Content $msgFile -Raw } else { '' }
Write-Host "Codex: $answer"
$usedTool = Select-String -Path $logFile -Pattern 'generated_images|image_gen' -Quiet
if (-not (Test-Path $out)) { throw "No $FileName produced. See $logFile" }
if (-not $usedTool) { Write-Warning "The log does not show the image_gen tool: check that Codex did not draw the image with code ($logFile)." }
Write-Host "Saved: $out"
Write-Host "Next: powershell -File tool/assets/check_asset.ps1 -Path `"$out`""
