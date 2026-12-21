<div align="center">

<img src="assets/banner.png" alt="SpicyEasy: Spicetify with one double-click" width="820">

**One file that puts [Spicetify](https://spicetify.app) on your Spotify, turns off the ads and keeps it all working.**

[**Download**](https://github.com/LostMorality/SpicyEasy/releases/latest/download/Spicetify_Installer.bat) · [How to use it](#how-to-use-it) · [What it can do](#what-it-can-do) · [Problems](#something-wrong) · [Credits](#credits)

</div>

---

## What is this?

Spicetify lets you change how the Spotify app on your PC looks and works, with themes and extensions. Setting it up normally means typing commands, and Spotify updates tend to undo it.

SpicyEasy does it from a small menu. You press a number, it does the rest.

## How to use it

You need Windows 10 or 11 (tested on 11). You don't need admin rights.

1. **[Download Spicetify_Installer.bat](https://github.com/LostMorality/SpicyEasy/releases/latest/download/Spicetify_Installer.bat)** and double-click it.
2. No Spotify yet? Press <kbd>S</kbd>, then log in when it opens.
3. Press <kbd>1</kbd> to install Spicetify. It takes about a minute, and Spotify closes and opens again.
4. Open Spotify and click **Marketplace** on the left to pick a theme.
5. Want the ads gone? Press <kbd>2</kbd>, then <kbd>1</kbd>.

<img src="assets/menu.png" alt="The main menu" width="640">

Windows may say it protected your PC, because the file isn't code-signed and few people have downloaded it. Press **More info**, then **Run anyway**, if you're happy with where you got it. You can [check that your copy is the real one](#is-my-copy-the-real-one) first.

## What it can do

| Press | What happens |
|---|---|
| <kbd>1</kbd> **Install Spicetify** | Installs Spicetify and its Marketplace, or repairs them. |
| <kbd>2</kbd> **Block ads** | Turns ad blocking on, off or up to Max. |
| <kbd>3</kbd> **Fix a problem** | One press each for the usual Spicetify problems. |
| <kbd>4</kbd> **Remove Spicetify** | Puts Spotify back to normal and deletes everything it added. |
| <kbd>U</kbd> **Updates** | Shows what is up to date, checks now, or turns automatic updates off. |
| <kbd>S</kbd> **Install Spotify** | Gets the normal Spotify from Spotify. Swaps out the Microsoft Store one, which Spicetify doesn't like. |
| <kbd>D</kbd> **Downgrade Spotify** | Goes back to an older Spotify when a new one breaks things. |
| <kbd>A</kbd> **About and credits** | Shows your copy's fingerprint, where files go, and who made what. |

### Blocking ads

<img src="assets/ads.png" alt="The Block ads menu" width="640">

| | Standard | Max |
|---|---|---|
| How it works | An extension called Adfree switches off Spotify's ad system while Spotify runs. | Adfree, plus [SpotX](https://github.com/SpotX-Official/SpotX), which changes Spotify's own files. |
| Pick it when | You want the simplest setup, or Max can't run on your PC. | You want the strongest ad blocking. |
| Good to know | Spotify's program files stay as they are. | The Spicetify and SpotX teams don't support using both, and an antivirus is more likely to complain. |

Both are fine to use, and you can switch between them at any time.

It only stops ads. You don't get Premium: downloads and very high audio quality still need a paid plan. Blocking ads is against Spotify's terms, so use it at your own risk.

### Staying up to date

You only need the installer once. After you turn on ad blocking, open Spotify with the new **Spotify (Ad-free)** shortcut and the rest updates itself: the ad blocking, SpotX if you use Max, Spicetify, the Marketplace and the installer.

Each time you open Spotify with it, the shortcut looks for updates. That usually takes about a second. If it finds one, it puts it in first, then Spotify opens. If Spotify itself has updated, it sets everything up again too. If Spotify is already open, updates wait for the next time, so your music isn't interrupted. If a new Spicetify doesn't work on your PC, the old one comes back by itself. The normal Spotify shortcut doesn't check for updates, so if Spotify is pinned to your taskbar, unpin it and pin **Spotify (Ad-free)** instead. If you pinned the shortcut to your taskbar with version 2.1.2 or older, unpin it and pin it again once, so it shares one icon with Spotify.

Open the installer again when you want to change something or fix a problem.

The installer looks for new versions of itself here on GitHub, and only takes one that is signed with its own key.

### Fixing problems

<img src="assets/fix.png" alt="The Fix a problem menu" width="640">

## Is my copy the real one?

Every [release](https://github.com/LostMorality/SpicyEasy/releases) lists a SHA-256 code for the file. To see yours, open PowerShell in the folder with the file and run:

```powershell
Get-FileHash .\Spicetify_Installer.bat
```

The two codes should match. The installer is plain text, so you can also open it in Notepad and read it.

## Something wrong?

- **Press <kbd>3</kbd> first.** It covers a missing theme, "spicetify is not recognized", a broken extension and more.
- **Spotify says "Something went wrong"?** Press **Reload page** in Spotify.
- **"Smart App Control blocked an app"?** Windows 11 turns this on for some new PCs, and it blocks every .bat file that comes from the internet. There is no way around that in SpicyEasy, and it isn't worth switching off a protection for.
- **Max says it can't work on this PC?** That is Smart App Control again: it won't open a Spotify that SpotX has changed. Standard works with it on.
- **Max says your antivirus blocked SpotX?** Some antivirus programs flag SpotX because it changes Spotify's files. Use Standard instead, which doesn't need it. Please don't turn your antivirus off for this. If you already use Max, it keeps working and everything else still updates. SpotX is left alone until you pick Max or **Check and update now** again.
- **It says "This window is running as ADMIN"?** Close it and double-click the file the normal way. Spicetify doesn't work well as admin.

Still stuck? [Open an issue](https://github.com/LostMorality/SpicyEasy/issues) with a screenshot of the window.

## Building it yourself

Everything the .bat contains is in this repository. [docs/DEVELOPING.md](docs/DEVELOPING.md) explains the parts, the build and the tests.

## Credits

Made by **Pops** · [GitHub](https://github.com/LostMorality) · Discord: **nolifepops**

Built on other people's work:

- [Spicetify](https://github.com/spicetify/cli) and the [Spicetify Marketplace](https://github.com/spicetify/marketplace), by the Spicetify team
- [adblockify](https://github.com/rxri/spicetify-extensions), by rxri. Adfree's way of blocking ads is based on it.
- [SpotX](https://github.com/SpotX-Official/SpotX), by amd64fox and contributors. Max runs it, and Adfree's list of ad switches comes from it.

The full notices are in [credits.txt](installer/src/credits.txt).

## License

Copyright (c) 2026 Pops. Free to use, change and share under the [MIT License](LICENSE), as long as the copyright notices stay in.

Not made by, connected to or approved by Spotify, Spicetify or SpotX.
