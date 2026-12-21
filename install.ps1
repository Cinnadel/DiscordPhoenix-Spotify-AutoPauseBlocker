# Installs for the current Windows user only. No admin needed. Undo with Uninstall.bat.
# (The parameters exist for testing; the defaults are what you want.)
param(
    [string]$Dir     = "$env:USERPROFILE\.discord-spotify-nopause",
    [int]   $Port    = 47653,
    [string]$EnvName = 'LIBDISCORD_SPOTIFY_API_BASE',
    [string]$LnkName = 'DiscordSpotifyNoPause'
)
$ErrorActionPreference = 'Stop'
$exe = "$Dir\DiscordSpotifyNoPause.exe"
$lnk = "$([Environment]::GetFolderPath('Startup'))\$LnkName.lnk"

try {
    if (-not (Get-ChildItem "$env:LOCALAPPDATA\Discord*\phoenix-*\Discord.exe" -ErrorAction SilentlyContinue)) {
        throw "This only works with Discord's new desktop client, which isn't on this PC. Nothing was changed."
    }
    $csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
    if (-not (Test-Path $csc)) { $csc = "$env:WINDIR\Microsoft.NET\Framework\v4.0.30319\csc.exe" }
    if (-not (Test-Path $csc)) { throw 'The .NET Framework 4 compiler was not found. Nothing was changed.' }

    # Stop an earlier copy of this version, if there is one
    Get-Process DiscordSpotifyNoPause -ErrorAction SilentlyContinue |
        Where-Object { $_.Path -eq $exe } | ForEach-Object { $_ | Stop-Process -Force; $_.WaitForExit(5000) | Out-Null }
    if (Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue) {
        throw "Port $Port is already in use (maybe by an older version of this tool). Nothing was changed."
    }

    New-Item -ItemType Directory -Force $Dir | Out-Null
    Copy-Item "$PSScriptRoot\relay.cs", "$PSScriptRoot\uninstall.ps1" $Dir -Force
    & $csc /nologo /target:winexe /optimize /r:System.Net.Http.dll "/out:$exe" "$Dir\relay.cs"
    if ($LASTEXITCODE -ne 0) { throw 'Building the relay failed.' }

    Start-Process $exe -ArgumentList $Port
    $up = $false
    foreach ($i in 1..20) {
        try { $r = Invoke-WebRequest "http://127.0.0.1:$Port/nopause-check" -UseBasicParsing -TimeoutSec 2; if ($r.StatusCode -eq 204) { $up = $true; break } }
        catch { Start-Sleep -Milliseconds 250 }
    }
    if (-not $up) { throw 'The relay did not start, so Discord was left alone. Your antivirus may have blocked it.' }

    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
    $s.TargetPath = $exe; $s.Arguments = "$Port"; $s.WorkingDirectory = $Dir; $s.Save()
    [Environment]::SetEnvironmentVariable($EnvName, "http://127.0.0.1:$Port/v1", 'User')

    Write-Host "`nInstalled. Now fully quit Discord (tray icon > Quit Discord) and open it again." -ForegroundColor Green
}
catch { Write-Host "`nNot installed: $($_.Exception.Message)" -ForegroundColor Red; exit 1 }
