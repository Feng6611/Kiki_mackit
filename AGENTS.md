# Kiki_mackit

Reusable macOS UI, AppKit bridges, and commerce-agnostic workflows. Product copy, persistent keys,
routing, distribution, entitlement policy, and app controllers stay in the host. Commerce and
RevenueCat belong in `KikiCommerceKit`; analytics belongs in `KikiAnalyticsKit`.
Product list and targets live in `Package.swift`; public APIs live in `Sources/`.

## Implementation boundaries

- Prefer SwiftUI; keep AppKit bridges narrow and explicit.
- Features are the default entry; implement Features using same-module Atoms (never parallel UI).
- Accept caller-owned values, bindings, and actions. Never add a universal app shell or mandatory
  product settings.
- Name APIs by role: `Overlay` is non-interactive, `Window` owns a window, `Surface` draws chrome.
- Localization: prefer caller-owned localized `String` parameters; where a module must supply default
  copy, use `bundle: .main` (run `script/list_localization_keys.sh` to inspect all keys); never ship
  a `.module` string catalog without explicit need; avoid string-interpolated plurals or fragments.
- Preserve source compatibility with lightweight `@available(*, deprecated)` overloads when needed.

## macOS platform traps (irreducible)

- **`SMAppService.mainApp.register()` `.requiresApproval`**: succeeding leaves `isEnabled == false`
  with no OS prompt, so plain toggles snap back. Always use `KikiLaunchAtLoginModel` +
  `KikiSettingsLaunchAtLoginRow`.
- **App Review Guideline 5.6.1**: `KikiReviewRequestPolicy` + `AppStore.requestReview(in:)` is the
  default; custom `KikiReviewPromptController` carries App Review risk and is opt-in only.
- **Window backgrounds**: never combine `kikiDesktopGlassWindowBackground` with
  `kikiTransparentWindowBackground`.
- **Settings activation**: never use `KikiActivationPolicyCoordinator` to open Settings; open via
  `KikiSettingsOpener` while staying `.accessory`.
- **Onboarding exit**: never gate onboarding completion solely on purchase/trial (leaves non-buyers,
  restorers, and Pro owners trapped in a loop).
- **Private selector allowlist**: `Sources/KikiSettings/KikiSettingsWindow.swift` (`showSettingsWindow:`)
  is the only allowlisted `Selector((` fallback (enforced by `PackageBoundaryTests`).

## Verification

- `swift test` (includes `DesignTokenCheckTests` and `PackageBoundaryTests`)
- `swift build -c release`
- `./script/gallery.sh` for manual layout, resizing, dark mode, keyboard, and VoiceOver checks
- For cross-package public API changes, run `../scripts/verify.sh --all`. Document migrations in `CHANGELOG.md`.
