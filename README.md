<div align="center">

<img src="./docs/assets/og-banner.png" alt="InstaGrab — Share. Preview. Save. Keep." width="100%" />

<br />

### Share. Preview. Save. Keep.

**A native SwiftUI iPhone app and Share Extension built with `xtool` — save authorized Instagram Reels, photos, and multi-slide carousels straight to an offline Library and Photos.** Zero ads, zero proxy servers, Keychain-isolated BYOK.

<br />

<a href="#-build--install-on-windows"><img src="https://img.shields.io/badge/%E2%AC%87%20Get%20InstaGrab-iOS%2017%2B-e11d74?style=for-the-badge" alt="Get InstaGrab for iOS 17+"></a>&nbsp;
<a href="https://theshubzworld.github.io/InstaGrab-iOS/"><img src="https://img.shields.io/badge/%F0%9F%8C%90%20Website-theshubzworld.github.io%2FInstaGrab--iOS-181920?style=for-the-badge" alt="InstaGrab Website"></a>&nbsp;
<a href="https://buymeacoffee.com/shubzworld"><img src="https://img.shields.io/badge/%E2%98%95%20Buy%20Me%20a%20Coffee-Support%20InstaGrab-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=181920" alt="Buy Me a Coffee"></a>

<br />

[![Platform](https://img.shields.io/badge/iOS-17%2B-181920?style=flat-square&logo=apple&logoColor=white)](https://github.com/theshubzworld/InstaGrab-iOS)
[![Version](https://img.shields.io/badge/version-1.0.1%20(build%203)-e11d74?style=flat-square)](https://github.com/theshubzworld/InstaGrab-iOS)
[![Toolchain](https://img.shields.io/badge/SwiftPM%20%2B%20xtool-f59e0b?style=flat-square)](#-build--install-on-windows)
[![License](https://img.shields.io/badge/license-Apache%202.0-10b981?style=flat-square)](LICENSE)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-f59e0b?style=flat-square)](#-contributing)

<br />

[**Why InstaGrab**](#-why-instagrab) ·
[**Features**](#-features) ·
[**Build & Install**](#-build--install-on-windows) ·
[**First Launch**](#-first-launch) ·
[**Privacy**](#-privacy-by-design) ·
[**Contributing**](#-contributing) ·
[**More Apps**](#-more-apps-by-shubz-world)

</div>

---

## ✨ Why InstaGrab

Skip ad-ridden web downloaders, broken shortcuts, and shady proxy servers. **InstaGrab** runs natively on iOS 17+ with a Share Extension, selective carousel picker, offline Library + filmstrip viewer, and strict Keychain key isolation.

### InstaGrab at a glance

| | **InstaGrab (iOS)** | Ad Web Downloaders | Generic Shortcuts |
| :-- | :-: | :-: | :-: |
| Native Share Extension + Quick Grab | ✅ | ❌ *(copy/paste in Safari)* | Fragile |
| Selective carousel slide picker | ✅ | Manual per slide | ❌ *(dumps all)* |
| Offline Library + zoom &amp; filmstrip viewer | ✅ | ❌ | ❌ |
| Add-only Photos permission (`.addOnly`) | ✅ | Browser downloads | Full Photos access |
| Ads, popups, or third-party proxy servers | **Zero** | Heavy ads | Varies |
| Open source &amp; verifiable | **Apache 2.0** | Closed | Scripts only |

---

## 🧰 Features

- **Share Sheet + Quick Grab:** From Instagram, tap **Share → More → InstaGrab**. Enable **Quick Grab** to queue single Reels immediately without leaving the feed. Carousels always open the slide picker first.
- **Selective Carousel Downloads:** Preview mixed photo/video carousels, toggle individual slides, read or share captions, and queue only what you want.
- **Offline Library & Viewer:** Thumbnail grid + list toggle, search, `All` / `Videos` / `Photos` / `Favourites` filters, swipeable filmstrip viewer, pinch & double-tap zoom for photos, and auto-pausing video playback.
- **Privacy-First Photos Export:** Uses iOS add-only Photos permission (`.addOnly`) so InstaGrab can export your saves without ever reading your Camera Roll. Local copies stay intact until you remove them, and removing a local copy leaves Photos untouched.
- **Explore Creator Feeds:** Browse public Posts and Reels by username with smooth cursor pagination.
- **Keychain-Isolated BYOK:** Your personal RapidAPI key (`instagram-scraper-api2.p.rapidapi.com`) stays in iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`), shared with the Share Extension via App Group. The key is never sent to media CDN hosts.

<details>
<summary><b>🗂️ Project architecture</b></summary>

<br>

```text
InstaGrab-iOS/
├── Package.swift                 # SwiftPM manifest (iOS 17+)
├── xtool.yml                     # Bundle ID, iconPath, app & Share Extension
├── Support/
│   ├── AppIcon.png               # Opaque 1024×1024 RGB iOS icon (IG Stamp)
│   ├── App.plist                 # Companion app metadata (v1.0.1, build 3)
│   ├── Share.plist               # com.apple.share-services extension
│   └── Shared.entitlements       # App Group container
├── Sources/
│   ├── GrabCore/                 # RapidAPI client, Media parser, Transfers, Preview, BrandLogo
│   ├── InstaGrabApp/             # SwiftUI Home, Explore, Library, Gallery viewer, Settings
│   └── InstaGrabShare/           # Native iOS Share Extension (ShareController)
├── brandkit/exports/             # Editable IG Stamp SVG master & PNG icon kit
├── Tests/                        # Offline Swift parsing tests + verify.py
├── Build-InstaGrab.ps1           # Windows WSL2 + xtool build, check & USB install script
├── AGENTS.md                     # Build, privacy, icon & verification invariants
└── docs/                         # Unified 4-theme GitHub Pages website
```

</details>

---

## 🚀 Build & Install on Windows

Open PowerShell in the `InstaGrab` folder. The script runs Windows checks (`Tests/verify.py`), compiles and runs the offline Swift tests in WSL (`RewordUbuntu`), builds `xtool\InstaGrabApp.ipa`, and verifies its contents and entitlements.

```powershell
# Build & verify IPA
.\Build-InstaGrab.ps1

# Build, verify, and install directly onto a connected, unlocked iPhone (port 27015 relay)
.\Build-InstaGrab.ps1 -Install

# Run source, icon, plist, entitlement, and link checks only (zero API quota)
.\Build-InstaGrab.ps1 -CheckOnly
```

---

## 📱 First Launch

1. Open **Settings** in InstaGrab, paste your personal RapidAPI key for `instagram-scraper-api2.p.rapidapi.com`, and tap **Save key**.
2. Grant **add-only Photos** permission if you want automatic Camera Roll exports.
3. Paste any authorized Reel or post link on **Home**, or share directly from Instagram via **Share → More → InstaGrab**.

---

## 🛡️ Privacy by Design

- **Keychain-only storage:** Your RapidAPI key is stored with `kSecAttrAccessibleWhenUnlockedThisDeviceOnly` and never sent to media CDN hosts.
- **No proxy servers, no accounts, no telemetry:** Metadata uses HTTPS directly to RapidAPI; media downloads directly from the returned HTTPS links.
- **Add-only Photos:** InstaGrab never requests read access to your Camera Roll.
- **Scope:** Save only media you own or have permission to download. InstaGrab saves the available combined media file and does not merge separate audio/video tracks.

---

## 🤝 Contributing

Contributions are very welcome — whether that's Library UX improvements, viewer gestures, parser edge cases, or test coverage.

1. Fork the repo and branch from `main`:
   ```powershell
   git checkout -b feature/my-improvement
   ```
2. Make your change, then confirm checks pass:
   ```powershell
   .\Build-InstaGrab.ps1 -CheckOnly
   ```
3. Commit and open a Pull Request.

Found a bug or have an idea? [Open an issue](https://github.com/theshubzworld/InstaGrab-iOS/issues).

---

## 🧩 More apps by Shubz World

<table>
  <tr>
    <td align="center" width="52">
      <a href="https://theshubzworld.github.io/Reword-iOS/">
        <img src="docs/assets/reword-icon-128.png" width="36" height="36" alt="Reword" />
      </a>
    </td>
    <td>
      <strong><a href="https://theshubzworld.github.io/Reword-iOS/">Reword</a></strong> &nbsp;·&nbsp; <a href="https://theshubzworld.github.io/Reword-iOS/">Website</a> &nbsp;·&nbsp; <a href="https://github.com/theshubzworld/Reword-iOS">GitHub</a><br />
      <sub>Type. Fix. Humanize. Reply. Full daily QWERTY iPhone AI keyboard with 20 writing actions, 4 studio themes, voice notes &amp; 9 BYOK AI providers.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="52">
      <a href="https://theshubzworld.github.io/ComfiO/">
        <img src="docs/assets/comfio-icon-128.png" width="36" height="36" alt="ComfiO" />
      </a>
    </td>
    <td>
      <strong><a href="https://theshubzworld.github.io/ComfiO/">ComfiO</a></strong> &nbsp;·&nbsp; <a href="https://theshubzworld.github.io/ComfiO/">Website</a> &nbsp;·&nbsp; <a href="https://github.com/theshubzworld/ComfiO">GitHub</a><br />
      <sub>Local-first Windows hub for multiple ComfyUI builds, shared multi-drive model folders, versioned Workflow Vaults &amp; Hugging Face model scanning.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="52">
      <a href="https://theshubzworld.github.io/WinMaid/">
        <img src="docs/assets/winmaid-icon-128.png" width="36" height="36" alt="WinMaid" />
      </a>
    </td>
    <td>
      <strong><a href="https://theshubzworld.github.io/WinMaid/">WinMaid</a></strong> &nbsp;·&nbsp; <a href="https://theshubzworld.github.io/WinMaid/">Website</a> &nbsp;·&nbsp; <a href="https://github.com/theshubzworld/WinMaid">GitHub</a><br />
      <sub>Daily Windows storage caretaker — AppData X-Ray, 32× parallel safe cache sweep, C: → D: AI model offloader via NTFS junctions &amp; exact BLAKE2b duplicate hunter.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="52">
      <a href="https://theshubzworld.github.io/SliceRing/">
        <img src="docs/assets/slicering-icon-128.png" width="36" height="36" alt="SliceRing" />
      </a>
    </td>
    <td>
      <strong><a href="https://theshubzworld.github.io/SliceRing/">SliceRing</a></strong> &nbsp;·&nbsp; <a href="https://theshubzworld.github.io/SliceRing/">Website</a> &nbsp;·&nbsp; <a href="https://github.com/theshubzworld/SliceRing">GitHub</a><br />
      <sub>Hold <code>Space</code> on any file in Windows Explorer or Desktop for 35+ instant local actions — live exact-KB compression, visual trimmer, 600 DPI PDF to PNG &amp; one-click Undo.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="52">
      <a href="https://theshubzworld.github.io/ShutDaCut/">
        <img src="docs/assets/shutdacut-icon-128.png" width="36" height="36" alt="ShutDaCut" />
      </a>
    </td>
    <td>
      <strong><a href="https://theshubzworld.github.io/ShutDaCut/">ShutDaCut</a></strong> &nbsp;·&nbsp; <a href="https://theshubzworld.github.io/ShutDaCut/">Website</a> &nbsp;·&nbsp; <a href="https://github.com/theshubzworld/ShutDaCut">GitHub</a><br />
      <sub>Free, local-first AI video editor for Windows — 60fps multi-track timeline, Groq Whisper word-synced lyrics, Premiere Color &amp; WebAudio EQ, 8 Design Systems &amp; NVIDIA NVENC + optional RTX NGX 4K upscaling.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="52">
      <a href="https://theshubzworld.github.io/RecordME/">
        <img src="docs/assets/recordme-icon-128.png" width="36" height="36" alt="Recordme" />
      </a>
    </td>
    <td>
      <strong><a href="https://theshubzworld.github.io/RecordME/">Recordme</a></strong> &nbsp;·&nbsp; <a href="https://theshubzworld.github.io/RecordME/">Website</a> &nbsp;·&nbsp; <a href="https://github.com/theshubzworld/RecordME">GitHub</a><br />
      <sub>Free Windows system-tray screen recorder, 5 ms freeze-frame snip with auto window snap, 13-tool Paint Studio, 65 ms offline OCR &amp; smart auto-zoom motion editor.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="52">
      <a href="https://theshubzworld.github.io/OwliO/">
        <img src="docs/assets/owlio-icon-128.png" width="36" height="36" alt="Owlio" />
      </a>
    </td>
    <td>
      <strong><a href="https://theshubzworld.github.io/OwliO/">Owlio</a></strong> &nbsp;·&nbsp; <a href="https://theshubzworld.github.io/OwliO/">Website</a> &nbsp;·&nbsp; <a href="https://github.com/theshubzworld/OwliO">GitHub</a><br />
      <sub>Free, 100% offline Windows voice typing across 100+ languages, 27 Indian languages &amp; Hinglish powered by local Whisper, Bodhan Flex &amp; Parakeet TDT.</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="52">
      <a href="https://theshubzworld.github.io/LiftDaFrame/">
        <img src="docs/assets/liftdaframe-icon-128.png" width="36" height="36" alt="LiftDaFrame" />
      </a>
    </td>
    <td>
      <strong><a href="https://theshubzworld.github.io/LiftDaFrame/">LiftDaFrame</a></strong> &nbsp;·&nbsp; <a href="https://theshubzworld.github.io/LiftDaFrame/">Website</a> &nbsp;·&nbsp; <a href="https://github.com/theshubzworld/LiftDaFrame">GitHub</a><br />
      <sub>Free local-first Windows 120 FPS &amp; 4K Video AI studio powered by RIFE optical flow, NVIDIA RTX VSR 4K &amp; DLSS 5.</sub>
    </td>
  </tr>
</table>

---

## 📄 License

Released under the **Apache License 2.0**. See [LICENSE](LICENSE) for the full terms.

<br>

<div align="center">

<img src="docs/assets/instagrab-icon-128.png" width="44" height="44" alt="InstaGrab icon">

**InstaGrab** · *Share. Preview. Save. Keep.*

<sub>Crafted for iOS with ❤️ by <a href="https://github.com/theshubzworld">Shubz World (@theshubzworld)</a> · <a href="https://theinstadna.com">theinstadna.com</a> · Instagram: <a href="https://instagram.com/theinstadna">@theinstadna</a> · <a href="https://instagram.com/shubz.ai.labs">@shubz.ai.labs</a></sub>

<br><br>

<a href="https://buymeacoffee.com/shubzworld"><img src="https://img.shields.io/badge/%E2%98%95%20Buy%20Me%20a%20Coffee-Support%20Shubz%20World-FFDD00?style=for-the-badge&logo=buy-me-a-coffee&logoColor=181920" alt="Buy Me a Coffee"></a>

</div>
