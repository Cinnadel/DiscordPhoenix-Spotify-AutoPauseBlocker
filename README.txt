Stops Discord from pausing Spotify when you talk in voice chat.

NEEDS
  Windows 10 or 11 and Discord Phoenix. The installer checks
  and changes nothing if you don't have it.

INSTALL
  1. Extract the whole zip.
  2. Double-click Install.bat. Windows may warn you because it came from the
     internet. The code is all plain text, so you can read it first.
  3. Quit Discord from the tray icon, then open it again.

UNINSTALL
  Double-click Uninstall.bat, then restart Discord.

WHAT IT DOES
  Runs a small relay on your own PC between Discord and Spotify. It drops the
  "pause" command and sends everything else on to Spotify.
  - Your Discord Spotify login token passes through it, but is only sent to
    Spotify and is never saved or logged.
  - It adds a startup shortcut, one user environment variable
    (LIBDISCORD_SPOTIFY_API_BASE) and the folder .discord-spotify-nopause in
    your user profile. No Discord files are changed.
  - Blocked pauses are listed in blocked.log in that folder.

GOOD TO KNOW
  Unofficial, and not made by Discord or Spotify. A Discord update could stop
  it working. Discord may still say Spotify was paused when it wasn't.
