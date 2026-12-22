param(
  [ValidateSet('launch', 'standard', 'max', 'off', 'status', 'prepare', 'check', 'update', 'background', 'autoupdate', 'shortcuts')]
  [string]$Action = 'launch',
  [switch]$NoStart,
  [switch]$Force,
  [switch]$Autostart,
  [string]$Value = ''
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Older Windows 10 builds don't offer TLS 1.2 by default, and GitHub needs it. 0 means Windows picks.
if ([int][Net.ServicePointManager]::SecurityProtocol -ne 0) { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 }

$Base = Join-Path $env:LOCALAPPDATA 'SpicetifyInstaller'
$StatePath = Join-Path $Base 'state.json'
$LogPath = Join-Path $Base 'engine.log'
$CacheDir = Join-Path $Base 'cache'
$StageDir = Join-Path $Base 'staged'
$PrevDir = Join-Path $Base 'previous'
$InstDir = Join-Path $Base 'installer'
$SpotifyDir = Join-Path $env:APPDATA 'Spotify'
$SpotifyExe = Join-Path $SpotifyDir 'Spotify.exe'
$AppId = 'SpicyEasy.Spotify'
$WindowSeconds = 20
$AppsDir = Join-Path $SpotifyDir 'Apps'
$Spa = Join-Path $AppsDir 'xpui.spa'
$OrigDir = Join-Path $Base 'original'
$SpotifyUpdateDir = [IO.Path]::Combine($env:LOCALAPPDATA, 'Spotify', 'Update')
$SpxDir = Join-Path $env:LOCALAPPDATA 'spicetify'
$SpxExe = Join-Path $SpxDir 'spicetify.exe'
$SpxCfgDir = Join-Path $env:APPDATA 'spicetify'
$SpxIni = Join-Path $SpxCfgDir 'config-xpui.ini'
$SpxRaw = [IO.Path]::Combine($SpxCfgDir, 'Extracted', 'Raw', 'xpui')
$MarketDir = [IO.Path]::Combine($SpxCfgDir, 'CustomApps', 'marketplace')
$ExtName = 'adfree.js'
$EngineFiles = @('engine.ps1', 'adfree.js', 'adfree-patch.ini', 'update-key.xml')
$PatchFiles = @('xpui.js', 'xpui-modules.js', 'xpui-snapshot.js')
$PatchKey = '^\s*[\w\-~\.]+_(?:find|repl|repl_all)_90\d\s*='
$CheckHours = 12
$OpenCheckSeconds = 6
$RetryHours = 6
$WatchMinutes = 10
$UserAgent = 'SpicetifyInstaller'
$SpotxSources = @(
  @{ Url = 'https://raw.githubusercontent.com/SpotX-Official/SpotX/main/run.ps1'; Mirror = $false },
  @{ Url = 'https://spotx-official.github.io/SpotX/run.ps1'; Mirror = $true }
)
$SpotxMain = 'https://raw.githubusercontent.com/SpotX-Official/SpotX/main'
$SpotxParts = @(@{ Path = 'run.ps1'; Look = 'SpotX' }, @{ Path = 'patches/patches.json'; Look = '^\s*\{' })
$Quiet = $Action -in 'background', 'check'
$script:Mutex = $null
$script:SpotxTemp = ''
$AntivirusText = 'Your antivirus blocked SpotX, the part of Max that changes Spotify''s own files.'
$script:Closed = $false
$script:SpotxBlocked = $false
$script:Locked = $false

function Write-Log($text) {
  try { [IO.File]::AppendAllText($LogPath, ('{0:yyyy-MM-dd HH:mm:ss} [{1}] {2}' -f (Get-Date), $Action, $text) + [Environment]::NewLine) } catch { }
}

function Say($text, $color = 'Gray') {
  if (-not $Quiet) { Write-Host " $text" -ForegroundColor $color }
  Write-Log $text
}

function Limit-Log {
  try {
    $f = Get-Item -LiteralPath $LogPath -ErrorAction Stop
    if ($f.Length -gt 524288) {
      $keep = [IO.File]::ReadAllLines($LogPath) | Select-Object -Last 2000
      [IO.File]::WriteAllLines($LogPath, [string[]]$keep)
    }
  } catch { }
}

function Test-SafeUrl($u) { ([string]$u -match '^https://[\w.\-]+(:\d+)?/') -or ([string]$u -match '^http://127\.0\.0\.1(:\d+)?/') }

function Write-Atomic($path, $text, [switch]$Bom) {
  $dir = Split-Path -Parent $path
  if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $tmp = $path + '.' + [guid]::NewGuid().ToString('N') + '.tmp'
  [IO.File]::WriteAllText($tmp, $text, (New-Object Text.UTF8Encoding ([bool]$Bom)))
  Move-Item -LiteralPath $tmp -Destination $path -Force
}

function Read-State {
  $s = [ordered]@{
    mode = 'off'; blockUpdates = $false; defender = $false; spotifyVersion = ''; spotxCommit = ''; spotxId = ''; latestSpotx = ''; spotxBlocked = $false
    autoUpdate = $true; lastCheck = ''; updateUrl = ''; installerBuild = 0; pendingApply = $false
    skip = ''; heldUpdates = ''; latestSpicetify = ''; latestMarketplace = ''; latestInstaller = ''; latestInstallerBuild = 0
  }
  if (Test-Path -LiteralPath $StatePath) {
    try {
      $j = [IO.File]::ReadAllText($StatePath) | ConvertFrom-Json
      foreach ($p in $j.PSObject.Properties) { $s[$p.Name] = $p.Value }
    } catch { }
  }
  if ($env:SPX_BLOCKUPD -match '^[01]$') { $s.blockUpdates = $env:SPX_BLOCKUPD -eq '1' }
  if ($env:SPX_DEFENDER -match '^[01]$') { $s.defender = $env:SPX_DEFENDER -eq '1' }
  if (Test-SafeUrl $env:SPX_UPDATE_URL) { $s.updateUrl = $env:SPX_UPDATE_URL }
  if ($env:SPX_BUILD -match '^\d+$' -and [int]$env:SPX_BUILD -gt [int]$s.installerBuild) { $s.installerBuild = [int]$env:SPX_BUILD }
  $s
}

function Save-State($s) {
  Write-Atomic $StatePath ($s | ConvertTo-Json)
  Write-LatestCache $s
}

function Enter-Lock([int]$Seconds = 600) {
  if ($script:Locked) { return $true }
  if (-not $script:Mutex) { $script:Mutex = New-Object Threading.Mutex($false, 'Local\SpicetifyInstallerEngine') }
  try { $script:Locked = $script:Mutex.WaitOne($Seconds * 1000) } catch [Threading.AbandonedMutexException] { $script:Locked = $true }
  $script:Locked
}

function Exit-Lock {
  if ($script:Locked) {
    try { $script:Mutex.ReleaseMutex() } catch { }
    $script:Locked = $false
  }
}

function Get-SpotifyVersion {
  if (-not (Test-Path -LiteralPath $SpotifyExe)) { return '' }
  [string][Diagnostics.FileVersionInfo]::GetVersionInfo($SpotifyExe).FileVersion
}

function Test-Applied { (Test-Path -LiteralPath (Join-Path $AppsDir 'xpui')) -and -not (Test-Path -LiteralPath $Spa) }

function Test-SpotifyRunning { [bool](Get-Process -Name Spotify -ErrorAction SilentlyContinue) }

# True when Spotify only sits in the tray and plays nothing, so it can be restarted without anyone noticing. Its window is titled after the song while music plays.
function Test-SpotifyIdle {
  try {
    $ids = [int[]]@(Get-Process -Name Spotify -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
    if (-not $ids.Count) { return $false }
    if (-not ('SpicetifyInstaller.SpotifyWindows' -as [type])) {
      Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Text;
namespace SpicetifyInstaller {
  public static class SpotifyWindows {
    delegate bool Callback(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(Callback c, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint id);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    public static string[] List(int[] ids) {
      var found = new List<string>();
      EnumWindows((h, l) => {
        uint id;
        GetWindowThreadProcessId(h, out id);
        if (Array.IndexOf(ids, (int)id) < 0) return true;
        var name = new StringBuilder(256);
        var title = new StringBuilder(512);
        GetClassName(h, name, 256);
        GetWindowText(h, title, 512);
        if (name.ToString().StartsWith("Chrome_WidgetWin") && title.Length > 0) found.Add((IsWindowVisible(h) ? "1" : "0") + title);
        return true;
      }, IntPtr.Zero);
      return found.ToArray();
    }
  }
}
'@
    }
    $windows = @([SpicetifyInstaller.SpotifyWindows]::List($ids))
    $windows.Count -gt 0 -and -not @($windows | Where-Object { $_ -notmatch '^0Spotify( Free| Premium)?$' }).Count
  } catch {
    Write-Log "Could not tell if Spotify is idle: $($_.Exception.Message)"
    $false
  }
}

function Test-SpotifyBusy { (Test-SpotifyRunning) -and -not (Test-SpotifyIdle) }

function Test-SpotifyUpdatePending {
  if (-not (Test-Path -LiteralPath $SpotifyUpdateDir -PathType Container)) { return $false }
  [bool](Get-ChildItem -LiteralPath $SpotifyUpdateDir -File -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1)
}

function Test-SpotxPatched {
  if (-not (Test-Path -LiteralPath $Spa)) { return $false }
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  $zip = $null
  try {
    $zip = [IO.Compression.ZipFile]::OpenRead($Spa)
    $entry = $zip.GetEntry('xpui.js')
    if (-not $entry) { return $false }
    $r = New-Object IO.StreamReader($entry.Open())
    try { $head = $r.ReadToEnd() } finally { $r.Dispose() }
    return $head -match 'patched by spotx'
  } catch { return $false } finally { if ($zip) { $zip.Dispose() } }
}

function Stop-Spotify {
  if (-not (Test-SpotifyRunning)) { return }
  $ErrorActionPreference = 'Continue'
  & (Join-Path $env:SystemRoot 'System32\taskkill.exe') /im Spotify.exe 2>&1 | Out-Null
  $ErrorActionPreference = 'Stop'
  for ($i = 0; $i -lt 40 -and (Test-SpotifyRunning); $i++) { Start-Sleep -Milliseconds 250 }
  Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($SpotifyDir + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase) } | Stop-Process -Force -ErrorAction SilentlyContinue
  for ($i = 0; $i -lt 20 -and (Test-SpotifyRunning); $i++) { Start-Sleep -Milliseconds 250 }
}

function Test-Damaged($path) {
  if (-not (Test-Path -LiteralPath $path)) { return $false }
  (Get-AuthenticodeSignature -LiteralPath $path -ErrorAction SilentlyContinue).Status -eq 'HashMismatch'
}

function Remove-StrayXpuiFolder {
  $dir = Join-Path (Join-Path $SpotifyDir 'Apps') 'xpui'
  if ((Test-Path -LiteralPath $Spa) -and (Test-Path -LiteralPath $dir)) { Remove-Item -LiteralPath $dir -Recurse -Force }
}

function Invoke-Spx {
  if (-not (Test-Path -LiteralPath $SpxExe)) { throw 'Spicetify is not installed.' }
  $a = @()
  if ($env:SPX_BYPASS) { $a += $env:SPX_BYPASS }
  $a += $args
  $ErrorActionPreference = 'Continue'
  if ($Quiet) { & $SpxExe @a 2>&1 | ForEach-Object { Write-Log ([string]$_) } }
  else { & $SpxExe @a | Out-Host }
  $LASTEXITCODE
}

function Invoke-SpxRestore {
  $bak = Join-Path $AppsDir 'xpui.bak'
  $stash = Join-Path $Base 'xpui.bak.keep'
  $kept = $false
  if (Test-Path -LiteralPath $bak) {
    Copy-Item -LiteralPath $bak -Destination $stash -Force
    $kept = $true
  }
  $rc = Invoke-Spx -n restore
  if ($kept) {
    if (-not (Test-Path -LiteralPath $bak)) { Move-Item -LiteralPath $stash -Destination $bak -Force }
    else { Remove-Item -LiteralPath $stash -Force -ErrorAction SilentlyContinue }
  }
  $rc
}

function Set-IniValues($section, $values) {
  if (-not (Test-Path -LiteralPath $SpxIni)) { return }
  $lines = New-Object Collections.Generic.List[string]
  $lines.AddRange([string[]][IO.File]::ReadAllLines($SpxIni))
  $start = -1
  $end = $lines.Count
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^\s*\[(.+?)\]\s*$') {
      if ($start -ge 0) { $end = $i; break }
      if ($matches[1] -eq $section) { $start = $i }
    }
  }
  if ($start -lt 0) {
    if ($lines.Count -and $lines[$lines.Count - 1].Trim()) { $lines.Add('') }
    $lines.Add("[$section]")
    $start = $lines.Count - 1
    $end = $lines.Count
  }
  $changed = $false
  foreach ($k in $values.Keys) {
    $line = "$k = $($values[$k])"
    $found = $false
    for ($i = $start + 1; $i -lt $end; $i++) {
      if ($lines[$i] -match "^\s*$([regex]::Escape($k))\s*=") {
        $found = $true
        if ($lines[$i] -ne $line) { $lines[$i] = $line; $changed = $true }
        break
      }
    }
    if (-not $found) {
      $at = $end
      while ($at -gt $start + 1 -and -not $lines[$at - 1].Trim()) { $at-- }
      $lines.Insert($at, $line)
      $end++
      $changed = $true
    }
  }
  if ($changed) { [IO.File]::WriteAllLines($SpxIni, $lines, (New-Object Text.UTF8Encoding $false)) }
}

function Set-CliDefaults {
  if (-not (Test-Path -LiteralPath $SpxExe)) { return }
  if (-not (Test-Path -LiteralPath $SpxIni)) { $null = Invoke-Spx config }
  Set-IniValues 'Setting' ([ordered]@{ check_spicetify_update = '0' })
  Set-IniValues 'Preprocesses' ([ordered]@{ disable_sentry = '1'; disable_ui_logging = '1' })
}

function Test-ExtensionCurrent {
  $src = Join-Path $Base $ExtName
  $dst = [IO.Path]::Combine($SpxCfgDir, 'Extensions', $ExtName)
  if (-not (Test-Path -LiteralPath $src) -or -not (Test-Path -LiteralPath $dst)) { return $false }
  $a = [IO.File]::ReadAllBytes($src)
  $b = [IO.File]::ReadAllBytes($dst)
  if ($a.Length -ne $b.Length) { return $false }
  [Linq.Enumerable]::SequenceEqual($a, $b)
}

function Install-Extension {
  $src = Join-Path $Base $ExtName
  if (-not (Test-Path -LiteralPath $src)) { throw "The Adfree extension file is missing from $Base." }
  $dir = Join-Path $SpxCfgDir 'Extensions'
  New-Item -ItemType Directory -Path $dir -Force | Out-Null
  Copy-Item -LiteralPath $src -Destination (Join-Path $dir $ExtName) -Force
  $listed = (Test-Path -LiteralPath $SpxIni) -and ([IO.File]::ReadAllText($SpxIni) -match "(?m)^\s*extensions\s*=.*\b$([regex]::Escape($ExtName))")
  if (-not $listed) { $null = Invoke-Spx config extensions $ExtName }
}

function Remove-Extension {
  if (Test-Path -LiteralPath $SpxIni) {
    if ([IO.File]::ReadAllText($SpxIni) -match "(?m)^\s*extensions\s*=.*\b$([regex]::Escape($ExtName))") {
      $null = Invoke-Spx config extensions "$ExtName-"
    }
  }
  Remove-Item -LiteralPath ([IO.Path]::Combine($SpxCfgDir, 'Extensions', $ExtName)) -Force -ErrorAction SilentlyContinue
}

function Get-PatchLines {
  $tmpl = Join-Path $Base 'adfree-patch.ini'
  if (-not (Test-Path -LiteralPath $tmpl)) { throw "The patch list is missing from $Base." }
  $pairs = @()
  $lines = [IO.File]::ReadAllLines($tmpl)
  for ($i = 0; $i -lt $lines.Count; $i++) {
    if ($lines[$i] -match '^@_find_(\d+)\s*=\s*(.*)$') {
      $n = $matches[1]; $find = $matches[2]
      $repl = $lines[$i + 1]
      if ($repl -notmatch "^@_repl(_all)?_$n\s*=\s*(.*)$") { throw "Patch $n has no replacement line." }
      $pairs += [pscustomobject]@{ N = $n; Find = $find; All = [bool]$matches[1]; Repl = $matches[2] }
    }
  }
  $out = New-Object Collections.Generic.List[string]
  foreach ($file in $PatchFiles) {
    $path = Join-Path $SpxRaw $file
    if (-not (Test-Path -LiteralPath $path)) { continue }
    $text = [IO.File]::ReadAllText($path)
    foreach ($p in $pairs) {
      if (-not [regex]::IsMatch($text, $p.Find)) { continue }
      $kind = if ($p.All) { 'repl_all' } else { 'repl' }
      $out.Add("$($file)_find_$($p.N) = $($p.Find)")
      $out.Add("$($file)_$($kind)_$($p.N) = $($p.Repl)")
    }
  }
  , $out
}

function Set-Patches([switch]$Remove) {
  if (-not (Test-Path -LiteralPath $SpxIni)) { return 0 }
  $new = @()
  if (-not $Remove) { $new = Get-PatchLines }
  $lines = New-Object Collections.Generic.List[string]
  foreach ($l in [IO.File]::ReadAllLines($SpxIni)) { if ($l -notmatch $PatchKey) { $lines.Add($l) } }
  if ($new.Count) {
    $at = -1
    for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^\s*\[Patch\]\s*$') { $at = $i; break } }
    if ($at -lt 0) {
      if ($lines.Count -and $lines[$lines.Count - 1].Trim()) { $lines.Add('') }
      $lines.Add('[Patch]')
      $at = $lines.Count - 1
    }
    $lines.InsertRange($at + 1, [string[]]$new)
  }
  [IO.File]::WriteAllLines($SpxIni, $lines, (New-Object Text.UTF8Encoding $false))
  $new.Count / 2
}

function Ensure-Backup {
  if (Test-Applied) { $null = Invoke-SpxRestore }
  if (-not (Test-Path -LiteralPath $Spa)) { throw 'Spotify''s xpui.spa is missing. Reinstall Spotify with S on the main menu.' }
  if ((Invoke-Spx -n backup) -ne 0) { throw 'Spicetify could not back up Spotify.' }
}

# True when an antivirus took a finished download away or won't let it be read. 225 and 226 are Windows' own "contains a virus" errors.
function Test-FileBlocked($file) {
  try {
    $f = [IO.File]::OpenRead($file)
    try { $null = $f.ReadByte() } finally { $f.Dispose() }
    $false
  } catch { Test-BlockError $_.Exception }
}

function Test-BlockError($e) {
  while ($e) {
    if ($e -is [UnauthorizedAccessException] -or $e -is [IO.FileNotFoundException] -or ($e.HResult -band 0xFFFF) -in 225, 226) { return $true }
    $e = $e.InnerException
  }
  $false
}

function Get-SpotxScript {
  # The antivirus can hold a blocked folder for a moment, so the next run clears what it left.
  Get-ChildItem -LiteralPath $env:TEMP -Directory -Filter 'spx-spotx-*' -ErrorAction SilentlyContinue |
    Where-Object { $_.LastWriteTime -lt (Get-Date).AddHours(-1) } |
    Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
  $dir = Join-Path $env:TEMP ('spx-spotx-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $dir | Out-Null
  foreach ($src in $SpotxSources) {
    try {
      $file = Join-Path $dir 'run.ps1'
      Invoke-WebRequest -UseBasicParsing -TimeoutSec 60 -UserAgent $UserAgent -Uri $src.Url -OutFile $file
      $body = [IO.File]::ReadAllText($file)
      if ($body -notmatch 'SpotX' -or $body.Length -lt 100000) { throw 'unexpected file' }
      $commit = ''
      try {
        $c = Invoke-RestMethod -UseBasicParsing -TimeoutSec 10 -UserAgent $UserAgent -Uri 'https://api.github.com/repos/SpotX-Official/SpotX/commits/main'
        $commit = ('{0} ({1:yyyy-MM-dd})' -f $c.sha.Substring(0, 7), [datetime]$c.commit.committer.date)
      } catch { }
      return [pscustomobject]@{ Dir = $dir; File = $file; Mirror = $src.Mirror; Commit = $commit }
    } catch {
      Say "Could not download SpotX from $($src.Url): $($_.Exception.Message)" 'Yellow'
      # The antivirus has decided, so the mirror isn't tried.
      if (Test-BlockError $_.Exception) { $script:SpotxBlocked = $true; break }
    }
  }
  Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
  if ($script:SpotxBlocked) { throw $AntivirusText }
  throw 'SpotX could not be downloaded from GitHub or its mirror.'
}

function Get-SpotxPartId([byte[]]$bytes, $look) {
  if ([Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF) -notmatch $look) { throw 'unexpected SpotX file' }
  $sha = [Security.Cryptography.SHA256]::Create()
  try { [BitConverter]::ToString($sha.ComputeHash($bytes), 0, 8) -replace '-', '' } finally { $sha.Dispose() }
}

# Fingerprint of the two files that decide what SpotX does. Pass the run.ps1 that is about to run to use that one. Read as plain files, so GitHub's API limit doesn't matter.
function Get-SpotxId($script) {
  try {
    $ids = foreach ($part in $SpotxParts) {
      if ($script -and $part.Path -eq 'run.ps1') {
        $bytes = [IO.File]::ReadAllBytes($script)
      } else {
        $resp = Invoke-WebRequest -UseBasicParsing -TimeoutSec 30 -UserAgent $UserAgent -Uri "$SpotxMain/$($part.Path)"
        $bytes = $resp.RawContentStream.ToArray()
      }
      Get-SpotxPartId $bytes $part.Look
    }
    $ids -join '-'
  } catch {
    Write-Log "SpotX version check failed: $($_.Exception.Message)"
    ''
  }
}

function Test-SpotxOutdated($state) {
  if ($state.mode -ne 'max') { return $false }
  if ($state.spotxBlocked) { return $Action -eq 'update' }
  if (-not $state.latestSpotx -or $state.latestSpotx -eq [string]$state.spotxId) { return $false }
  # "Check and update now" always tries again.
  $Action -eq 'update' -or -not (Get-Holds $state).Contains("spotx:$($state.latestSpotx)")
}

function Invoke-SpotX($state, $s, [switch]$Unattended) {
  try {
    $id = if ($s.Mirror) { '' } else { Get-SpotxId $s.File }
    $a = @('-NoProfile')
    if ($Unattended) { $a += '-NonInteractive' }
    $a += @('-ExecutionPolicy', 'Bypass', '-File', $s.File,
      '-SpotifyPath', $SpotifyDir, '-new_theme', '-no_pause', '-no_shortcut', '-sendversion_off', '-podcasts_on')
    if ($state.blockUpdates) { $a += '-block_update_on' } else { $a += '-block_update_off' }
    if ($Unattended -or -not $state.defender) { $a += '-defender_exclusions_off' }
    if ($s.Mirror) { $a += '-mirror' }
    Say "Running SpotX $($s.Commit)" 'Cyan'
    $ErrorActionPreference = 'Continue'
    if ($Quiet) { & (Join-Path $PSHOME 'powershell.exe') @a 2>&1 | ForEach-Object { Write-Log ([string]$_) } }
    else { & (Join-Path $PSHOME 'powershell.exe') @a | Out-Host }
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    if (-not (Test-SpotxPatched)) {
      if (Test-FileBlocked $s.File) {
        $script:SpotxBlocked = $true
        $state.spotxBlocked = $true
        Save-State $state
        throw $AntivirusText
      }
      throw "SpotX did not finish patching Spotify (exit code $code)."
    }
    $state.spotxBlocked = $false
    $state.spotxCommit = $s.Commit
    $state.spotxId = $id
    $state.latestSpotx = $id
  } finally {
    Remove-Item -LiteralPath $s.Dir -Recurse -Force -ErrorAction SilentlyContinue
  }
}

function Save-Original {
  if (-not (Test-Path -LiteralPath $Spa) -or (Test-SpotxPatched)) { return }
  $ver = Join-Path $OrigDir 'version.txt'
  if ((Test-Path -LiteralPath (Join-Path $OrigDir 'xpui.spa')) -and (Test-Path -LiteralPath $ver) -and
      ([IO.File]::ReadAllText($ver)).Trim() -eq (Get-SpotifyVersion)) { return }
  New-Item -ItemType Directory -Force -Path $OrigDir | Out-Null
  $tmp = Join-Path $OrigDir 'xpui.spa.tmp'
  Copy-Item -LiteralPath $Spa -Destination $tmp -Force
  Move-Item -LiteralPath $tmp -Destination (Join-Path $OrigDir 'xpui.spa') -Force
  [IO.File]::WriteAllText((Join-Path $OrigDir 'version.txt'), (Get-SpotifyVersion))
}

function Restore-Original {
  $keep = Join-Path $OrigDir 'xpui.spa'
  $ver = Join-Path $OrigDir 'version.txt'
  if (-not (Test-Path -LiteralPath $keep) -or -not (Test-Path -LiteralPath $ver)) { return $false }
  if (([IO.File]::ReadAllText($ver)).Trim() -ne (Get-SpotifyVersion)) { return $false }
  Copy-Item -LiteralPath $keep -Destination $Spa -Force
  $true
}

function Restore-SpotX {
  $pairs = @(
    @('chrome_elf.dll.bak', 'chrome_elf.dll'),
    @('Spotify.dll.bak', 'Spotify.dll'),
    @('Spotify.bak', 'Spotify.exe'),
    @((Join-Path 'Apps' 'xpui.bak'), (Join-Path 'Apps' 'xpui.spa'))
  )
  $restored = 0
  $patched = Test-SpotxPatched
  $exeBak = Join-Path $SpotifyDir 'Spotify.bak'
  $stale = (Test-Path -LiteralPath $exeBak) -and
    [string][Diagnostics.FileVersionInfo]::GetVersionInfo($exeBak).FileVersion -ne (Get-SpotifyVersion)
  foreach ($p in $pairs) {
    $bak = Join-Path $SpotifyDir $p[0]
    $dst = Join-Path $SpotifyDir $p[1]
    if (-not (Test-Path -LiteralPath $bak)) { continue }
    $old = $stale
    if ($p[1] -notlike '*xpui.spa' -and (Get-AuthenticodeSignature -LiteralPath $bak -ErrorAction SilentlyContinue).Status -in 'HashMismatch', 'NotSigned') {
      $old = $true
    } elseif ($p[0] -like '*.dll.bak' -and (Test-Path -LiteralPath $dst)) {
      $old = [string][Diagnostics.FileVersionInfo]::GetVersionInfo($bak).FileVersion -ne [string][Diagnostics.FileVersionInfo]::GetVersionInfo($dst).FileVersion
    } elseif ($p[1] -like '*xpui.spa') {
      $old = -not $patched
    }
    if ($old) {
      Remove-Item -LiteralPath $bak -Force -ErrorAction SilentlyContinue
      continue
    }
    Remove-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue
    Move-Item -LiteralPath $bak -Destination $dst -Force
    $restored++
  }
  if ($stale) { return $restored }
  foreach ($f in Get-ChildItem -LiteralPath $SpotifyDir -Filter 'v8_context_snapshot*.bin' -File -ErrorAction SilentlyContinue) {
    if ($f.Name.StartsWith('V8_', [StringComparison]::Ordinal)) {
      $tmp = Join-Path $SpotifyDir ($f.Name + '.tmp')
      Move-Item -LiteralPath $f.FullName -Destination $tmp -Force
      Move-Item -LiteralPath $tmp -Destination (Join-Path $SpotifyDir ('v' + $f.Name.Substring(1))) -Force
      $restored++
    }
  }
  if ((Test-SpotxPatched) -and (Restore-Original)) { $restored++ }
  $restored
}

# Smart App Control only opens signed programs, and SpotX leaves Spotify unsigned.
function Test-SmartAppControl {
  $p = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue
  $null -ne $p -and $p.VerifiedAndReputablePolicyState -eq 1
}

function Test-MaxBlocked($state) { $state.mode -eq 'max' -and (Test-SmartAppControl) }

function Set-Mode($state, $mode, [switch]$Unattended) {
  if (-not (Test-Path -LiteralPath $SpotifyExe)) { throw 'Spotify is not installed.' }
  if ($mode -eq 'max' -and (Test-SmartAppControl)) {
    if ($state.mode -ne 'max') { throw 'Windows Smart App Control is on, and it will not open a Spotify that SpotX has changed. Nothing was changed. Use Standard instead.' }
    Say 'Windows Smart App Control is on and blocks the Spotify that SpotX changed, so this PC now uses Standard.' 'Yellow'
    $mode = 'standard'
  }
  if ($mode -eq 'max') {
    try { $spotx = Get-SpotxScript } catch {
      if ($script:SpotxBlocked) {
        $state.spotxBlocked = $true
        Save-State $state
        if (-not $Unattended) { Say 'Spotify was not changed. Standard works without SpotX.' 'Yellow' }
      }
      throw
    }
    $script:SpotxTemp = $spotx.Dir
  }
  Stop-Spotify
  $wasApplied = Test-Applied
  if ($wasApplied) {
    if ((Invoke-SpxRestore) -ne 0) { throw 'Spicetify could not put Spotify back to its backup.' }
  }
  if ($mode -ne 'max' -and $state.mode -eq 'max') {
    if (Restore-SpotX) { Say 'Took SpotX back out of Spotify.' 'Cyan' }
    if (Test-SpotxPatched) { throw 'Spotify still has SpotX in it and its original files are gone. Press S on the main menu to reinstall Spotify, then try again.' }
  } elseif ($mode -ne 'max' -and (Test-SpotxPatched)) {
    Say 'Spotify already has a SpotX patch that this installer did not add. It was left in place.' 'Yellow'
  }
  switch ($mode) {
    'standard' {
      Set-CliDefaults
      Ensure-Backup
      Install-Extension
      $n = Set-Patches
      Say "Adfree extension added, $n Spicetify patches matched this Spotify." 'Cyan'
    }
    'max' {
      if (Test-SpotxPatched) { $null = Restore-SpotX }
      if (Test-SpotxPatched) {
        throw 'Spotify still has an old SpotX patch in it and its original files are gone. Press S on the main menu to reinstall Spotify, then try again.'
      }
      if ((Test-Damaged (Join-Path $SpotifyDir 'Spotify.dll')) -or (Test-Damaged $SpotifyExe) -or (Test-Damaged (Join-Path $SpotifyDir 'chrome_elf.dll'))) {
        throw 'Some Spotify program files are damaged, so SpotX was not run on them. Press S on the main menu to reinstall Spotify, then try again.'
      }
      Remove-StrayXpuiFolder
      Save-Original
      Invoke-SpotX $state $spotx -Unattended:$Unattended
      Set-CliDefaults
      Ensure-Backup
      Install-Extension
      $null = Set-Patches -Remove
      Say 'SpotX patched Spotify, and the Adfree extension was added on top.' 'Cyan'
    }
    'off' {
      Remove-Extension
      $null = Set-Patches -Remove
      if ($wasApplied) { $null = Invoke-Spx -n backup }
    }
  }
  $state.mode = $mode
  $state.spotifyVersion = Get-SpotifyVersion
  $state.pendingApply = $false
  Save-State $state
  if ($mode -eq 'off' -and -not $wasApplied) { return 0 }
  $applyArgs = @('apply')
  if ($NoStart) { $applyArgs = @('-n', 'apply') }
  $rc = Invoke-Spx @applyArgs
  if ($rc -ne 0) {
    $state.pendingApply = $true
    Save-State $state
    throw "Spicetify apply failed with exit code $rc."
  }
  0
}

function Update-Layer($state, [switch]$Rebackup, [switch]$WithPatches) {
  if (-not (Test-Path -LiteralPath $SpxExe) -or -not (Test-Path -LiteralPath $SpotifyExe)) { return }
  $applied = Test-Applied
  Set-CliDefaults
  if ($Rebackup -or -not $applied) {
    if ($applied -and (Invoke-SpxRestore) -ne 0) { throw 'Spicetify could not put Spotify back to its backup.' }
    if (-not (Test-Path -LiteralPath $Spa)) { throw 'Spotify''s xpui.spa is missing. Reinstall Spotify with S on the main menu.' }
    if ((Invoke-Spx -n backup) -ne 0) { throw 'Spicetify could not back up Spotify.' }
  }
  if ($state.mode -ne 'off') { Install-Extension }
  if ($state.mode -eq 'standard' -or $WithPatches) { $null = Set-Patches }
  $rc = Invoke-Spx -n apply
  if ($rc -ne 0) { throw "Spicetify apply failed with exit code $rc." }
  if (-not (Test-MaxOutdated $state)) { $state.spotifyVersion = Get-SpotifyVersion }
  $state.pendingApply = $false
}

function Test-MaxOutdated($state) { $state.mode -eq 'max' -and (Get-SpotifyVersion) -ne [string]$state.spotifyVersion }

# Ad blocking or Spicetify is missing from Spotify, so it can't wait for the next opening.
function Test-MustRepair($state) {
  (Test-Path -LiteralPath $SpxExe) -and $state.mode -in 'standard', 'max' -and ((Get-SpotifyVersion) -ne [string]$state.spotifyVersion -or (Test-MaxBlocked $state) -or -not (Test-Applied))
}

function Get-LaunchFlags {
  if (-not (Test-Path -LiteralPath $SpxIni)) { return @() }
  $m = [regex]::Match([IO.File]::ReadAllText($SpxIni), '(?m)^\s*spotify_launch_flags[ \t]*=[ \t]*(.*?)[ \t\r]*$')
  if (-not $m.Success) { return @() }
  @($m.Groups[1].Value -split '\|' | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() })
}

# Sets a mode without opening Spotify, then puts the caller's own -NoStart choice back.
function Set-ModeClosed($state, $mode) {
  $was = $script:NoStart
  $script:NoStart = $true
  try { $null = Set-Mode $state $mode -Unattended }
  finally { $script:NoStart = $was }
}

# Puts SpotX in again after SpotX or Spotify changed. If that fails, Spotify keeps Adfree and the next check tries again.
# After an antivirus block only the user's own "Check and update now" or picking Max tries again.
function Update-Spotx($state) {
  try {
    if ($state.spotxBlocked -and $Action -ne 'update' -and -not (Test-MaxBlocked $state)) { throw $AntivirusText }
    Set-ModeClosed $state 'max'
    return $true
  } catch {
    Say "Could not update SpotX: $($_.Exception.Message)" 'Yellow'
  }
  $state.latestSpotx = ''
  if ($script:SpotxBlocked) { $state.spotxBlocked = $true }
  if ($state.spotxBlocked) { Say 'It is left alone until you pick Max or "Check and update now" in the installer.' 'Yellow' }
  Save-State $state
  # A layer that is already on a new Spotify was put there without SpotX.
  $lost = if (Test-Applied) { Test-MaxOutdated $state } else { -not (Test-SpotxPatched) }
  if ($lost -or -not (Test-Applied) -or $state.pendingApply) {
    Stop-Spotify
    if ($lost) {
      $null = Restore-SpotX
      $state.spotxId = ''
    }
    Update-Layer $state -WithPatches:$lost
    # This is as good as it gets for this Spotify, so the next opening doesn't do it all again.
    if ($state.spotxBlocked) { $state.spotifyVersion = Get-SpotifyVersion }
    Save-State $state
  }
  $false
}

function Start-Spotify([switch]$Minimized) {
  if ($NoStart -or -not (Test-Path -LiteralPath $SpotifyExe)) { return }
  $a = @(Get-LaunchFlags)
  if ($Autostart -or $Minimized) { $a += @('--autostart', '--minimized') }
  if ($a.Count) { Start-Process -FilePath $SpotifyExe -WorkingDirectory $SpotifyDir -ArgumentList $a }
  else { Start-Process -FilePath $SpotifyExe -WorkingDirectory $SpotifyDir }
}

# The Ad-free shortcut starts PowerShell, so on its own Windows gives Spotify's window a second taskbar icon.
# The shortcuts and the window share an app ID of their own, which joins them. Spotify's own ID would hide one of the two Start menu entries.
function Add-AppIdType {
  if ('SpicetifyInstaller.AppId' -as [type]) { return }
  Add-Type -ErrorAction Stop -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
namespace SpicetifyInstaller {
  public static class AppId {
    [StructLayout(LayoutKind.Sequential, Pack = 4)] public struct Key { public Guid Format; public uint Id; }
    [StructLayout(LayoutKind.Sequential)] public struct Value { public ushort Type; public ushort A, B, C; public IntPtr Text; public IntPtr Rest; }
    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IPropertyStore {
      void GetCount(out uint count);
      void GetAt(uint index, out Key key);
      void GetValue(ref Key key, out Value value);
      void SetValue(ref Key key, ref Value value);
      void Commit();
    }
    delegate bool Callback(IntPtr h, IntPtr l);
    [DllImport("user32.dll")] static extern bool EnumWindows(Callback c, IntPtr l);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint id);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
    [DllImport("ole32.dll")] static extern int PropVariantClear(ref Value value);
    [DllImport("shell32.dll", PreserveSig = false)] static extern void SHGetPropertyStoreForWindow(IntPtr h, ref Guid iid, out IPropertyStore store);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode, PreserveSig = false)]
    static extern void SHGetPropertyStoreFromParsingName(string path, IntPtr context, uint flags, ref Guid iid, out IPropertyStore store);
    [DllImport("shell32.dll", CharSet = CharSet.Unicode)] static extern void SHChangeNotify(int what, uint flags, string path, IntPtr extra);

    static bool Write(IPropertyStore store, string id) {
      Key key = new Key();
      key.Format = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
      key.Id = 5;
      Value value;
      store.GetValue(ref key, out value);
      bool same = value.Type == 31 && Marshal.PtrToStringUni(value.Text) == id;
      PropVariantClear(ref value);
      if (same) return false;
      value = new Value();
      value.Type = 31;
      value.Text = Marshal.StringToCoTaskMemUni(id);
      try {
        store.SetValue(ref key, ref value);
        store.Commit();
        return true;
      } finally { PropVariantClear(ref value); }
    }

    public static void SetFile(string path, string id) {
      Guid iid = typeof(IPropertyStore).GUID;
      IPropertyStore store;
      SHGetPropertyStoreFromParsingName(path, IntPtr.Zero, 2, ref iid, out store);
      bool changed;
      try { changed = Write(store, id); } finally { Marshal.ReleaseComObject(store); }
      if (changed) SHChangeNotify(0x2000, 0x1005, path, IntPtr.Zero);
    }

    // True once a window the user can see has the ID.
    public static bool SetWindows(int[] processes, string id) {
      bool seen = false;
      EnumWindows((h, l) => {
        uint owner;
        GetWindowThreadProcessId(h, out owner);
        if (Array.IndexOf(processes, (int)owner) < 0) return true;
        StringBuilder name = new StringBuilder(64);
        GetClassName(h, name, name.Capacity);
        if (!name.ToString().StartsWith("Chrome_WidgetWin")) return true;
        try {
          Guid iid = typeof(IPropertyStore).GUID;
          IPropertyStore store;
          SHGetPropertyStoreForWindow(h, ref iid, out store);
          try { Write(store, id); } finally { Marshal.ReleaseComObject(store); }
          if (IsWindowVisible(h)) seen = true;
        } catch { }
        return true;
      }, IntPtr.Zero);
      return seen;
    }
  }
}
'@
}

# Pins are left alone: the taskbar only reads them when they are made, and a changed one loses its picture.
function Set-ShortcutId {
  $found = @(
    Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('Programs')) -Filter 'Spotify (Ad-free).lnk' -Recurse -ErrorAction SilentlyContinue
    Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('Desktop')) -Filter 'Spotify (Ad-free).lnk' -Recurse -Depth 1 -ErrorAction SilentlyContinue
  )
  foreach ($f in $found) {
    try {
      Add-AppIdType
      [SpicetifyInstaller.AppId]::SetFile($f.FullName, $AppId)
    } catch { Write-Log "Could not set the taskbar ID of $($f.FullName): $($_.Exception.Message)" }
  }
}

function Join-TaskbarIcon {
  if ($NoStart -or $Autostart -or $env:SPX_NO_WINDOW) { return }
  try {
    Set-ShortcutId
    Add-AppIdType
    $wait = [Diagnostics.Stopwatch]::StartNew()
    while ($wait.Elapsed.TotalSeconds -lt $WindowSeconds) {
      $ids = @(Get-Process -Name Spotify -ErrorAction SilentlyContinue | ForEach-Object { $_.Id })
      if ($ids.Count) { if ([SpicetifyInstaller.AppId]::SetWindows([int[]]$ids, $AppId)) { return } }
      elseif ($wait.Elapsed.TotalSeconds -gt 5) { return }
      Start-Sleep -Milliseconds 100
    }
  } catch { Write-Log "Could not join Spotify's taskbar icons: $($_.Exception.Message)" }
}

function Show-Console {
  if ($Autostart -or $env:SPX_NO_WINDOW) { return }
  try { $Host.UI.RawUI.WindowTitle = 'Spotify - getting ready' } catch { }
  try {
    Add-Type -Name ConsoleWindow -Namespace SpicetifyInstaller -MemberDefinition '[DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);' -ErrorAction Stop
    [void][SpicetifyInstaller.ConsoleWindow]::ShowWindow([SpicetifyInstaller.ConsoleWindow]::GetConsoleWindow(), 9)
  } catch { }
}

function Test-Newer($latest, $have) {
  try { [version]([string]$latest) -gt [version]([string]$have) } catch { $false }
}

function Test-Skipped($name, $ver) { ('|' + [string]$script:State.skip + '|') -like "*|$($name):$ver|*" }

function Add-Skip($state, $name, $ver) {
  $items = @(([string]$state.skip -split '\|') | Where-Object { $_ -and $_ -notlike "$($name):*" })
  $items += "$($name):$ver"
  $state.skip = $items -join '|'
}

function Get-Arch {
  $a = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
  switch ($a) { 'ARM64' { 'arm64' } 'x86' { 'x32' } default { 'x64' } }
}

function Get-SpxVersion {
  if (-not (Test-Path -LiteralPath $SpxExe)) { return '' }
  try {
    $m = [regex]::Match([string](& $SpxExe -v 2>$null), '\d+(\.\d+)+')
    if ($m.Success) { return $m.Value }
  } catch { }
  ''
}

function Get-MarketVersion($dir = $MarketDir) {
  $js = Join-Path $dir 'extension.js'
  if (-not (Test-Path -LiteralPath $js)) { return '' }
  $t = [IO.File]::ReadAllText($js)
  $m = [regex]::Match($t, 'Marketplace v(\d+(\.\d+)+)')
  if (-not $m.Success) { $m = [regex]::Match($t, 'version:"(\d+(\.\d+)+)"') }
  if ($m.Success) { return $m.Groups[1].Value }
  ''
}

function Get-LatestRelease($repo) {
  if ($env:SPX_RELEASE_API) { $api = "$env:SPX_RELEASE_API/$($repo -replace '/', '-').json" } else { $api = "https://api.github.com/repos/$repo/releases/latest" }
  try {
    $r = Invoke-RestMethod -UseBasicParsing -TimeoutSec 15 -UserAgent $UserAgent -Headers @{ Accept = 'application/vnd.github+json' } -Uri $api
    $assets = @(foreach ($x in $r.assets) { [pscustomobject]@{ Name = [string]$x.name; Url = [string]$x.browser_download_url; Size = [long]$x.size; Digest = [string]$x.digest } })
    return [pscustomobject]@{ Tag = ([string]$r.tag_name -replace '^v', ''); RawTag = [string]$r.tag_name; Assets = $assets }
  } catch {
    Write-Log "GitHub API for $repo failed: $($_.Exception.Message)"
  }
  if ($env:SPX_RELEASE_API) { return $null }
  $resp = $null
  try {
    $req = [Net.HttpWebRequest]::Create("https://github.com/$repo/releases/latest")
    $req.AllowAutoRedirect = $false
    $req.Timeout = 15000
    $req.UserAgent = $UserAgent
    $resp = $req.GetResponse()
    $loc = [string]$resp.Headers['Location']
    if ($loc -match '/releases/tag/(v?([0-9][\w.\-]*))$') {
      return [pscustomobject]@{ Tag = $matches[2]; RawTag = $matches[1]; Assets = $null }
    }
  } catch {
    Write-Log "GitHub release page for $repo failed: $($_.Exception.Message)"
  } finally { if ($resp) { $resp.Close() } }
  $null
}

function Get-ReleaseAsset($repo, $rel, $name) {
  $prefix = "https://github.com/$repo/releases/download/"
  if ($rel.Assets) {
    $a = $rel.Assets | Where-Object { $_.Name -eq $name } | Select-Object -First 1
    if (-not $a) { throw "$repo $($rel.Tag) has no file named $name." }
    if (-not $env:SPX_RELEASE_API -and -not $a.Url.StartsWith($prefix, [StringComparison]::Ordinal)) { throw "$repo $($rel.Tag) points its download somewhere else." }
    return $a
  }
  [pscustomobject]@{ Name = $name; Url = "$prefix$($rel.RawTag)/$name"; Size = 0; Digest = '' }
}

function Save-Verified($asset, $path) {
  $part = $path + '.part'
  Remove-Item -LiteralPath $part -Force -ErrorAction SilentlyContinue
  Invoke-WebRequest -UseBasicParsing -TimeoutSec 300 -UserAgent $UserAgent -Uri $asset.Url -OutFile $part
  $len = (Get-Item -LiteralPath $part).Length
  if ($asset.Size -gt 0 -and $len -ne $asset.Size) { Remove-Item -LiteralPath $part -Force; throw "$($asset.Name) downloaded with the wrong size." }
  if ($asset.Digest -match '^sha256:([0-9a-fA-F]{64})$') {
    $want = $matches[1]
    $have = (Get-FileHash -LiteralPath $part -Algorithm SHA256).Hash
    if ($have -ne $want.ToUpperInvariant()) { Remove-Item -LiteralPath $part -Force; throw "$($asset.Name) failed its SHA-256 check." }
  }
  Move-Item -LiteralPath $part -Destination $path -Force
}

function Expand-Zip($zip, $dest) {
  Add-Type -AssemblyName System.IO.Compression.FileSystem
  if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
  New-Item -ItemType Directory -Path $dest -Force | Out-Null
  $full = [IO.Path]::GetFullPath($dest).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
  $z = [IO.Compression.ZipFile]::OpenRead($zip)
  try {
    foreach ($e in $z.Entries) {
      $target = [IO.Path]::GetFullPath((Join-Path $dest $e.FullName))
      if (-not $target.StartsWith($full, [StringComparison]::OrdinalIgnoreCase)) { throw 'The download has a file that points outside its folder.' }
      if ($e.FullName.EndsWith('/') -or $e.FullName.EndsWith('\')) { New-Item -ItemType Directory -Path $target -Force | Out-Null; continue }
      New-Item -ItemType Directory -Path (Split-Path -Parent $target) -Force | Out-Null
      [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $target, $true)
    }
  } finally { $z.Dispose() }
}

function New-StageTemp($name) {
  $tmp = Join-Path $StageDir ($name + '.' + [guid]::NewGuid().ToString('N') + '.tmp')
  New-Item -ItemType Directory -Path $tmp -Force | Out-Null
  $tmp
}

function Publish-Stage($name, $tmp) {
  $dst = Join-Path $StageDir $name
  if (-not (Enter-Lock 120)) { throw 'Another Spicetify Installer task is busy.' }
  try {
    if (Test-Path -LiteralPath $dst) { Remove-Item -LiteralPath $dst -Recurse -Force }
    Move-Item -LiteralPath $tmp -Destination $dst
  } finally { Exit-Lock }
}

function Get-StagedVersion($name) {
  $f = [IO.Path]::Combine($StageDir, $name, 'version.txt')
  if (Test-Path -LiteralPath $f) { return ([IO.File]::ReadAllText($f)).Trim() }
  ''
}

function Get-Staged {
  @(foreach ($n in 'cli', 'marketplace', 'installer') { if (Get-StagedVersion $n) { $n } })
}

function Save-StageCli($rel) {
  $tmp = New-StageTemp 'cli'
  try {
    $asset = Get-ReleaseAsset 'spicetify/cli' $rel ("spicetify-$($rel.Tag)-windows-$(Get-Arch).zip")
    $zip = Join-Path $tmp 'package.zip'
    Save-Verified $asset $zip
    Expand-Zip $zip (Join-Path $tmp 'files')
    Remove-Item -LiteralPath $zip -Force
    if (-not (Test-Path -LiteralPath ([IO.Path]::Combine($tmp, 'files', 'spicetify.exe')))) { throw 'The Spicetify download has no spicetify.exe in it.' }
    [IO.File]::WriteAllText((Join-Path $tmp 'version.txt'), $rel.Tag)
    Publish-Stage 'cli' $tmp
  } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } }
}

function Save-StageMarket($rel) {
  $tmp = New-StageTemp 'marketplace'
  try {
    $asset = Get-ReleaseAsset 'spicetify/marketplace' $rel 'marketplace.zip'
    $zip = Join-Path $tmp 'package.zip'
    Save-Verified $asset $zip
    $x = Join-Path $tmp 'x'
    Expand-Zip $zip $x
    $js = Get-ChildItem -LiteralPath $x -Filter 'extension.js' -File -Recurse | Where-Object { Test-Path -LiteralPath (Join-Path $_.DirectoryName 'index.js') } | Select-Object -First 1
    if (-not $js) { throw 'The Marketplace download is missing its files.' }
    Move-Item -LiteralPath $js.DirectoryName -Destination (Join-Path $tmp 'files')
    Remove-Item -LiteralPath $x, $zip -Recurse -Force -ErrorAction SilentlyContinue
    $v = Get-MarketVersion (Join-Path $tmp 'files')
    if ($v -and $v -ne $rel.Tag) { throw "The Marketplace download says it is v$v, not v$($rel.Tag)." }
    [IO.File]::WriteAllText((Join-Path $tmp 'version.txt'), $rel.Tag)
    Publish-Stage 'marketplace' $tmp
  } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } }
}

function Get-KeyPath {
  foreach ($p in @((Join-Path $Base 'update-key.xml'), (Join-Path $PSScriptRoot 'update-key.xml'))) { if (Test-Path -LiteralPath $p) { return $p } }
  ''
}

function Test-Signature([byte[]]$data, [string]$sig) {
  $key = Get-KeyPath
  if (-not $key -or -not $sig) { return $false }
  $rsa = [Security.Cryptography.RSA]::Create()
  try {
    $rsa.FromXmlString([IO.File]::ReadAllText($key))
    $rsa.VerifyData($data, [Convert]::FromBase64String($sig), [Security.Cryptography.HashAlgorithmName]::SHA256, [Security.Cryptography.RSASignaturePadding]::Pkcs1)
  } catch { $false } finally { $rsa.Dispose() }
}

function Read-Embedded([string[]]$lines) {
  $files = @{}
  $name = $null
  $sb = $null
  foreach ($l in $lines) {
    if (-not $name -and $l -match '^#(PS|FILE):([\w.\-]+)$') {
      $name = $matches[2]
      if ($matches[1] -eq 'PS') { $name += '.ps1' }
      $sb = New-Object Text.StringBuilder
    } elseif ($name -and $l -eq '#END') {
      $files[$name] = $sb.ToString()
      $name = $null
    } elseif ($name) {
      [void]$sb.Append($l).Append("`r`n")
    }
  }
  $files
}

function Get-Manifest($state) {
  if (-not (Test-SafeUrl $state.updateUrl) -or -not (Get-KeyPath)) { return $null }
  $m = Invoke-RestMethod -UseBasicParsing -TimeoutSec 15 -UserAgent $UserAgent -Uri $state.updateUrl
  if (-not ($m.build -as [int]) -or -not (Test-SafeUrl $m.url) -or -not ([string]$m.sha256 -match '^[0-9a-fA-F]{64}$')) { throw 'The installer update notice is not in the right format.' }
  $m
}

function Save-StageInstaller($m) {
  $tmp = New-StageTemp 'installer'
  try {
    $bat = Join-Path $tmp 'Spicetify_Installer.bat'
    Invoke-WebRequest -UseBasicParsing -TimeoutSec 120 -UserAgent $UserAgent -Uri $m.url -OutFile $bat
    $bytes = [IO.File]::ReadAllBytes($bat)
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $hash = [BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-', '' } finally { $sha.Dispose() }
    if ($hash -ne ([string]$m.sha256).ToUpperInvariant()) { throw 'The installer update failed its SHA-256 check.' }
    if (-not (Test-Signature $bytes ([string]$m.signature))) { throw 'The installer update is not signed with your update key.' }
    $lines = [IO.File]::ReadAllLines($bat)
    if (-not ($lines -contains "set SPX_BUILD=$([int]$m.build)")) { throw 'The installer update has a different build number inside it.' }
    $files = Read-Embedded $lines
    foreach ($f in 'engine.ps1', 'adfree.js', 'adfree-patch.ini') { if (-not $files.ContainsKey($f)) { throw "The installer update is missing $f." } }
    $errs = $null
    [void][Management.Automation.Language.Parser]::ParseInput($files['engine.ps1'], [ref]$null, [ref]$errs)
    if ($errs.Count) { throw 'The installer update has a broken engine script.' }
    [IO.File]::WriteAllText((Join-Path $tmp 'build.txt'), [string][int]$m.build)
    [IO.File]::WriteAllText((Join-Path $tmp 'version.txt'), ([string]$m.version -replace '[^\w.\-]', ''))
    Publish-Stage 'installer' $tmp
  } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue } }
}

function Write-LatestCache($state) {
  $staged = @(foreach ($n in Get-Staged) {
      $label = switch ($n) { 'cli' { 'Spicetify' } 'marketplace' { 'Marketplace' } default { 'Installer' } }
      "$label v$(Get-StagedVersion $n)"
    }
    if (-not $state.spotxBlocked -and (Test-SpotxOutdated $state)) { 'SpotX' }) -join ', '
  $auto = if ($state.autoUpdate) { '1' } else { '0' }
  $blocked = if ($state.mode -eq 'max' -and $state.spotxBlocked) { '1' }
  $checked = ''
  try { if ($state.lastCheck) { $checked = '{0:yyyy-MM-dd HH:mm}' -f ([datetime]::Parse([string]$state.lastCheck, [Globalization.CultureInfo]::InvariantCulture).ToLocalTime()) } } catch { }
  $vals = [ordered]@{
    LATEST_SPX = $state.latestSpicetify; LATEST_MP = $state.latestMarketplace; LATEST_INST = $state.latestInstaller
    STAGED = $staged; AUTOUPD = $auto; LASTCHECK = $checked; SPOTXAV = $blocked
  }
  $sb = New-Object Text.StringBuilder
  foreach ($k in $vals.Keys) { [void]$sb.Append('set "V_' + $k + '=' + (([string]$vals[$k]) -replace '[^\w .,:+()-]', '') + '"' + "`r`n") }
  try { Write-Atomic (Join-Path $CacheDir 'latest.cmd') $sb.ToString() } catch { }
}

# -Only looks at just the named parts, for when the rest is known to be current or not answering.
function Invoke-Check($state, [switch]$Now, [switch]$StageAlways, [string[]]$Only) {
  if (-not $Now -and $state.lastCheck) {
    try {
      $last = [datetime]::Parse([string]$state.lastCheck, [Globalization.CultureInfo]::InvariantCulture).ToUniversalTime()
      if (((Get-Date).ToUniversalTime() - $last).TotalHours -lt $CheckHours) { return }
    } catch { }
  }
  $script:State = $state
  $stage = $StageAlways -or $state.autoUpdate
  $found = [ordered]@{}
  if ((-not $Only -or 'cli' -in $Only) -and (Test-Path -LiteralPath $SpxExe)) {
    try {
      $rel = Get-LatestRelease 'spicetify/cli'
      if ($rel) {
        $found.latestSpicetify = $rel.Tag
        if ($stage -and (Test-Newer $rel.Tag (Get-SpxVersion)) -and (Get-StagedVersion 'cli') -ne $rel.Tag -and -not (Test-Skipped 'cli' $rel.Tag)) {
          Say "Downloading Spicetify v$($rel.Tag)..." 'Cyan'
          Save-StageCli $rel
        }
      }
    } catch { Say "Spicetify update check failed: $($_.Exception.Message)" 'Yellow' }
  }
  if ((-not $Only -or 'marketplace' -in $Only) -and (Test-Path -LiteralPath $MarketDir)) {
    try {
      $rel = Get-LatestRelease 'spicetify/marketplace'
      if ($rel) {
        $found.latestMarketplace = $rel.Tag
        if ($stage -and (Test-Newer $rel.Tag (Get-MarketVersion)) -and (Get-StagedVersion 'marketplace') -ne $rel.Tag -and -not (Test-Skipped 'marketplace' $rel.Tag)) {
          Say "Downloading Marketplace v$($rel.Tag)..." 'Cyan'
          Save-StageMarket $rel
        }
      }
    } catch { Say "Marketplace update check failed: $($_.Exception.Message)" 'Yellow' }
  }
  try {
    $m = if (-not $Only -or 'installer' -in $Only) { Get-Manifest $state }
    if ($m) {
      $found.latestInstaller = [string]$m.version -replace '[^\w.\-]', ''
      $found.latestInstallerBuild = [int]$m.build
      if ($stage -and [int]$m.build -gt [int]$state.installerBuild -and -not (Test-Skipped 'installer' ([int]$m.build)) -and (Get-StagedVersion 'installer') -ne $found.latestInstaller) {
        Say "Downloading installer v$($found.latestInstaller)..." 'Cyan'
        Save-StageInstaller $m
      }
    }
  } catch { Say "Installer update check failed: $($_.Exception.Message)" 'Yellow' }
  if ($stage -and $state.mode -eq 'max' -and -not $state.spotxBlocked -and (-not $Only -or 'spotx' -in $Only)) {
    $id = Get-SpotxId
    if ($id) { $found.latestSpotx = $id }
  }
  if (Enter-Lock 60) {
    try {
      $fresh = Read-State
      foreach ($k in $found.Keys) { $fresh[$k] = $found[$k] }
      if (-not $Only) { $fresh.lastCheck = (Get-Date).ToUniversalTime().ToString('o') }
      Save-State $fresh
      foreach ($k in @($fresh.Keys)) { $state[$k] = $fresh[$k] }
    } finally { Exit-Lock }
  }
}

# Asks for all the latest versions at once, so opening Spotify waits about as long as the slowest answer and never longer than $OpenCheckSeconds.
function Get-OnlineVersions($state) {
  $urls = [ordered]@{}
  foreach ($x in @{ Key = 'cli'; Repo = 'spicetify/cli'; Path = $SpxExe }, @{ Key = 'marketplace'; Repo = 'spicetify/marketplace'; Path = $MarketDir }) {
    if (-not (Test-Path -LiteralPath $x.Path)) { continue }
    if ($env:SPX_RELEASE_API) { $urls[$x.Key] = "$env:SPX_RELEASE_API/$($x.Repo -replace '/', '-').json" } else { $urls[$x.Key] = "https://github.com/$($x.Repo)/releases/latest" }
  }
  if ((Test-SafeUrl $state.updateUrl) -and (Get-KeyPath)) { $urls.installer = [string]$state.updateUrl }
  if ($state.mode -eq 'max' -and -not $state.spotxBlocked) { for ($i = 0; $i -lt $SpotxParts.Count; $i++) { $urls["spotx$i"] = "$SpotxMain/$($SpotxParts[$i].Path)" } }
  $r = [pscustomobject]@{ Complete = $true; Cli = ''; Marketplace = ''; Build = 0; Version = ''; Spotx = '' }
  if (-not $urls.Count) { return $r }
  Add-Type -AssemblyName System.Net.Http
  [Net.ServicePointManager]::DefaultConnectionLimit = 10
  $follow = New-Object Net.Http.HttpClient
  $handler = New-Object Net.Http.HttpClientHandler
  $handler.AllowAutoRedirect = $false
  $stay = New-Object Net.Http.HttpClient $handler
  try {
    $tasks = [ordered]@{}
    foreach ($c in $follow, $stay) {
      $c.Timeout = [TimeSpan]::FromSeconds($OpenCheckSeconds)
      [void]$c.DefaultRequestHeaders.TryAddWithoutValidation('User-Agent', $UserAgent)
    }
    foreach ($k in $urls.Keys) {
      $c = if ($k -in 'cli', 'marketplace') { $stay } else { $follow }
      $tasks[$k] = $c.GetAsync([string]$urls[$k])
    }
    try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($tasks.Values), $OpenCheckSeconds * 1000) } catch { }
    $ids = @()
    foreach ($k in $tasks.Keys) {
      try {
        $task = $tasks[$k]
        if ($task.Status -ne 'RanToCompletion') { throw 'no answer' }
        $resp = $task.Result
        if ($k -in 'cli', 'marketplace') {
          if ($env:SPX_RELEASE_API) { $tag = [string]($resp.Content.ReadAsStringAsync().Result | ConvertFrom-Json).tag_name }
          else { $tag = [regex]::Match([string]$resp.Headers.Location, '/releases/tag/([^/?#]+)$').Groups[1].Value }
          if ($tag -notmatch '^v?(\d[\w.\-]*)$') { throw "unexpected answer ($([int]$resp.StatusCode))" }
          if ($k -eq 'cli') { $r.Cli = $matches[1] } else { $r.Marketplace = $matches[1] }
          continue
        }
        if (-not $resp.IsSuccessStatusCode) { throw "answer $([int]$resp.StatusCode)" }
        $bytes = $resp.Content.ReadAsByteArrayAsync().Result
        if ($k -eq 'installer') {
          $m = [Text.Encoding]::UTF8.GetString($bytes).TrimStart([char]0xFEFF) | ConvertFrom-Json
          if (-not ($m.build -as [int])) { throw 'unexpected answer' }
          $r.Build = [int]$m.build
          $r.Version = [string]$m.version -replace '[^\w.\-]', ''
        } else {
          $ids += Get-SpotxPartId $bytes $SpotxParts[[int]$k.Substring(5)].Look
        }
      } catch {
        $r.Complete = $false
        Write-Log "Quick update check, $($k): $($_.Exception.Message)"
      }
    }
    if ($ids.Count -eq $SpotxParts.Count) { $r.Spotx = $ids -join '-' }
  } finally {
    $follow.Dispose()
    $stay.Dispose()
  }
  $r
}

function Get-WantedUpdates($state, $online) {
  $script:State = $state
  $w = @()
  if ($online.Cli -and (Test-Newer $online.Cli (Get-SpxVersion)) -and -not (Test-Skipped 'cli' $online.Cli)) { $w += "cli:$($online.Cli)" }
  if ($online.Marketplace -and (Test-Newer $online.Marketplace (Get-MarketVersion)) -and -not (Test-Skipped 'marketplace' $online.Marketplace)) { $w += "marketplace:$($online.Marketplace)" }
  if ($online.Build -gt [int]$state.installerBuild -and -not (Test-Skipped 'installer' $online.Build)) { $w += "installer:$($online.Build)" }
  if (-not $state.spotxBlocked -and $online.Spotx -and $online.Spotx -ne [string]$state.spotxId) { $w += "spotx:$($online.Spotx)" }
  $w
}

function Get-UnixTime { [long]([DateTime]::UtcNow - [DateTime]'1970-01-01').TotalSeconds }

# An update that didn't go in is left alone for a few hours, so a broken one can't slow down every opening of Spotify. Saved as "name:version@time|...".
function Get-Holds($state) {
  $holds = [ordered]@{}
  foreach ($item in [string]$state.heldUpdates -split '\|') {
    if ($item -match '^(.+)@(\d{1,12})$' -and [Math]::Abs((Get-UnixTime) - [long]$matches[2]) -lt $RetryHours * 3600) { $holds[$matches[1]] = $matches[2] }
  }
  $holds
}

function Save-OpenCheck($state, $online, [string[]]$Failed) {
  if (-not (Enter-Lock 5)) { return }
  try {
    $fresh = Read-State
    if ($online.Cli) { $fresh.latestSpicetify = $online.Cli }
    if ($online.Marketplace) { $fresh.latestMarketplace = $online.Marketplace }
    if ($online.Build) { $fresh.latestInstallerBuild = $online.Build; $fresh.latestInstaller = $online.Version }
    if ($online.Complete) { $fresh.lastCheck = (Get-Date).ToUniversalTime().ToString('o') }
    $holds = Get-Holds $fresh
    foreach ($item in $Failed) { if ($item) { $holds[$item] = Get-UnixTime } }
    $fresh.heldUpdates = @($holds.Keys | ForEach-Object { "$_@$($holds[$_])" }) -join '|'
    Save-State $fresh
    foreach ($k in @($fresh.Keys)) { $state[$k] = $fresh[$k] }
  } catch { Write-Log "Could not save the update check: $($_.Exception.Message)" } finally { Exit-Lock }
}

function Restore-Previous($name) {
  $prev = Join-Path $PrevDir $name
  if (-not (Test-Path -LiteralPath $prev)) { return $false }
  if ($name -eq 'cli') {
    Copy-Item -Path (Join-Path $prev '*') -Destination $SpxDir -Recurse -Force
  } elseif ($name -eq 'installer') {
    $undo = Join-Path $prev 'undo.txt'
    if (-not (Test-Path -LiteralPath $undo)) { return $false }
    $was, $new = [IO.File]::ReadAllText($undo).Trim() -split '\|'
    foreach ($n in $EngineFiles + 'build.txt') {
      $kept = Join-Path $prev $n
      $live = Join-Path $Base $n
      if (Test-Path -LiteralPath $kept) { Copy-Item -LiteralPath $kept -Destination $live -Force }
      elseif (Test-Path -LiteralPath $live) { Remove-Item -LiteralPath $live -Force }
    }
    Remove-Item -LiteralPath (Join-Path $InstDir "Spicetify_Installer-$new.bat") -Force -ErrorAction SilentlyContinue
    $script:State.installerBuild = [int]$was
  } else {
    if (Test-Path -LiteralPath $MarketDir) { Get-ChildItem -LiteralPath $MarketDir -Force | Remove-Item -Recurse -Force }
    else { New-Item -ItemType Directory -Path $MarketDir -Force | Out-Null }
    Copy-Item -Path (Join-Path $prev '*') -Destination $MarketDir -Recurse -Force
  }
  $label = switch ($name) { 'cli' { 'Spicetify' } 'installer' { 'installer files' } default { 'Marketplace' } }
  Say "Put the previous $label back." 'Yellow'
  $true
}

function Install-Staged($state) {
  $result = [pscustomobject]@{ Rebackup = $false; Layer = $false; Done = @(); Previous = @{} }
  $v = Get-StagedVersion 'cli'
  if ($v) {
    $src = [IO.Path]::Combine($StageDir, 'cli', 'files')
    try {
      if (Test-Path -LiteralPath $SpxExe) {
        Say "Updating Spicetify to v$v..." 'Cyan'
        $prev = Join-Path $PrevDir 'cli'
        if (Test-Path -LiteralPath $prev) { Remove-Item -LiteralPath $prev -Recurse -Force }
        New-Item -ItemType Directory -Path $prev -Force | Out-Null
        Copy-Item -Path (Join-Path $SpxDir '*') -Destination $prev -Recurse -Force
        $old = $SpxExe + '.old'
        Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
        Move-Item -LiteralPath $SpxExe -Destination $old -Force
        try {
          Copy-Item -Path (Join-Path $src '*') -Destination $SpxDir -Recurse -Force
          if ((Get-SpxVersion) -ne $v) { throw "Spicetify v$v did not start." }
        } catch {
          $why = $_
          Remove-Item -LiteralPath $SpxExe -Force -ErrorAction SilentlyContinue
          if (-not (Test-Path -LiteralPath $SpxExe)) { Move-Item -LiteralPath $old -Destination $SpxExe -Force }
          try { $null = Restore-Previous 'cli' } catch { Write-Log "Could not put every Spicetify file back: $($_.Exception.Message)" }
          throw $why
        }
        Remove-Item -LiteralPath $old -Force -ErrorAction SilentlyContinue
        $result.Rebackup = $true
        $result.Done += "Spicetify v$v"
        $result.Previous['cli'] = $v
      }
    } catch {
      Say "Could not update Spicetify: $($_.Exception.Message)" 'Yellow'
      Add-Skip $state 'cli' $v
    }
    Remove-Item -LiteralPath (Join-Path $StageDir 'cli') -Recurse -Force -ErrorAction SilentlyContinue
  }
  $v = Get-StagedVersion 'marketplace'
  if ($v) {
    $src = [IO.Path]::Combine($StageDir, 'marketplace', 'files')
    try {
      if (Test-Path -LiteralPath $MarketDir) {
        Say "Updating Marketplace to v$v..." 'Cyan'
        $prev = Join-Path $PrevDir 'marketplace'
        if (Test-Path -LiteralPath $prev) { Remove-Item -LiteralPath $prev -Recurse -Force }
        New-Item -ItemType Directory -Path $PrevDir -Force | Out-Null
        Copy-Item -LiteralPath $MarketDir -Destination $prev -Recurse -Force
        Get-ChildItem -LiteralPath $MarketDir -Force | Remove-Item -Recurse -Force
        Copy-Item -Path (Join-Path $src '*') -Destination $MarketDir -Recurse -Force
        $result.Layer = $true
        $result.Done += "Marketplace v$v"
        $result.Previous['marketplace'] = $v
      }
    } catch {
      Say "Could not update Marketplace: $($_.Exception.Message)" 'Yellow'
      $null = Restore-Previous 'marketplace'
      Add-Skip $state 'marketplace' $v
    }
    Remove-Item -LiteralPath (Join-Path $StageDir 'marketplace') -Recurse -Force -ErrorAction SilentlyContinue
  }
  $v = Get-StagedVersion 'installer'
  if ($v) {
    $dir = Join-Path $StageDir 'installer'
    $build = 0
    $saved = $false
    try {
      $build = [int]([IO.File]::ReadAllText((Join-Path $dir 'build.txt')).Trim())
      if ($build -gt [int]$state.installerBuild) {
        Say "Updating the installer and Adfree to v$v..." 'Cyan'
        $bat = Join-Path $dir 'Spicetify_Installer.bat'
        $files = Read-Embedded ([IO.File]::ReadAllLines($bat))
        $prev = Join-Path $PrevDir 'installer'
        if (Test-Path -LiteralPath $prev) { Remove-Item -LiteralPath $prev -Recurse -Force }
        New-Item -ItemType Directory -Path $prev -Force | Out-Null
        foreach ($name in $EngineFiles + 'build.txt') {
          $live = Join-Path $Base $name
          if (Test-Path -LiteralPath $live) { Copy-Item -LiteralPath $live -Destination $prev -Force }
        }
        [IO.File]::WriteAllText((Join-Path $prev 'undo.txt'), "$([int]$state.installerBuild)|$build")
        $saved = $true
        foreach ($name in $EngineFiles) {
          if (-not $files.ContainsKey($name)) { continue }
          Write-Atomic (Join-Path $Base $name) $files[$name] -Bom:($name -like '*.ps1')
        }
        New-Item -ItemType Directory -Path $InstDir -Force | Out-Null
        Copy-Item -LiteralPath $bat -Destination (Join-Path $InstDir "Spicetify_Installer-$build.bat") -Force
        Get-ChildItem -LiteralPath $InstDir -Filter 'Spicetify_Installer-*.bat' | Sort-Object { [int]($_.BaseName -replace '\D', '') } -Descending | Select-Object -Skip 2 | Remove-Item -Force -ErrorAction SilentlyContinue
        $state.installerBuild = $build
        Write-Atomic (Join-Path $Base 'build.txt') ([string]$build)
        if ($state.mode -ne 'off') { $result.Layer = $true }
        $result.Done += "installer v$v"
        $result.Previous['installer'] = $build
      }
    } catch {
      Say "Could not update the installer: $($_.Exception.Message)" 'Yellow'
      if ($saved) { try { $null = Restore-Previous 'installer' } catch { Write-Log "Could not put every installer file back: $($_.Exception.Message)" } }
      Add-Skip $state 'installer' $build
    }
    Remove-Item -LiteralPath $dir -Recurse -Force -ErrorAction SilentlyContinue
  }
  $result
}

function Invoke-StagedUpdates($state) {
  $script:State = $state
  $r = Install-Staged $state
  if ($r.Rebackup -or $r.Layer -or $state.pendingApply) {
    try {
      Update-Layer $state -Rebackup:$r.Rebackup
    } catch {
      Say "Spicetify could not apply after the update: $($_.Exception.Message)" 'Yellow'
      $rolled = $false
      foreach ($n in @($r.Previous.Keys)) {
        if (Restore-Previous $n) {
          $rolled = $true
          Add-Skip $state $n $r.Previous[$n]
        }
      }
      if (-not $rolled) { Save-State $state; throw }
      Update-Layer $state -Rebackup
      $r.Done = @()
    }
  }
  Save-State $state
  if ($r.Done.Count) { Say ('Updated: ' + ($r.Done -join ', ')) 'Green' }
  $r
}

function Start-Background($state, [switch]$Now) {
  if ($env:SPX_NO_BACKGROUND) { return }
  $due = $true
  if ($state.lastCheck) {
    try { $due = ((Get-Date).ToUniversalTime() - [datetime]::Parse([string]$state.lastCheck, [Globalization.CultureInfo]::InvariantCulture).ToUniversalTime()).TotalHours -ge $CheckHours } catch { }
  }
  $watch = (Test-Path -LiteralPath $SpxExe) -and (Test-SpotifyUpdatePending)
  $mark = Join-Path $Base 'shortcuts.txt'
  $links = (Test-Path -LiteralPath $mark) -and ((Get-Date) - (Get-Item -LiteralPath $mark).LastWriteTime).TotalHours -ge $CheckHours
  if (-not ($watch -or $due -or $links -or $Now)) { return }
  $a = @('-NoProfile', '-NonInteractive', '-WindowStyle', 'Hidden', '-ExecutionPolicy', 'RemoteSigned', '-File', ('"' + $PSCommandPath + '"'), 'background')
  if ($watch) { $a += @('-Value', 'watch') } else { $a += @('-Value', 'links') }
  if ($Now) { $a += '-Force' }
  try { Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList $a -WindowStyle Hidden } catch { Write-Log "Could not start the background check: $($_.Exception.Message)" }
}

function Repair-Shortcuts {
  $script = [IO.Path]::Combine($Base, 'app', 'shortcuts.ps1')
  $mark = Join-Path $Base 'shortcuts.txt'
  if (-not (Test-Path -LiteralPath $script) -or -not (Test-Path -LiteralPath $mark)) { return }
  $links = ([IO.File]::ReadAllText($mark)).Trim()
  if ($links -notin 'engine', 'adfree') { return }
  $env:SPX_TARGET = 'engine'
  if ($links -eq 'adfree') { $env:SPX_NO_NEW_LINK = '1' } else { $env:SPX_NO_NEW_LINK = $null }
  try { & $script *>&1 | ForEach-Object { Write-Log ([string]$_) } } catch { Write-Log "Shortcut check failed: $($_.Exception.Message)" }
}

function Watch-SpotifyUpdate($state) {
  $deadline = (Get-Date).AddMinutes($WatchMinutes)
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 5
    $v = Get-SpotifyVersion
    if (-not $v -or $v -eq $state.spotifyVersion) { continue }
    $stable = 0
    $until = (Get-Date).AddMinutes(3)
    while ($stable -lt 4 -and (Get-Date) -lt $until) {
      Start-Sleep -Seconds 5
      $now = Get-SpotifyVersion
      if ($now -eq $v) { $stable++ } else { $v = $now; $stable = 0 }
    }
    if (-not (Enter-Lock 600)) { return }
    try {
      $fresh = Read-State
      if ((Get-SpotifyVersion) -eq $fresh.spotifyVersion -and (Test-Applied)) { return }
      $wasRunning = Test-SpotifyRunning
      Write-Log "Spotify updated itself to $v while open; setting it up again."
      $was = $script:NoStart
      $script:NoStart = $true
      try {
        if ($fresh.mode -eq 'max') { $null = Update-Spotx $fresh }
        elseif ($fresh.mode -eq 'standard') { $null = Set-Mode $fresh 'standard' -Unattended }
        else { Stop-Spotify; Update-Layer $fresh -Rebackup; Save-State $fresh }
      } catch { Write-Log ('ERROR: ' + $_.Exception.Message) }
      finally { $script:NoStart = $was }
      if ($wasRunning -and -not (Test-SpotifyRunning)) { Start-Spotify; Join-TaskbarIcon }
    } finally { Exit-Lock }
    return
  }
}

try {
  New-Item -ItemType Directory -Path $Base -Force | Out-Null
  Limit-Log
  $state = Read-State
  $script:State = $state
  switch ($Action) {
    'status' {
      $o = [ordered]@{
        mode = $state.mode; spotxPatched = ((Test-SpotxPatched) -or (Test-Path -LiteralPath (Join-Path $SpotifyDir 'Spotify.dll.bak')))
        applied = (Test-Applied); spotifyVersion = (Get-SpotifyVersion); recorded = $state.spotifyVersion
        autoUpdate = [bool]$state.autoUpdate; lastCheck = $state.lastCheck; staged = @(Get-Staged)
      }
      $o | ConvertTo-Json -Compress
      exit 0
    }
    'prepare' {
      if (-not (Enter-Lock 600)) { throw 'Another Spicetify Installer task is busy.' }
      $state = Read-State
      $script:State = $state
      Set-CliDefaults
      $state.spotifyVersion = Get-SpotifyVersion
      Save-State $state
      exit 0
    }
    'autoupdate' {
      if ($Value -notin 'on', 'off') { throw 'Use -Value on or -Value off.' }
      if (-not (Enter-Lock 60)) { throw 'Another Spicetify Installer task is busy.' }
      $state = Read-State
      $script:State = $state
      $state.autoUpdate = $Value -eq 'on'
      Save-State $state
      exit 0
    }
    'check' {
      Invoke-Check $state -Now:$Force
      Write-LatestCache $state
      exit 0
    }
    'background' {
      Invoke-Check $state -Now:$Force
      if ($Value -eq 'watch') {
        Watch-SpotifyUpdate $state
        Repair-Shortcuts
      } elseif ($Value -eq 'links') {
        Repair-Shortcuts
      }
      exit 0
    }
    'update' {
      Say 'Checking for updates...' 'Cyan'
      Invoke-Check $state -Now -StageAlways
      $blocked = Test-MaxBlocked $state
      if (-not @(Get-Staged).Count -and -not $blocked -and -not (Test-SpotxOutdated $state)) {
        Say 'Everything is up to date.' 'Green'
        exit 0
      }
      if (-not (Enter-Lock 600)) { throw 'Another Spicetify Installer task is busy.' }
      $state = Read-State
      $blocked = Test-MaxBlocked $state
      if (-not @(Get-Staged).Count -and -not $blocked -and -not (Test-SpotxOutdated $state)) { exit 0 }
      $script:Closed = $true
      Stop-Spotify
      $r = Invoke-StagedUpdates $state
      $repaired = $false
      if ($blocked -or (Test-MaxOutdated $state) -or (Test-SpotxOutdated $state)) { $repaired = Update-Spotx $state }
      Start-Spotify
      Join-TaskbarIcon
      if (-not $r.Done.Count -and -not $repaired) { exit 1 }
      exit 0
    }
    'shortcuts' {
      Set-ShortcutId
      exit 0
    }
    'launch' {
      if ($Autostart -and (Test-SpotifyRunning)) { exit 0 }
      $hasSpx = Test-Path -LiteralPath $SpxExe
      $busy = Test-SpotifyBusy
      $online = $null
      $wanted = @()
      if ($hasSpx -and $state.autoUpdate -and -not $busy -and -not $Autostart -and -not $env:SPX_NO_OPEN_CHECK) {
        try {
          $online = Get-OnlineVersions $state
          $holds = Get-Holds $state
          $wanted = @(Get-WantedUpdates $state $online | Where-Object { -not $holds.Contains($_) })
          if ($wanted.Count) {
            Show-Console
            Say 'Found an update. Spotify opens as soon as it is in.' 'Cyan'
            Invoke-Check $state -Now -Only @($wanted | ForEach-Object { ($_ -split ':')[0] })
          } else {
            Save-OpenCheck $state $online
          }
        } catch { Write-Log "Update check at opening failed: $($_.Exception.Message)" }
      }
      $ver = Get-SpotifyVersion
      $changed = $ver -ne [string]$state.spotifyVersion
      $need = $Force -or @(Get-Staged).Count -gt 0 -or $state.pendingApply -or ($hasSpx -and ($changed -or -not (Test-Applied)))
      if ($hasSpx -and ((Test-MaxBlocked $state) -or (Test-SpotxOutdated $state))) { $need = $true }
      if (-not $need -and $hasSpx -and $state.mode -ne 'off' -and -not (Test-ExtensionCurrent)) { $need = $true }
      # Music may have started while the check ran.
      $busy = Test-SpotifyBusy
      if ($need -and $busy) { $need = Test-MustRepair $state }
      if ($need) {
        Show-Console
        Say 'Getting Spotify ready. This only happens after an update.' 'Cyan'
        if (Enter-Lock 600) {
          try {
            $state = Read-State
            $script:State = $state
            $busy = Test-SpotifyBusy
            if ($busy -and -not (Test-MustRepair $state)) {
              Say 'Spotify is in use, so the update waits for the next time you open it.' 'Yellow'
            } else {
              Stop-Spotify
              if ($state.mode -ne 'off' -and -not (Test-ExtensionCurrent)) { $state.pendingApply = $true }
              if (@(Get-Staged).Count) { $null = Invoke-StagedUpdates $state }
              $ver = Get-SpotifyVersion
              $changed = $ver -ne [string]$state.spotifyVersion
              if ($hasSpx -and (Test-Path -LiteralPath $SpotifyExe)) {
                if ($state.mode -eq 'max' -and ($Force -or $changed -or (Test-MaxBlocked $state) -or -not (Test-Applied) -or (Test-SpotxOutdated $state))) {
                  $null = Update-Spotx $state
                } elseif ($state.mode -eq 'standard' -and ($Force -or $changed -or -not (Test-Applied))) {
                  Set-ModeClosed $state 'standard'
                } elseif ($changed -or $state.pendingApply -or -not (Test-Applied)) {
                  Update-Layer $state -Rebackup:($changed -or -not (Test-Applied))
                  Save-State $state
                }
              }
            }
          } catch {
            Say ('ERROR: ' + $_.Exception.Message) 'Red'
          } finally { Exit-Lock }
        } else {
          Say 'Another setup is still running, so Spotify opens as it is.' 'Yellow'
        }
      }
      if ($wanted.Count -and -not $busy) {
        try { Save-OpenCheck $state $online @(Get-WantedUpdates (Read-State) $online | Where-Object { $_ -in $wanted }) } catch { Write-Log "Could not see what is still to update: $($_.Exception.Message)" }
      }
      Start-Spotify
      Start-Background $state -Now:($online -and -not $online.Complete)
      Join-TaskbarIcon
      exit 0
    }
    default {
      if (-not (Enter-Lock 600)) { throw 'Another Spicetify Installer task is busy.' }
      $state = Read-State
      $null = Set-Mode $state $Action
      exit 0
    }
  }
} catch {
  Say ('ERROR: ' + $_.Exception.Message) 'Red'
  if ($Action -eq 'launch' -or $script:Closed) { Start-Spotify }
  exit 1
} finally {
  if ($script:SpotxTemp) { Remove-Item -LiteralPath $script:SpotxTemp -Recurse -Force -ErrorAction SilentlyContinue }
  Exit-Lock
}
