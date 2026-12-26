<p align="center">
  <img src="./docs/assets/og-banner.png" alt="InstaGrab — Share. Preview. Save. Keep." width="100%" />
</p>

<h1 align="center">InstaGrab for iOS</h1>

<p align="center">
  <strong>Share. Preview. Save. Keep.</strong><br />
  A native SwiftUI iPhone app and Share Extension built with <code>xtool</code> — save authorized Instagram Reels, photos, and multi-slide carousels straight to an offline Library and Photos. Zero ads, zero proxy servers, Keychain-isolated BYOK.
</p>

<p align="center">
  <a href="https://theshubzworld.github.io/InstaGrab-iOS/"><strong>🌐 Website</strong></a> ·
  <a href="https://github.com/theshubzworld/InstaGrab-iOS"><strong>GitHub</strong></a> ·
  <a href="https://buymeacoffee.com/shubzworld"><strong>☕ Buy Me a Coffee</strong></a>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/iOS-17%2B-181920?style=flat-square&logo=apple&logoColor=white" />
  <img alt="Version" src="https://img.shields.io/badge/version-1.0.1%20(build%203)-e11d74?style=flat-square" />
  <img alt="Toolchain" src="https://img.shields.io/badge/built%20with-SwiftPM%20%2B%20xtool-f59e0b?style=flat-square" />
  <img alt="License" src="https://img.shields.io/badge/license-Apache--2.0-10b981?style=flat-square" />
</p>

---

## Why InstaGrab?

- **Share Sheet + Quick Grab:** From Instagram, tap **Share → More → InstaGrab**. Enable **Quick Grab** to queue single Reels immediately without leaving the feed. Carousels always open the slide picker first.
- **Selective Carousel Downloads:** Preview mixed photo/video carousels, toggle individual slides, read or share captions, and queue only what you want.
- **Offline Library & Viewer:** Thumbnail grid + list toggle, search, `All` / `Videos` / `Photos` / `Favourites` filters, swipeable filmstrip viewer, pinch & double-tap zoom for photos, and auto-pausing video playback.
- **Privacy-First Photos Export:** Uses iOS add-only Photos permission (`.addOnly`) so InstaGrab can export your saves without ever reading your Camera Roll. Local copies stay intact until you remove them, and removing a local copy leaves Photos untouched.
- **Keychain-Isolated BYOK:** Your personal RapidAPI key (`instagram-scraper-api2.p.rapidapi.com`) stays in iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`), shared with the Share Extension via App Group. The key is never sent to media CDN hosts.

---

## Architecture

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

---

## Build & Install on Windows

Open PowerShell in the `InstaGrab` folder. The script runs Windows checks (`Tests/verify.py`), compiles and runs the offline Swift tests in WSL (`RewordUbuntu`), builds `xtool\InstaGrabApp.ipa`, and verifies its contents and entitlements.

```powershell
.\Build-InstaGrab.ps1
```

To build and install directly onto a connected, unlocked iPhone via the existing Windows USB relay on port `27015`:

```powershell
.\Build-InstaGrab.ps1 -Install
```

To run source, icon, plist, entitlement, and link checks only (zero API quota used):

```powershell
.\Build-InstaGrab.ps1 -CheckOnly
```

---

## First Launch

1. Open **Settings** in InstaGrab, paste your personal RapidAPI key for `instagram-scraper-api2.p.rapidapi.com`, and tap **Save key**.
2. Grant **add-only Photos** permission if you want automatic Camera Roll exports.
3. Paste any authorized Reel or post link on **Home**, or share directly from Instagram via **Share → More → InstaGrab**.

---

## Scope & Responsibility

Save only media you own or have permission to download. InstaGrab saves the available combined media file and does not merge separate audio/video tracks.

---

## More Apps by Shubz World

| App | Description | Links |
|---|---|---|
| **Reword** | Full daily QWERTY iPhone AI keyboard with 20 actions, 4 themes &amp; 9 BYOK providers | [Website](https://theshubzworld.github.io/Reword-iOS/) · [GitHub](https://github.com/theshubzworld/Reword-iOS) |
| **ComfiO** | Local-first Windows hub for ComfyUI multi-builds, shared models &amp; Workflow Vaults | [Website](https://theshubzworld.github.io/ComfiO/) · [GitHub](https://github.com/theshubzworld/ComfiO) |
| **SliceRing** | Hold Space on any file for a radial wheel of 35+ instant local actions | [Website](https://theshubzworld.github.io/SliceRing/) · [GitHub](https://github.com/theshubzworld/SliceRing) |
| **ShutDaCut** | Local-first AI video editor for Windows with LUTs, captions &amp; GPU export | [Website](https://theshubzworld.github.io/ShutDaCut/) · [GitHub](https://github.com/theshubzworld/ShutDaCut) |
| **RecordME** | Screen recorder, screenshot annotator &amp; instant OCR studio for Windows | [Website](https://theshubzworld.github.io/RecordME/) · [GitHub](https://github.com/theshubzworld/RecordME) |
| **OwliO** | Local-first voice dictation studio for Windows | [Website](https://theshubzworld.github.io/OwliO/) · [GitHub](https://github.com/theshubzworld/OwliO) |

---

## License

Licensed under the [Apache License 2.0](./LICENSE). Made by **Shubz World** (`@theshubzworld`).
