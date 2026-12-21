# How SpicyEasy is put together

`installer/Spicetify_Installer.bat` is built from the files in this repository. Change the sources, not the built file.

## What is here

| Path | What it is |
| --- | --- |
| `installer/Spicetify_Installer.bat` | The finished installer. One file, double-click it. Built from the sources below. |
| `installer/src/Spicetify_Installer.src.bat` | Menu and helper PowerShell sections. |
| `installer/src/credits.txt` | Credits and licence text, shown by the About page. |
| `installer/src/engine.ps1` | Engine and Spotify launcher: modes standard, max, off, plus launch, check, update, background, prepare, autoupdate, status. |
| `installer/tools/build-installer.mjs` | Embeds engine.ps1, adfree.js, adfree-patch.ini, credits.txt (and the update key when signing) into the .bat and checks it. |
| `extension/src/adfree.src.js` | Adfree Spicetify extension source. |
| `extension/tools/build.mjs` | Bakes SpotX's current experiment list into adfree.js as the offline fallback. |
| `extension/adfree.js` | Built extension. |
| `extension/patches/adfree-patch.ini` | SpotX's ad text patches ported to Spicetify `[Patch]` format (RE2). |
| `tests/` | Extension tests, patch equivalence test, engine and update tests with fake Spicetify, SpotX and GitHub, installer unpack and status tests. |

## Where things live on the PC

| Path | What it is |
| --- | --- |
| `%LOCALAPPDATA%\SpicetifyInstaller\app\` | Helper scripts, unpacked once per installer build (stamp.txt holds build, size and time). |
| `%LOCALAPPDATA%\SpicetifyInstaller\cache\status.cmd` | Menu status cache, rebuilt only when a watched file changes or after an action. |
| `%LOCALAPPDATA%\SpicetifyInstaller\cache\latest.cmd` | Newest versions, what is staged, auto update on or off, last check. Written by the engine. |
| `%LOCALAPPDATA%\SpicetifyInstaller\staged\` | Verified downloads waiting to be installed the next time Spotify opens (cli, marketplace, installer). |
| `%LOCALAPPDATA%\SpicetifyInstaller\previous\` | The last working Spicetify and Marketplace, used to roll back. |
| `%LOCALAPPDATA%\SpicetifyInstaller\installer\` | Newer installer builds from a signed update; any older copy of the .bat forwards to the newest one. |
| `%LOCALAPPDATA%\SpicetifyInstaller\state.json`, `engine.log` | Engine state and log. |

## Why it is fast

- The helper scripts are unpacked only when the installer file changes, not on every start.
- The menu reads a cached status. The status script no longer scans every shortcut or asks GitHub.
- The update check at opening sends all its requests at once and gives up after 6 seconds, so it usually takes under a second. If an answer is missing, Spotify opens anyway and a background PowerShell checks once more.
- Spicetify's own GitHub check, which runs on every Spicetify command, is turned off (`check_spicetify_update = 0`); the engine handles updates instead.
- Spotify's own shortcuts and autostart are left alone (antivirus such as Bitdefender treats rewriting them to run PowerShell as malware persistence). The installer adds a separate "Spotify (Ad-free)" shortcut to the Start menu and desktop instead. It runs the engine, which only does work when something changed; when nothing changed it adds about 0.4 s plus the update check on top of PowerShell's own start.
- The Ad-free shortcut starts PowerShell, so on its own Windows would show Spotify's window as a second taskbar icon. The shortcuts carry the app ID `SpicyEasy.Spotify`, and at opening the engine gives Spotify's window the same one (`Join-TaskbarIcon`). Spotify's own ID can't be used: the Start menu then hides one of the two entries. Pins aren't changed, because the taskbar only reads them when they are made.

## Automatic updates

- Every opening through the Ad-free shortcut asks for the newest versions (`Get-OnlineVersions`). Anything new is downloaded and installed before Spotify opens. There is no scheduled task.
- If Spotify is already running, nothing is checked or installed at that moment, unless it only sits in the tray and plays nothing (`Test-SpotifyIdle`). Then it is closed, updated and opened again. This is the usual case when Spotify starts with Windows.
- An update that fails to go in is set aside for 6 hours (`heldUpdates`), so a broken one doesn't slow down every opening. Anything newer still goes in at once.
- Spicetify and Marketplace: the engine downloads the release from GitHub and checks its size and SHA-256. If the new Spicetify does not start or apply fails, the previous version is put back and that version is skipped.
- Spotify's own updates: when Spotify has an update waiting, the launcher starts a hidden watcher that re-applies Spicetify and ad blocking as soon as the new Spotify is in place.
- Opening at login: Fix menu [8] turns Spotify's own "open when my PC starts" setting on or off. Nothing else is added to startup. If Spotify updated itself before you signed in, open Spotify (Ad-free) once and it re-applies ad blocking (or block Spotify updates with Fix [6]).
- Adfree's experiment list: refreshed inside Spotify every 12 hours from SpotX.
- SpotX (Max): the check fingerprints SpotX's `run.ps1` and `patches.json`. When they differ from the ones that patched Spotify, SpotX runs again before Spotify opens. If the download fails, nothing is touched. If patching fails, Spotify gets Adfree with Standard's patches until a later opening tries again. If an antivirus blocks SpotX (the finished download can't be read or is gone), the mirror isn't tried and `spotxBlocked` is saved. From then on only picking Max or "Check and update now" downloads SpotX again. The SpotX already in Spotify stays, and after a Spotify update Standard's patches take over.
- The installer and Adfree itself: only when the installer is built with an update link (below). Updates must be signed with the key of whoever built it.
- The `[U]` menu shows all of this, checks now, and turns automatic updates on or off.

## Build

```
node extension/tools/build.mjs <SpotX patches/patches.json>
node installer/tools/build-installer.mjs
```

Releases here are built with an update link, so installed copies can update themselves. To do the same for your own copy, host two files somewhere you control and build with:

```
node installer/tools/build-installer.mjs --update-url https://<host>/update.json --download-url https://<host>/Spicetify_Installer.bat
```

The first run makes `installer/keys/private.pem`. Keep it private and never publish it. Upload `installer/dist/Spicetify_Installer.bat` and `installer/dist/update.json`. Raise `SPX_BUILD` (and `SPX_VERSION`) in the source for every release; PCs only take a higher build whose signature and SHA-256 match.

## Test

```
SPOTX_PATCHES=<SpotX patches.json> node --test tests/extension.test.mjs
bash tests/patches/run.sh <SpotX patches.json> <an xpui.js>
PWSH=<pwsh> python3 -I tests/engine/run_engine_test.py <an xpui.js>
PWSH=<pwsh> python3 -I tests/installer/run_installer_test.py
```

The engine tests need Go on Windows, for the small stand-in programs in `tests/engine/shim`. From Git Bash, run them with Windows PowerShell 5.1 like this:

```
env -u PSModulePath PWSH="$(cygpath -w "$(which powershell.exe)")" PYTHONUTF8=1 python -I tests/engine/run_engine_test.py
```

They work in a temporary folder with a changed copy of the engine that can't close or start the real Spotify and never downloads SpotX. The SpotX download and SpotX itself need a live run, best in Windows Sandbox. Leave out the xpui.js to use a small made-up one.

## Credits and licences

- SpotX by amd64fox and contributors, MIT. Max mode downloads and runs it; nothing of it is copied in except the experiment list baked into adfree.js and the six ad patterns ported in adfree-patch.ini.
- Spicetify CLI, LGPL-2.1. Installed from its official install script and updated from its official release files, not redistributed.
- Spicetify Marketplace, MIT. Installed from its official install script and updated from its official release file.
- adblockify by rxri, MIT. Adfree's runtime approach (ad managers, slot clearing, product state overrides) is ported from it. Keep its copyright notice if Adfree is shared.

## Smart App Control

Windows Smart App Control only opens signed programs, and SpotX leaves Spotify's files unsigned. The Max screen checks for it first and offers Standard. A PC that already uses Max is moved to Standard the next time the Ad-free shortcut or an update runs.

## Making a release

- Raise `SPX_VERSION` and `SPX_BUILD` together.
- Build with the update link and upload both files from `installer/dist/`.
- Put the SHA-256 that the build prints in the release notes, so people can check their copy with `Get-FileHash .\Spicetify_Installer.bat`.
- The credits and the MIT text for adblockify and SpotX sit at the top of the .bat, in `credits.txt` and at the top of `adfree.js`. The build stops if a copyright line goes missing. Keep them in every copy.
