# Opensky compact look (Windows)

A small, unofficial PowerShell script that gives [Opensky](https://github.com/saadkamal/opensky) a smaller, neutral bar and a plain black arrow pointer. Not made or supported by the Opensky project.

![The bar before and after, in seven states](images/bar.png)

![The pointer before and after](images/pointer.png)

*Rendered from Opensky's own 0.9.18 bar and overlay code. Bar at 2x, pointer at 3x.*

## What changes

| | Original | Compact |
| --- | --- | --- |
| Bar at rest | 240 × 42 | 180 × 32 |
| Bar while typing | 320 wide | 280 wide |
| Background | Blue gradient | Flat `#202020` |
| Pointer | Blue peak with a glow | Black arrow, white outline |

The tip of the arrow is still the exact click point. Nothing else changes.

## Before you run it

- **It changes a file of an installed app**, `resources\app.asar`. Read the script first. It downloads nothing, sends nothing and doesn't need administrator rights.
- **If your antivirus complains, don't turn it off.** Undo the change instead.
- **Opensky updates bring the original look back.** Run the script again if you want.
- **Undo it before reporting a bug to Opensky**, and check that the bug is still there.

## Use

1. Download `opensky-compact-look.ps1`.
2. Quit Opensky from the icon near the clock.
3. Right-click the file, choose **Run with PowerShell** and type `1`. Type `2` to undo.

Or, from a terminal in the download folder:

```powershell
powershell -ExecutionPolicy Bypass -File .\opensky-compact-look.ps1 -Action apply
powershell -ExecutionPolicy Bypass -File .\opensky-compact-look.ps1 -Action undo
```

For the ZIP version of Opensky, add `-Folder "C:\path\to\Opensky"`.

## How it works

It replaces a few styles, one drawing and the bar's size with parts of the same length, updates the checksums inside the package and keeps the original as `app.asar.original`. If Opensky's code is different from what it expects, or the app has its integrity check on, it stops and changes nothing.

## Tested

- Applied on one Windows 11 PC. Different display scales and several monitors are not tested.
- Apply and undo checked against the official 0.9.18 package. Undo gives back an identical file.

Made with help from an AI assistant. MIT licensed. Parts of the styles come from Opensky, also MIT.
