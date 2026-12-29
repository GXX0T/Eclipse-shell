<div align="center">

# ⌜ Eclipse shell & dotfiles ⌟

[![Last Commit](https://img.shields.io/github/last-commit/GXX0T/Eclipse-shell?style=for-the-badge&color=8AB4F8&logo=git&logoColor=D9E0EE&labelColor=1E202B)](https://github.com/GXX0T/Eclipse-shell/commits)
[![Stars](https://img.shields.io/github/stars/GXX0T/Eclipse-shell?style=for-the-badge&logo=andela&color=F28B82&logoColor=D9E0EE&labelColor=1E202B&v=1)](https://github.com/GXX0T/Eclipse-shell/stargazers)
[![Repo Size](https://img.shields.io/github/repo-size/GXX0T/Eclipse-shell?style=for-the-badge&label=SIZE&logo=protondrive&color=FDD663&logoColor=D9E0EE&labelColor=1E202B)](https://github.com/GXX0T/Eclipse-shell)
[![License](https://img.shields.io/github/license/GXX0T/Eclipse-shell?style=for-the-badge&logo=opensourceinitiative&color=81C995&logoColor=D9E0EE&labelColor=1E202B&v=gpl3)](https://github.com/GXX0T/Eclipse-shell/blob/main/LICENSE)
[![Visitors](https://api.visitorbadge.io/api/VisitorHit?user=GXX0T&repo=Eclipse-shell&countColor=%23C58AF9&labelColor=%231E202B&label=VISITORS&style=for-the-badge)](https://github.com/GXX0T/Eclipse-shell)
</div>

---

<img align="left" width="48" alt="Eclipse Shell Logo" src="https://github.com/user-attachments/assets/ead663e5-ea04-43f5-a137-ddb81485eb9c" />

A **Material 3 (M3)** desktop shell built with [Quickshell](https://quickshell.org) for [Hyprland](https://github.com), bringing a cohesive **Pixel OS (Android 17+)** look and feel to Linux—complete with Lenses, a Control Center, Widgets, and everyday utilities.

<br clear="left"/>



https://github.com/user-attachments/assets/aa6279cc-9b77-4e20-a95c-9ec5e1591173
> [!NOTE]
> This repository contains both the **Quickshell configuration** and **dotfiles**. During [installation](#installation), a graphical UI lets you choose whether to install the full setup or just the shell - all comes with backups.


## Installation

```bash
curl -fsSL https://raw.githubusercontent.com/GXX0T/Eclipse-shell/main/installer/bootstrap.sh | bash
```

> [!WARNING]
> Currently, the entire shell has only been tested on **CachyOS**. You are welcome to try it on other Arch-based distros, though I cannot guarantee everything will work properly yet. Support for more [distros](#supported-distros) will be added over time. Please note, its in **Public Beta Release**, bugs are expected. 
>
> Found a bug or compatibility issue? Please open a [Bug report](#bug-report).


## Supported distros
- CachyOS

## Requirements

### Base

`Hyprland` version `0.55` or higher

`Quickshell` version `0.3.2` or higher

>[!TIP]
> If you don't have them installed, the installation script will tell you that and **will do that for you**. Follow the instructions on the console and you are good to go.

## Gallery

<table>
  <tr>
    <td>
      <img width="1920" height="1080" alt="2026-12-29-171715_hyprshot" src="https://github.com/user-attachments/assets/c3e47728-10f7-4c31-95a5-82f114e9cfea" />
    </td>
    <td>
      <img width="1920" height="1080" alt="2026-12-29-171810_hyprshot" src="https://github.com/user-attachments/assets/1218371d-f339-4c35-b4ae-f3f7aae2ac5f" />
    </td>
  </tr>
  <tr>
    <td>
      <img width="1920" height="1080" alt="2026-12-29-172132_hyprshot" src="https://github.com/user-attachments/assets/13626469-b282-45d3-b298-214671ff6576" />
    </td>
    <td>
      <img width="1920" height="1080" alt="2026-12-29-174320_hyprshot" src="https://github.com/user-attachments/assets/1d7cbc1e-9b08-4766-b06b-f48031724060" />
    </td>
  </tr>
  <tr>
    <td>
      <img width="1920" height="1080" alt="2026-12-29-172327_hyprshot" src="https://github.com/user-attachments/assets/1b50a499-0b79-4711-b2c9-738e7294eba8" />
    </td>
    <td>
      <img width="1918" height="1080" alt="2026-12-29-171927_hyprshot" src="https://github.com/user-attachments/assets/7365261d-32ae-49b2-af12-61409c8fe3e5" />
    </td>
  </tr>
</table>

## Bug report
Eclipse Shell includes built-in automatic and manual bug reporting. Open **Settings → System → Bug report**, fill out the required fields, and you're good to go, thanks!

## Inspiration
- **[Pixel OS (Android 17+)](https://android.com)** & **[Material 3 Expressive](https://material.io)** - The primary design foundation behind the shell's layout, motion, and overall look and feel.
- **[Caelestia Shell](https://github.com/caelestia-dots/shell)** - Huge thanks to Caelestia. This exact shell sparked my interest in Linux, Hyprland, and ricing itself.
- **[end-4 (dots-hyprland)](https://github.com/end-4/dots-hyprland)** - Took plenty of design ideas and inspiration from here as well. Love your M3 implementation!

## Contribution
Not ready yet, will be shipped asap

## AI usage

>[!NOTE]
> The project was completed with AI assistance. That does not mean I asked it to generate the entire shell at once. Instead, the AI helped me fill in code gaps quickly, which significantly sped up the development process. Below you can see model and it's specific usage.

- Google Gemini (via AI mode, no specific model): Handled heavy bug fixes, wrote code, and filled in code gaps.
- Google Gemini 3.8 Flash (free tier, from AI Studio): Handled bug fixes and bulk edits.
- GPT Luna 6: Bulk edits.
- Claude Sonnet 5: Generated tags for emojis and kaomojis.

## License

This project is licensed under the [GPL-3.0 License](LICENSE).

- **Icons & Design System:** Inspired by [Material 3](https://material.io), using [Material Symbols](https://google.com) (Apache 2.0).
- **Fonts:** Bundled fonts remain under their respective open-source licenses (SIL OFL / Apache 2.0).
- *Note: Eclipse Shell is an independent open-source project and is not affiliated with or endorsed by Google.*
