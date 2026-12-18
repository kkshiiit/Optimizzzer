<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/media/banner-oscuro.png">
  <img src="docs/media/banner.png" alt="Optimizzzer, an app by Shitakoi 下恋: a lighter, faster Windows where every change undoes in one click" width="100%">
</picture>

<br>

[![Latest release](https://img.shields.io/github/v/release/kkshiiit/Optimizzzer?style=flat-square&color=d7263d)](https://github.com/kkshiiit/Optimizzzer/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/kkshiiit/Optimizzzer/total?style=flat-square&color=1b1b1b)](https://github.com/kkshiiit/Optimizzzer/releases)
[![Tests](https://img.shields.io/github/actions/workflow/status/kkshiiit/Optimizzzer/build.yml?branch=main&label=tests&style=flat-square)](https://github.com/kkshiiit/Optimizzzer/actions/workflows/build.yml)
[![Windows 10 and 11](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4?style=flat-square&logo=windows&logoColor=white)](#get-started)
[![MIT license](https://img.shields.io/github/license/kkshiiit/Optimizzzer?style=flat-square&color=5c564d)](LICENSE)

<a href="README.md">Español</a> · <b>English</b>

**A lighter, faster Windows 10 and 11: less telemetry, fewer ads and fewer background processes.**<br>
Before it changes anything it tells you what changes and what you lose, and every change undoes in one click. A single `.exe` of about 500 KB that installs nothing.

<a href="https://github.com/kkshiiit/Optimizzzer/releases/latest/download/Optimizzzer.exe"><img src="https://img.shields.io/badge/Download-Optimizzzer.exe-d7263d?style=for-the-badge&logo=windows&logoColor=white" alt="Download Optimizzzer.exe" height="44"></a>
&nbsp;
<a href="https://cafecito.app/kkshiiit"><img src="https://img.shields.io/badge/Buy_me_a_cafecito-%E2%98%95-ffc93c?style=for-the-badge" alt="Buy me a cafecito" height="44"></a>

</div>

---

The app and the console follow your Windows language (Spanish or English). The screenshots below are in Spanish.

<p align="center">
  <img src="docs/media/app.gif" alt="App tour: Home, Levels, level preview, result and History" width="88%">
</p>

## Get started

| With a window | Without downloading anything |
|---|---|
| 1. Download [`Optimizzzer.exe`](https://github.com/kkshiiit/Optimizzzer/releases/latest/download/Optimizzzer.exe).<br>2. Open it. **Windows SmartScreen will warn you** because the exe is not signed: click "More info", then "Run anyway".<br>3. Pick a level on Home or go to Customize. | 1. Right-click Start and choose **Terminal (Admin)**.<br>2. Paste this line and press Enter:<br>`irm https://kkshiiit.github.io/Optimizzzer/run \| iex`<br>3. Choose with numbers; `0` goes back. |

It needs Windows 10 (1903 or later) or 11. The exe uses .NET Framework 4.8, which ships with Windows. Each release's notes list the SHA-256 of both files.

## What it does

- **One-click levels:** Quick, Balanced, Gaming and Maximum. Each includes the previous one, and before applying you see every change, what you gain, what you lose and whether a restart is needed. No FPS numbers are promised: the gain depends on the game and the PC, so it is measured.
- **Customize:** 131 tweaks in 12 categories, with search and the exact registry key, service or task behind each one.
- **Tools:** cleanup, programs and games with batch uninstall and leftover removal, 17 repair tools, network and DNS, startup apps, services, tasks and a temporary game mode.
- **Tracking:** history with undo per change or per session, detection of tweaks reverted by Windows Update, and measurements with charts and CSV export.

| | |
|---|---|
| ![Levels](docs/media/niveles.png) | ![Maximum level preview](docs/media/nivel-maximo.png) |
| ![Customize](docs/media/personalizar.png) | ![Measurements](docs/media/mediciones.png) |

## PowerShell edition

It is for PCs so slow that even opening a browser hurts. It has the same sections as the exe.

<p align="center">
  <img src="docs/media/consola.gif" alt="The PowerShell edition: main menu, Levels, applying the Gaming level and History" width="88%">
</p>

```powershell
irm https://kkshiiit.github.io/Optimizzzer/run | iex
```

How the line works:

1. `irm` downloads a short script from GitHub Pages ([`site/run`](site/run/index.html)), and `iex` runs it.
2. That script fetches `optimizzzer.ps1` from the latest release and checks its SHA-256. If the hash does not match, nothing runs.
3. If PowerShell is not elevated, it opens an elevated window.
4. It runs in memory and only keeps its undo history and measurements in `C:\ProgramData\Optimizzzer\ps-*.json`.

The script is generated from the same catalog as the exe. To read it first, download `optimizzzer.ps1` from the release and run `powershell -ExecutionPolicy Bypass -File optimizzzer.ps1`.

## Safety and undo

- A Windows restore point is created before each level.
- Every change saves its previous value. A tweak that fails halfway is reverted automatically.
- Web pages and folders open without admin rights. DLLs load only from System32, and the data folder is admin-only.
- Everything lives in `C:\ProgramData\Optimizzzer`. You can review and delete it in Settings > Data and traces.
- **What it does not do:** no placebo or dangerous tweaks. The list of excluded tweaks, with the reason for each, is in [docs/EXCLUDED.md](docs/EXCLUDED.md).
- **Kept apart:** removing Copilot, Xbox, Edge or the Store is only on a separate page that asks you to accept a notice first. The same goes for turning off Defender. See [docs/RESPONSABILIDAD.md](docs/RESPONSABILIDAD.md).

## Privacy

- No account, no ads and no analytics. It sends nothing to any server.
- It only goes online when you ask it to, for example to measure DNS speed or, in the PowerShell edition, to download the script from the release.
- Everything it keeps stays on your PC in `C:\ProgramData\Optimizzzer`, and you can delete it from Settings > Data and traces.

## Testing

Every code change runs on two real Windows machines in GitHub Actions: Windows 11 Enterprise and Windows Server 2025.

- 77 core tests.
- Every screen in both themes and languages.
- Each tool.
- A command-line round trip that applies 18 tweaks, undoes them and compares the final state with the starting one.
- The PowerShell edition on Windows PowerShell 5.1 and PowerShell 7.

Windows 10 is not tested automatically, because GitHub no longer offers it.

## Build

- Core and tests on any OS: `dotnet test tests/Optimizzzer.Tests`
- Executable: `dotnet build src/Optimizzzer.App -c Release`

Release notes are in [docs/RELEASE_NOTES.md](docs/RELEASE_NOTES.md) (Spanish).

## Credits and license

The tweaks were reimplemented from Microsoft documentation and from the work of [hellzerg/optimizer](https://github.com/hellzerg/optimizer), [ChrisTitusTech/winutil](https://github.com/ChrisTitusTech/winutil), [itsfatduck/optimizerDuck](https://github.com/itsfatduck/optimizerDuck), [churupitaromario-ops/system-tweaks-wintoys](https://github.com/churupitaromario-ops/system-tweaks-wintoys) and [nokaraempire/nokara-system-manager](https://github.com/nokaraempire/nokara-system-manager), without copying their code.

MIT license, see [LICENSE](LICENSE). Use at your own risk.

## Support

Optimizzzer is **free, ad-free and fully open source**. If it helps you, you can buy me a cafecito:

<a href="https://cafecito.app/kkshiiit"><img src="https://img.shields.io/badge/Buy_me_a_cafecito-%E2%98%95-ffc93c?style=for-the-badge" alt="Buy me a cafecito" height="40"></a>

A ⭐ on the repo helps too. Found a bug or have an idea? Open an [issue](https://github.com/kkshiiit/Optimizzzer/issues).

## Author

Made by **[kkshiiit](https://github.com/kkshiiit)**.

[![TikTok](https://img.shields.io/badge/TikTok-@kkshiiitt-000000?style=for-the-badge&logo=tiktok&logoColor=white)](https://www.tiktok.com/@kkshiiitt)
[![Instagram](https://img.shields.io/badge/Instagram-@kkshiii.t-E4405F?style=for-the-badge&logo=instagram&logoColor=white)](https://www.instagram.com/kkshiii.t)
[![YouTube](https://img.shields.io/badge/YouTube-@kkshiii.t-FF0000?style=for-the-badge&logo=youtube&logoColor=white)](https://www.youtube.com/@kkshiii.t)

Optimizzzer is an app by **Shitakoi 下恋**, small apps made with care.

[![Shitakoi on TikTok](https://img.shields.io/badge/TikTok-@shitakoiapps-d7263d?style=for-the-badge&logo=tiktok&logoColor=white)](https://www.tiktok.com/@shitakoiapps)
[![Shitakoi on Instagram](https://img.shields.io/badge/Instagram-@shitakoiapps-d7263d?style=for-the-badge&logo=instagram&logoColor=white)](https://www.instagram.com/shitakoiapps)
[![Shitakoi on X](https://img.shields.io/badge/X-@shitakoiapps-d7263d?style=for-the-badge&logo=x&logoColor=white)](https://x.com/shitakoiapps)

---

<p align="center">
  <b>By Shitakoi 下恋</b><br>
  <sub>侘び寂び (wabi-sabi): simple and imperfect can be beautiful too.</sub>
</p>
