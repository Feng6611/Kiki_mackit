# Kiki_mackit

Reusable macOS app kit for small Kiki apps: native SwiftUI/AppKit presentation primitives,
permission helpers, and commerce-agnostic workflows (`Package.swift` is the authoritative list of
library products; `KikiCore` is intentionally internal).

Paid access and RevenueCat transport live in `KikiCommerceKit`; telemetry lives in
`KikiAnalyticsKit`. Product copy, storage keys, routing, and policy stay in the host app.

## Development & Verification

```sh
swift test
swift build -c release
./script/check_design_tokens.sh
./script/list_localization_keys.sh
./script/gallery.sh   # launches Examples/ComponentGallery for interactive UI checks
```

## References

`KikiAuthorization` is independently implemented for Kiki and inspired by
[zats/permiso](https://github.com/zats/permiso).
