# Shun Station — v0.1 preview

Standalone iPhone 7 desk station, iOS 15+, SwiftUI + WKWebView. Bundled offline clock, multiple countdown timers, checklist, focus presets, dim theme. Timers use absolute end times but do not deliver background notifications. LocalStorage persistence must be verified on actual iOS 15; do not use for critical deadlines or company records. No laptop connection, account, or location access.

## Build
Run Build Shun Station in Actions; download unsigned IPA and sign before installation.

## Web update
Public static UI only. In Settings > Pages choose GitHub Actions, then run Publish web updates. The workflow computes the hash of the exact HTML deployed. Increment site/version.txt for every web release. Native changes require a new signed IPA. The app checks on launch/foreground once daily and via Settings, validates SHA-256, and retains the cached package on download failure. No background updates while closed. Hash is integrity protection, not independent signing. Keep repository access secure. Never put personal or company data in site/.

Weather, live TV, traffic cameras, Bluetooth scanner and PC monitor are not yet included. Device testing and Xcode compilation pending.
