# Puts everything back the way it was.
param(
    [string]$Dir     = "$env:USERPROFILE\.discord-spotify-nopause",
    [string]$EnvName = 'LIBDISCORD_SPOTIFY_API_BASE',
    [string]$LnkName = 'DiscordSpotifyNoPause'
)
[Environment]::SetEnvironmentVariable($EnvName, $null, 'User')
Remove-Item "$([Environment]::GetFolderPath('Startup'))\$LnkName.lnk" -ErrorAction SilentlyContinue
Get-Process DiscordSpotifyNoPause -ErrorAction SilentlyContinue |
    Where-Object { $_.Path -eq "$Dir\DiscordSpotifyNoPause.exe" } |
    ForEach-Object { $_ | Stop-Process -Force; $_.WaitForExit(5000) | Out-Null }
foreach ($f in 'DiscordSpotifyNoPause.exe', 'relay.cs', 'uninstall.ps1', 'blocked.log') {
    Remove-Item "$Dir\$f" -Force -ErrorAction SilentlyContinue
}
if ((Test-Path $Dir) -and -not (Get-ChildItem $Dir -Force)) { Remove-Item $Dir }
Write-Host "`nRemoved. Quit and reopen Discord to finish." -ForegroundColor Green
