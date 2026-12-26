# InstaGrab — Repository Invariants

## Build & Install (Windows → WSL `RewordUbuntu`)
- Run `.\Build-InstaGrab.ps1 -CheckOnly` to run Windows source, icon, plist, entitlement, and link-regex checks (`Tests/verify.py`).
- Run `.\Build-InstaGrab.ps1` to run Swift unit tests (`core-checks`) in `RewordUbuntu`, package `xtool/InstaGrabApp.ipa`, and verify the archive.
- Run `.\Build-InstaGrab.ps1 -Install` to install onto a connected, unlocked iPhone via the existing Windows Apple Mobile Device Service relay on port `27015` (`USBMUXD_SOCKET_ADDRESS=<wsl-gateway>:27015`).
- If `ani.sidestore.io/v3/get_headers` returns transient HTTP `502`, retry — Apple caches device registration across attempts.

## Privacy & Network Isolation
- RapidAPI key (`instagram-scraper-api2.p.rapidapi.com`) is stored exclusively in iOS Keychain (`kSecAttrAccessibleWhenUnlockedThisDeviceOnly`) and shared between the main app and Share Extension via the App Group.
- `X-RapidAPI-Key` must ONLY be sent to `RapidAPI.host` over HTTPS — never to media CDN hosts (`URLRequest(url: slide.source)`).
- Never add `NSLocalNetworkUsageDescription`, `NSAppTransportSecurity`, localhost proxies, or hardcoded API keys.

## Icon & Branding Invariants
- `Support/AppIcon.png` must be an **opaque `1024×1024` 8-bit RGB PNG** (color type `2`, no alpha channel — enforced by `Tests/verify.py`).
- Master transparent SVG mark (`IG Stamp`, no square box) lives at `brandkit/exports/instagrab-mark.svg` and `docs/assets/mark.svg`.
- In-app brand logo (`Sources/GrabCore/BrandLogo.swift`) renders natively in SwiftUI in both the Home dashboard header and Share Extension header.

## Verification Before Pushing
- Run `python Tests/verify.py` (0 errors).
- Run `node --check docs/app.js` whenever editing the GitHub Pages site.
- Never commit API keys (`gsk_*`, `sk-*`, `ghp_*`, `AKIA*`).
