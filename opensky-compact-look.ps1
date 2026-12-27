# Gives Opensky (github.com/saadkamal/opensky) a black arrow pointer and a compact bar.
# Unofficial. Not made or supported by the Opensky project.
# Use: right-click this file > "Run with PowerShell".
# It only changes how things are drawn, inside resources\app.asar, and keeps a copy of the original.
# Parts of the styles are adapted from Opensky, MIT License, Copyright (c) 2026 Saad Kamal and Opensky contributors.
param(
  [ValidateSet('', 'apply', 'undo')][string]$Action = '',
  [string]$Folder = ''
)
$ErrorActionPreference = 'Stop'
$interactive = -not $Action
$latin = [Text.Encoding]::GetEncoding(28591)
$ordinal = [StringComparison]::Ordinal
$mark = 'opensky-cursor-seta'
$currentMark = 'opensky-estilo-2'

$newPointerJs = @'
'<svg viewBox="0 0 24 24"><path d="M3 2v18l4.5-4.2 3.1 6.7 3-1.4-3.1-6.5 6.2-.2z"/></svg>';
    peak.className = "pointer";
    document.body.append(peak);
'@
$newPointerCss = @'
/* opensky-cursor-seta opensky-estilo-2 */
.pointer {
  animation: pointer-fade var(--motion-quick) var(--ease-out);
  filter: drop-shadow(0 1px 2px rgb(0 0 0 / 0.45));
  height: 30px;
  left: 0;
  margin: -1.8px 0 0 -3.1px;
  position: absolute;
  top: 0;
  transition: transform var(--motion-quick) var(--ease-out);
  width: 30px;
}
.pointer.slow {
  transition-duration: var(--motion-arrive);
}
.pointer svg {
  display: block;
  overflow: visible;
  transform-origin: 3.1px 1.8px;
  width: 30px;
}
.pointer.tap svg {
  animation: tap var(--motion-quick);
}
.pointer path {
  fill: #000;
  stroke: #fff;
  stroke-linejoin: round;
  stroke-width: 1.4;
}
@keyframes pointer-fade {
  from {
    opacity: 0;
  }
}
@keyframes tap {
  50% {
    transform: scale(0.78);
  }
}
'@

$newBarCss = @'
#bar {
  --command-height: 32px;
  background: #202020;
  border-radius: 8px;
  margin: 0 auto;
  overflow: hidden;
  transition: width var(--motion-move) var(--ease-out);
  width: 180px;
}
#command {
  align-items: center;
  display: flex;
  font-size: 13px;
  gap: 7px;
  height: var(--command-height);
  padding: 0 5px 0 7px;
}
#command img {
  -webkit-app-region: drag;
  border-radius: 4px;
  flex: none;
  height: 18px;
  width: 18px;
}
#prompt {
  background: none;
  border: 0;
  flex: 1;
  min-width: 0;
  outline: 0;
  padding: 0;
  text-overflow: ellipsis;
  user-select: text;
}
#prompt::placeholder {
  color: #a0a0a0;
  opacity: 1;
}
.unseen #prompt {
  opacity: 0;
  position: absolute;
  width: 0;
}
#words {
  flex: 1;
  min-width: 0;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
#wave {
  flex: none;
  height: 20px;
  width: 104px;
}
.listening:not(.heard) #wave {
  flex: 1;
}
.heard #wave {
  width: 48px;
}
#rec {
  background: var(--color-stop);
  border-radius: 50%;
  flex: none;
  height: 8px;
  width: 8px;
}
#command .rnd {
  height: 22px;
  width: 22px;
}
#command .rnd svg {
  width: 13px;
}
#command .mic {
  background: #383838;
}
#command .mic:hover {
  background: #4a4a4a;
}
#command .st {
  height: 16px;
  width: 16px;
}
#command #gear {
  margin-left: -7px;
  opacity: 0;
  overflow: hidden;
  width: 0;
}
.wide #command #gear,
#command #gear:focus-visible {
  margin-left: 0;
  opacity: 1;
  width: 22px;
}
#carry {
  font-size: 12px;
  min-height: 22px;
  padding: 1px 9px;
  white-space: nowrap;
}
'@

function Get-Digest([byte[]]$bytes) {
  $sha = [Security.Cryptography.SHA256]::Create()
  try { return ([BitConverter]::ToString($sha.ComputeHash($bytes)) -replace '-', '').ToLower() }
  finally { $sha.Dispose() }
}

function Find-App {
  if ($Folder) { $places = @($Folder) }
  else {
    $places = @(Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Programs') -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
  }
  $found = @($places | Where-Object {
      (Test-Path (Join-Path $_ 'Opensky.exe')) -and (Test-Path (Join-Path $_ 'resources/app.asar'))
    })
  if ($found.Count -eq 0) { throw 'Opensky was not found. If you use the ZIP version, run this with -Folder "path of the folder with Opensky.exe".' }
  if ($found.Count -gt 1) { throw ('Found more than one Opensky. Run this with -Folder and one of these: ' + ($found -join '; ')) }
  return $found[0]
}

# If a future version turns on the integrity check, a changed app would not open.
function Test-IntegrityCheck([string]$exe) {
  $sentinel = 'dL7pKGdnNz796PbbjQWNKmHXBZaB9tsX'
  $overlap = 64
  $buffer = New-Object byte[] (8MB)
  $file = [IO.File]::Open($exe, 'Open', 'Read', 'ReadWrite')
  try {
    $kept = 0
    while ($true) {
      $read = $file.Read($buffer, $kept, $buffer.Length - $kept)
      if ($read -le 0) { return $true }
      $total = $kept + $read
      $i = $latin.GetString($buffer, 0, $total).IndexOf($sentinel, $ordinal)
      if ($i -ge 0 -and $i + 39 -le $total) { return ($buffer[$i + 38] -eq 0x31) }
      $kept = [Math]::Min($overlap, $total)
      [Array]::Copy($buffer, $total - $kept, $buffer, 0, $kept)
    }
  }
  finally { $file.Dispose() }
}

# Replaces a part with one of the same size, so nothing else in the package moves.
function Set-Part([byte[]]$bytes, [string]$name, [string]$start, [string]$end, [string]$new) {
  $headerSize = [BitConverter]::ToUInt32($bytes, 12)
  $base = 8 + [BitConverter]::ToUInt32($bytes, 4)
  $header = $latin.GetString($bytes, 16, $headerSize)
  $pattern = '"' + [regex]::Escape($name) + '":\{"size":(\d+),"offset":"(\d+)","integrity":\{"algorithm":"SHA256","hash":"([0-9a-f]{64})","blockSize":\d+,"blocks":\["([0-9a-f]{64})"\]\}\}'
  $entries = @([regex]::Matches($header, $pattern))
  $unknown = "This version of Opensky is different from the one this script knows ($name). Nothing was changed."
  $done = $false
  foreach ($entry in $entries) {
    $size = [int]$entry.Groups[1].Value
    $position = [int]($base + [long]$entry.Groups[2].Value)
    $content = $latin.GetString($bytes, $position, $size)
    $from = $content.IndexOf($start, $ordinal)
    if ($from -lt 0) { continue }
    $to = $content.IndexOf($end, $from, $ordinal)
    if ($to -lt 0 -or $done) { throw $unknown }
    $room = $to + $end.Length - $from
    $text = $new -replace "`r", ''
    if ($text.Length -gt $room) { throw $unknown }
    [Array]::Copy($latin.GetBytes($text.PadRight($room)), 0, $bytes, $position + $from, $room)
    $part = New-Object byte[] $size
    [Array]::Copy($bytes, $position, $part, 0, $size)
    $digest = $latin.GetBytes((Get-Digest $part))
    foreach ($g in 3, 4) { [Array]::Copy($digest, 0, $bytes, 16 + $entry.Groups[$g].Index, 64) }
    $done = $true
  }
  if (-not $done) { throw $unknown }
}

try {
  if ($interactive) {
    Write-Host 'Opensky compact look'
    Write-Host '  1 - Apply the black arrow and the compact bar'
    Write-Host '  2 - Go back to the original look'
    $option = Read-Host 'Type 1 or 2'
    if ($option -eq '1') { $Action = 'apply' } elseif ($option -eq '2') { $Action = 'undo' } else { throw 'Invalid option. Nothing was changed.' }
  }
  $app = Find-App
  $exe = Join-Path $app 'Opensky.exe'
  $asar = Join-Path $app 'resources/app.asar'
  $backup = $asar + '.original'
  $temporary = $asar + '.new'
  if (@(Get-Process -Name 'Opensky' -ErrorAction SilentlyContinue).Count -gt 0) {
    throw 'Opensky is open. Quit it (icon near the clock > Quit Opensky), wait a few seconds and run this again.'
  }
  $bytes = [IO.File]::ReadAllBytes($asar)
  $text = $latin.GetString($bytes)
  $changed = $text.IndexOf($mark, $ordinal) -ge 0
  $current = $text.IndexOf($currentMark, $ordinal) -ge 0

  if ($Action -eq 'apply') {
    if ($current) { Write-Host 'The new look is already applied.' }
    else {
      if (Test-IntegrityCheck $exe) { throw 'This version of Opensky does not accept changes. Nothing was changed.' }
      # Over an earlier look, start from the copy of the original.
      if ($changed) {
        if (-not (Test-Path -LiteralPath $backup)) { throw 'The copy of the original is missing. Reinstall Opensky and run this again.' }
        $bytes = [IO.File]::ReadAllBytes($backup)
      }
      Set-Part $bytes 'overlay.js' "'<svg viewBox=" '// The first time, it comes up from a little below.' $newPointerJs
      Set-Part $bytes 'label.css' '.pointer {' "transform: rotate(-38deg) scale(0.78);`n  }`n}" $newPointerCss
      Set-Part $bytes 'bar.css' '#bar {' "#carry {`n  white-space: nowrap;`n}" ($newBarCss -replace '\s+', ' ')
      # The size at rest is in three places and has to match.
      Set-Part $bytes 'bar.js' 'let size = {' '}' 'let size = { width: 180, height: 32 }'
      Set-Part $bytes 'bar.js' 'return input.value ?' ';' 'return input.value ? 280 : 180;'
      Set-Part $bytes 'bar-bounds.js' 'const compact = {' '}' 'const compact = { width: 180, height: 32 }'
      [IO.File]::WriteAllBytes($temporary, $bytes)
      if (-not $changed) { Copy-Item -LiteralPath $asar -Destination $backup -Force }
      Move-Item -LiteralPath $temporary -Destination $asar -Force
      Write-Host 'Done! Open Opensky to see the new look.'
      Write-Host 'An Opensky update brings the old look back. Just run this again.'
    }
  }
  else {
    # After an update, the copy is from an older version and must not come back.
    if (-not $changed) { Write-Host 'Opensky already has the original look. Nothing to undo.' }
    elseif (-not (Test-Path -LiteralPath $backup)) { throw 'The copy of the original is missing. Reinstall Opensky to get the old look back.' }
    else {
      Move-Item -LiteralPath $backup -Destination $asar -Force
      Write-Host 'Done! The original look is back.'
    }
  }
  $code = 0
}
catch {
  Write-Host ('It did not work: ' + $_.Exception.Message) -ForegroundColor Red
  $code = 1
}
if ($interactive) { [void](Read-Host 'Press Enter to close') }
exit $code
