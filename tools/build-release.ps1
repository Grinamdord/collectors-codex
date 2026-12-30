<#
  WHAT: Builds dist/CollectorsCodex-<version>.zip, the addon folder as it goes into Interface\AddOns (upload this to
        CurseForge and attach it to the GitHub release).
  WHY:  The zip is built from an explicit list (the .toc, every file the .toc loads, the icon, the card pictures and the LICENSE), never
        "everything in the folder", so nothing private or half-finished can slip into a release. A final check opens
        the zip and fails the build if anything outside that list got in.
  Usage: powershell -ExecutionPolicy Bypass -File tools\build-release.ps1
#>
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

# WHAT: Paths to the repository, the addon folder and the output folder.
# WHY:  Relative to this script, so it works from any current directory.
$root = Split-Path -Parent $PSScriptRoot
$addonDir = Join-Path $root 'addon\CollectorsCodex'
$tocPath = Join-Path $addonDir 'CollectorsCodex.toc'
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Force $dist | Out-Null

# WHAT: The version comes from the .toc's "## Version:" line.
# WHY:  The zip is named after the version the game reads. Core.lua's ns.VERSION is a second copy to raise with it;
#       tests/run-all.js fails when the two differ (incident-007).
$verLine = Select-String -Path $tocPath -Pattern '^## Version:\s*(\S+)' | Select-Object -First 1
if (-not $verLine) { throw 'No "## Version:" line in the .toc.' }
$version = $verLine.Matches[0].Groups[1].Value

# WHAT: Every code file the .toc loads (lines that aren't comments or "##" tags and end in .lua).
# WHY:  The packed list comes from the .toc itself, so a new addon file can't be left out of a release.
$tocFiles = @(Get-Content $tocPath | Where-Object { $_ -match '^\s*[^#\s].*\.lua\s*$' } | ForEach-Object { $_.Trim() })
if ($tocFiles.Count -eq 0) { throw 'The .toc lists no .lua files.' }

# WHAT: The full list of files in the addon folder that ship: the .toc, its code files and the icon.
# WHY:  The .toc's IconTexture points at media/icon; without it the AddOns list shows a blank icon.
$addonFiles = @('CollectorsCodex.toc') + $tocFiles + @('media\icon.tga')

# WHAT: The Cards tab's pictures: every tracked file in media/cards.
# WHY:  Only files known to git, so a half-finished painting lying in the folder can't ship. The tests check that each
#       picture the code asks for is there and none is spare; here an empty list stops the build.
$cardArt = @(git -C $root ls-files 'addon/CollectorsCodex/media/cards' | ForEach-Object { ($_ -replace '^addon/CollectorsCodex/', '') -replace '/', '\' })
if ($cardArt.Count -eq 0) { throw 'No card pictures in git (media/cards).' }
$addonFiles += $cardArt

# WHAT: Warns about tracked addon files that won't ship.
# WHY:  A file in the addon folder that the .toc doesn't load is probably a mistake (forgotten in the .toc).
$tracked = @(git -C $root ls-files 'addon/CollectorsCodex' | ForEach-Object { ($_ -replace '^addon/CollectorsCodex/', '') -replace '/', '\' })
foreach ($t in $tracked) { if ($addonFiles -notcontains $t) { Write-Warning "Not packed (the .toc doesn't load it): $t" } }

# WHAT: Writes a zip from a list of @{ Src = <disk path>; Dst = <path inside the zip> }.
# WHY:  Entry names use forward slashes; PowerShell 5.1's Compress-Archive writes backslashes, which some unzip tools
#       and the CurseForge app mishandle. A missing file stops the build instead of shipping a broken addon.
function New-Zip([string]$zipPath, $entries) {
	if (Test-Path $zipPath) { Remove-Item -Force $zipPath }
	$zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
	try {
		foreach ($e in $entries) {
			if (-not (Test-Path $e.Src -PathType Leaf)) { throw "Missing file for release: $($e.Src)" }
			[System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $e.Src, ($e.Dst -replace '\\', '/'), 'Optimal') | Out-Null
		}
	} finally { $zip.Dispose() }
}

# WHAT: Fails if the zip holds any entry not in the allowed list, or the wrong number of entries.
# WHY:  Last line of defence against shipping anything that isn't the addon itself.
function Assert-ZipClean([string]$zipPath, [string[]]$allowed) {
	$zip = [System.IO.Compression.ZipFile]::OpenRead($zipPath)
	try {
		foreach ($entry in $zip.Entries) {
			if ($allowed -notcontains $entry.FullName) { throw "Unexpected file in $zipPath : $($entry.FullName)" }
		}
		if ($zip.Entries.Count -ne $allowed.Count) { throw "Expected $($allowed.Count) files in $zipPath, found $($zip.Entries.Count)" }
	} finally { $zip.Dispose() }
}

# WHAT: The zip holds one CollectorsCodex folder: the addon files plus the project LICENSE.
# WHY:  Unzipped into Interface\AddOns it is ready to load; MIT asks for the notice to travel with every copy.
$zipPath = Join-Path $dist "CollectorsCodex-$version.zip"
$entries = @($addonFiles | ForEach-Object { @{ Src = (Join-Path $addonDir $_); Dst = "CollectorsCodex/$_" } }) +
	@(@{ Src = (Join-Path $root 'LICENSE'); Dst = 'CollectorsCodex/LICENSE' })
New-Zip $zipPath $entries
Assert-ZipClean $zipPath @($entries | ForEach-Object { $_.Dst -replace '\\', '/' })

Write-Host "Version $version"
Write-Host "Addon zip: $zipPath ($($entries.Count) files)"
