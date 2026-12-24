# Changelog

## 0.14.0 - 2026-12-25

### Added

- `KikiPaywallPlanRowStyle.prominent` fills the selected plan row with the tint
  instead of drawing a border and enlarges the plan title and price.
- `KikiPaywallPlanLayout.prominentRows` uses those rows in `KikiPaywallSheet`
  with a taller primary button. Meant for a paywall with one plan. Replacement
  content and a sheet without plans keep the standard button; `cards` and
  `rows` look as before.

### Compatibility

- Both public enums gain a case. A host that switches over them without a
  `default` needs to handle it. `KikiCommerceKit` 0.7.0 needs no change: it
  declares `Kiki_mackit` `0.12.0 ..< 1.0.0` and passes the layout through.

## 0.13.0 - 2026-12-11

### Added

- `KikiWindow` exposes `KikiAppActivation.activate()`, `KikiFirstClickHostingView`,
  `KikiWindowReader` and `.kikiWindowReader(_:)`, `KikiSheetHostFitter`, and
  `KikiPanelController` with HUD and utility presets. The sheet fitter restores
  the original height at the window's current position.
- `KikiActivationPolicyCoordinator` adds ref-counted `beginSession(id:reason:)`
  and `endSession(id:)` sessions while preserving `previousFrontmostApplication`.
- `KikiSettingsCoordinatorView(coordinator:layout:content:)` takes a shared
  `KikiSettingsWindowLayout` and uses the controller's layout when omitted.
- `KikiScreenEdgeOverlayPresentation.persistent` and `.ended` provide
  product-neutral overlay presets with caller-owned copy and symbols.
- Default library strings have bundled English, Simplified Chinese, Japanese,
  German and French translations. Existing host catalog entries override
  package copy key by key. Run `script/list_localization_keys.sh` for the keys.

### Changed

- `KikiOverlay` replaces the 30 FPS `TimelineView` body recomputation with
  Core Animation opacity and glow-scale pulses, respects Reduce Motion, uses a
  cancellable `.task` clock for entry/edge/toast transitions, and detaches
  excess screen panel content views on hide or screen removal.
- `KikiAuthorizationAssistant` stops its 1 Hz authorization poll timer when
  System Settings terminates, resumes or dismisses when Settings or the host
  app activates, and wraps `AXObserver` callbacks in a safely cleaned-up
  observation object on deinitialization.
- `KikiWindow` allows `.transparentUtility` borderless windows to become key
  and main; `KikiApplicationIcon.current` and `KikiSettingsApplicationRow`
  cache lookups.
- Trigger corners use mouse-movement events and a one-shot dwell timer.
  The legacy `pollingInterval` parameter and property are still accepted.
  Call `configurationDidChange()` after editing the provider's settings to
  apply them immediately, including cancellation when the setting is disabled.
- Menu bar popovers build their content on first show. Drop registration follows
  status button window changes, and status item cleanup runs on the main thread.
- Paywall actions without explicit IDs derive a stable UUID from title and
  style. Give distinct IDs to actions that share both. Default paywall and
  review icons use `KikiApplicationIcon.current`.
- Explicit dimensions on the legacy Settings coordinator initializer apply
  even when they equal the package defaults, subject to the layout bounds.

### Deprecated

- Settings coordinator dimension overloads and the window controller's
  legacy `windowTitle:` initializer. Use `KikiSettingsWindowLayout`.
- Onboarding `.welcome`, `.features`, `.permission`, `.success`, and
  `.paywallHandoff`. Use `.custom(id:view:)` for app-owned steps.
- Overlay `lockStarted` and `lockEnded`. Use `persistent` and `ended`, and
  pass the previous lock-specific title and symbol explicitly if desired.
- `KikiReviewPromptView` and `KikiReviewPromptController`. Use
  `KikiReviewRequestPolicy` and `KikiSystemReviewRequest` for App Store
  Guideline 5.6.1.

## 0.12.0 - 2026-10-24

### Added

- `KikiMenuBarDropConfiguration` and the `KikiMenuBarPopoverController`
  `dropConfiguration:` initializer overload / `setDropHandler(_:)` accept
  host-defined pasteboard types on the status item's window while the pointer
  is over the button. Supported drags use the system button highlight; the host
  receives the pasteboard and decides whether the drop succeeds. Existing
  initializer and accessibility behavior remain unchanged.
- `KikiPaywallLayout` (`layout:` on `KikiPaywallSheet`, `KikiCompactPaywall` and
  `KikiOnboardingPaywall`) with `hero`, `planLayout`, `width`,
  `replacementContent` and `featuresHeading` (a small headline above the features).
  The released initializers keep their exact signatures; the new argument lives
  on overloads where it is required, so initializer references and trailing
  closures still bind as before. A hero replaces the icon header and is drawn full-bleed,
  flush with the sheet's top and side edges; `replacementContent` replaces the
  header, stats, features and plans (owner and success views). `.standard`, the
  default, is unchanged.
- `KikiPaywallPlanLayout` (`.cards`, `.rows`) and `KikiPaywallPlanRowStyle`
  (`.radio`, `.ring`). `KikiPaywallPlanRow(style: .ring)` shows title, detail
  line, price and badge, a 2-point tint ring on the selected row and a hairline
  on the others, with no radio circle. One accessible button, selected trait.
  The default `.radio` keeps today's look.
- `KikiPaywallShell(headerIsEdgeToEdge:)`: the header drawn without horizontal
  padding or top inset. `KikiSheetShell(closeButtonHasBacking:)`: a material disc
  behind the close control for content under the corner. Both are required on
  new overloads; the released initializers are unchanged.
- `KikiMenuBarPopoverController.updateButtonImage(_:)` displays a host-supplied
  template image, including custom symbols from the host's asset catalog.
- Approval-aware Launch at Login: `LaunchAtLoginStatus`, `LaunchAtLoginOutcome`,
  `LaunchAtLogin.status`, `LaunchAtLogin.setEnabled(_:)`,
  `LaunchAtLogin.openSystemSettingsLoginItems()`, the injectable
  `LaunchAtLoginService` protocol, `KikiLaunchAtLoginModel` and
  `KikiSettingsLaunchAtLoginRow`. `register()` can succeed and leave the item
  in `.requiresApproval`; the new API reports that instead of snapping the
  switch back off. `LaunchAtLogin.isEnabled`, `LaunchAtLogin.Toggle` and
  `wasLaunchedAtLogin` are source-compatible and `isEnabled` still means
  "actually enabled". Its setter no longer unregisters before registering.

### Changed

- `KikiSheetShell` no longer paints `.regularMaterial` on macOS 26 and later,
  where SwiftUI's `.sheet` is already Liquid Glass. Earlier systems keep it.
  The minimum platform is unchanged.

## 0.11.0 - 2026-10-13

### Added

- `KikiAccessStatusRow`: About › Status as one settings row driven by
  `KikiAccessStatusPresentation`. Neutral is plain secondary text, any paid
  plan shows `crown.fill` in the tint, trial `clock`, expired a warning; an
  action adds a chevron. `KikiAccessStatusTone.rowSystemImage` exposes the
  mapping. Use it in `statusContent` instead of a hand-built status row.
- `KikiPaywallAccessState.free`: the free tier of an app without a trial, so
  a paywall no longer has to call a free user "expired". Exhaustive switches
  over `KikiPaywallAccessState` need the new case (pre-1.0 minor break).
- `script/check_design_tokens.sh` checks Kiki source chrome for raw spacing,
  radius, opacity, font-size and color values.
- `KikiDesignTokens.Spacing`: one 2/4-point spacing scale (`xxs` 2 … `xxxl` 24)
  for padding and stack spacing in custom chrome, so hosts stop writing
  per-view numbers.
- `KikiMenuBarPopoverController` takes an optional `contextMenuItems` provider.
  Right-click and control-click show that menu; left-click still toggles the
  popover. Existing callers are unchanged.
- `KikiOnboardingStatusRow` and `KikiOnboardingStatusTone` provide a
  caller-owned readiness/status row for setup, import, sync, and recovery
  states. The row supports status labels, actions, loading, trust notes, and
  accessibility semantics without owning platform state or analytics.
- `KikiReviewRequestPolicy`, `KikiReviewRequestRules`, and
  `KikiSystemReviewRequest` pace App Store review requests by Apple's rules
  (engagement threshold, 14-day spacing, 3 per year, once per version,
  host audience gate) and present the system prompt through
  `AppStore.requestReview(in:)`. The custom `KikiReviewPromptView` is now
  documented as a host-accepted App Review risk (Guideline 5.6.1).

### Changed

- Kiki's own chrome now uses the shared design tokens. Onboarding cards use
  16-point insets, its content and action gaps align to 20/16/12 points, and
  compact status badges use 2-point vertical padding. Paywall and review groups
  align to 8/12/16-point spacing; weak tint and shadow fills use shared opacity
  levels, and muted labels use semantic tertiary colors. The onboarding
  background tint and the screen-edge glow keep their tuned values as named
  constants, and so does the toast icon's 9-point radius.
- `script/check_design_tokens.sh` scans whole files, so a value written on the
  line after `.padding(` is caught; an exemption needs a reason, and a path
  that is not a readable file exits 2. Apps can run it on their own files.
- `KikiPaywallSheet` without plan cards (an entitled access summary) uses a
  300-point minimum instead of the purchase minimum, removing the empty band
  above its action.

### Migration from 0.10.1

`KikiPaywallAccessState` gains `.free`, the intended pre-1.0 minor break:
exhaustive switches over it need the new case. Kiki's own chrome moved onto
its tokens, so onboarding cards, paywall and review spacing shift by 1–4
points (listed under Changed); no public signature changed. Hosts that
hand-built an About › Status row can switch to `KikiAccessStatusRow`.

## 0.10.1 - 2026-10-04

- `KikiSingleWindowController` centers a newly created window when its
  `frameAutosaveName` has no stored frame (first launch, or an empty name),
  instead of skipping centering whenever an autosave name is set.

## 0.10.0 - 2026-09-08

### UI and API refinements

- Share Settings size constraints through `KikiSettingsWindowLayout`; coordinator views
  inherit the registered window's sizes, including maximum bounds.
- About accepts tint and URL interception together, keeps link values visible,
  and displays access subtitle, action and loading state. Neutral status is no
  longer styled as a warning; apps choose warnings explicitly.
- Copy rows show transient success feedback (host-localized `Copied`), and
  adaptive pickers fall back to menus when their labels do not fit.
- Review keeps the custom design, grows within a 560-point ceiling, and stacks
  long action labels. Sheets expose scroll indicators for overflowing content.
- Onboarding progress respects Reduce Motion. Add a standalone component Gallery.
- Remove obsolete refactor plans and app-specific third-party guidance.

### Migration from 0.9.1

Settings initializer signatures remain available. The menu `action` enum case
now includes badge text, symbol and tint associated values: update exhaustive
pattern matches to the expanded case. Construction using existing labels and
defaults continues to work. This is the intentional pre-1.0 minor-version break.


### Added

- About extension slots: `KikiStandardAboutPane.statusContent`,
  `.additionalLinks`, and `.additionalSections`, plus
  `KikiAboutPane.additionalSections`. Existing pane types and initializers
  remain source compatible.

- **`KikiReview` review/feedback prompt Feature.** Hosts provide all copy and
  actions; Kiki supplies a single-instance compact window, native buttons, and
  explicit review/not-now/closed outcomes. It deliberately does not import
  StoreKit or claim that a review was submitted.

- **`KikiSheetShell` — the card chrome shared by every Kiki sheet.** A fixed
  width, a height that follows its content between a floor and a ceiling
  (scrolling past it), a plain material background, and one close control in
  the top-trailing corner. `KikiPaywallShell` is now built on it, so a sheet
  added later — a shortcuts list, a what's-new card — inherits the same size
  behaviour and the same way out instead of reinventing either. Present it
  inside SwiftUI's `.sheet`.

- **`KikiMenuItem.action` takes a `badgeText`, a `systemImage` and an
  `imageTint`.** A menu bar menu is a list of equals, so an app with news on
  exactly one item — a trial counting down, a discount holding — had no way to
  say so. The badge uses `NSMenuItemBadge` on macOS 14 and folds into the
  title below it, where dropping the text would be the worse trade.

### Fixed

- Sheet content and footer are measured from their single mounted scroll
  documents with independent preference keys. Resizing no longer duplicates
  lifecycle/task work; normal footers stay pinned and oversized footers scroll
  within half the shell height. Actual hosting tests cover these behaviors.
- Standard About copy rows retain their copy action when `onOpenLink` is set;
  URL interception applies only to link rows, covered by routing regression tests.

- **Menu titles stay on one vertical line when a single item carries an icon.**
  AppKit reserves the image column per item, not per menu, so one icon pushed
  that title right and left the rest where they were. `KikiMenuBuilder` now
  hands the remaining items a transparent image of the same size.

### Changed

- **The paywall sheet takes the height its content needs.** `KikiPaywallShell`
  gained a `minimumHeight`/`idealHeight`/`maximumHeight` initializer; it
  measures its content at the real width and clamps the result, scrolling only
  past the ceiling. The fixed heights hid overflow under the actions area, so
  each new arrangement needed another slack constant to stop clipping the plan
  cards. The single-`height:` initializer is unchanged and still right for
  content of one fixed shape.
- **Brand tint is limited to the primary CTA and the selected plan card.**
  `KikiPaywallStatItem` figures, `KikiPaywallFeatureRow` marks, the
  `KikiPaywallStatsCard` panel and the shell background no longer take the
  tint, so the two controls a paywall needs found have something to stand out
  against. Both views keep their `tint` parameter for source compatibility and
  ignore it.

### Deprecated

- `KikiPaywallDefaults.baseContentSlack`, `.minimumActionsGap`,
  `.statsRowHeight`, `.planRowHeight`, `.secondaryActionRowHeight`. Sheets
  measure their own content; nothing computes a height from row constants.

## 0.9.1 - 2026-07-28

### Added

- **`badgeCount` on `KikiMenuItem.action`.** Renders as an `NSMenuItemBadge` on
  macOS 14+, the system treatment for a count in a menu: trailing-aligned and
  secondary, so the label reads first and the number sits alone against the
  right edge. Ignored on macOS 13, where callers should fold the number into
  the title. Defaults to `nil`.

### Fixed

- **Plan cards in a row now share a height.** A `badge` was laid out inside the
  card's stack, so a badged card was ~22pt taller than its neighbours: their
  prices sat on different baselines and the taller card ran under the actions
  area. `KikiPaywallPlanCard` gains `reservesBadgeSpace` (default `false`, so
  standalone callers are unchanged); `KikiPaywallSheet` sets it whenever any
  plan in the row carries a badge.
- **Sheet height follows its content.** The fixed sheet sizes fit a header,
  features and plans with a little slack below, and the content sits in a
  scroll view — so anything beyond that slack was silently hidden under the
  actions area instead of growing the sheet. A stats card plus a second
  bordered button (the "purchase or start trial" state) clipped the plan cards
  outright. `KikiPaywallSheet` now grows by whatever a stats card and each
  bordered secondary button need beyond `baseContentSlack`, keeping
  `minimumActionsGap` clear, and reclaims `planRowHeight` when it has no plans
  to show. A sheet whose extra content still fits the existing slack keeps its
  exact previous size.

### Changed

- **Localization opt-in.** Kit-owned English literals now resolve through
  the host app's main bundle via `String(localized:, bundle: .main, ...)`.
  Adopting apps that add the matching keys to their own `.xcstrings`
  automatically render Kit strings in the app's locale; apps that do not
  keep seeing the previous English source. Sites converted:
  - `KikiMenuBar.KikiMenuItem.quit`: `Quit %@`
  - `KikiAuthorization.KikiAuthorizationPanel.title`: `Accessibility`,
    `Screen Recording`
  - `KikiAuthorization.KikiAuthorizationAppDragSourceView`:
    `Drag me into the list`, `Drag upward`
  - `KikiPaywall.KikiPaywallPlanCard` accessibility value: `Selected`,
    `Not selected`
  - `KikiSettings.KikiSettingsAppPicker` placeholder: `Select an app…`
    (also switched `...` → `…`)
  - `KikiSettings.KikiAppMetadata` default About links:
    `Terms of use`, `Privacy policy`
  - `KikiSettings.LaunchAtLogin.Toggle()` no-arg init is unchanged;
    callers wanting localization should use the `LocalizedStringKey` or
    `Text`-block overload (already supported).
  - `KikiTriggerCorner.title`: `Top Left`, `Top Right`, `Bottom Left`,
    `Bottom Right`
  - `KikiOnboardingPermissionRow` defaults: `Allowed`, `Not connected`

  See `Docs/Localization.md` for the caller-owned pattern and the full
  key contract each host app is expected to provide.

## 0.9.0 - 2026-07-20

Focus: paywall CTA hierarchy, Settings sizing that fits menu-bar
utilities, and an authorization overlay that reads as native macOS
chrome. Six of the seven commits landed after Cat Lock and Clipboard
Drop shipped on 0.8.2, driven by design review against those apps.

### Added

- `KikiPaywallActionStyle` (`.bordered` / `.footerLink`) plus a `style`
  field on `KikiPaywallActionConfig` and `KikiPaywallActionPresentation`.
  Actions marked `.footerLink` render as dot-separated `.link`-style
  buttons inside the paywall footer instead of stacking under the primary
  CTA. Commerce Kit tags Restore, Retry, and "Manage Subscription" style
  actions as `.footerLink`; apps automatically stop showing them as
  full-width bordered buttons.
- `KikiPaywallLinkActionButton` atom for hand-composed paywall footers.
- `KikiSettingsPickerLayoutPreference` (`.segmented` / `.menu` /
  `.adaptive`) plus a `preferredStyle:` parameter on
  `KikiSettingsSegmentedPickerRow`. Default `.adaptive` keeps the
  segmented control for 2–4 options and falls back to a menu popup for
  5+, so wide segmented rows no longer push Settings past its max
  content width.
- `KikiDesignTokens` namespace (`Opacity`, `CornerRadius`, `Separator`)
  for shared magic numbers across custom chrome. Adopted by paywall
  atoms, onboarding scaffolds, and the permission row.
- `KikiOnboardingDefaults.maxRowsPerStep` constant (previously a hard-
  coded `3`) plus a debug assertion when callers exceed it.
- `KikiOnboardingPermissionRow` gains optional `trustNote:`,
  `authorizedLabel:`, and `unauthorizedLabel:` parameters. Apps
  requesting sensitive permissions (keystroke interception, screen
  recording) can render a short privacy assurance under the instruction
  without laying out custom chrome.
- `KikiAuthorizationAssistant.present(...)` accepts optional
  `trustNote:` and `tint:` parameters, propagated through the overlay
  chrome (icon disc, chevron.up, chip hover color). `tint` defaults to
  `.controlAccentColor` so existing callers see no behavior change.

### Removed

- The four size-less `KikiPaywallSheet` compatibility initializers
  scheduled for removal in 0.9.0; pass `size:` instead. The downstream
  app matrix no longer calls them.
- `KikiDesignColor.brandAccent`, `brand_accent`, and `system_accent`
  aliases scheduled for removal in 0.9.0; use `proAccent` and
  `systemAccent`.
- `KikiPaywallActionLabel`'s `isProminent` parameter, which was accepted
  but never applied.

### Changed

- `KikiPaywallStatConfig.id` is now a `String` derived from `value` +
  `label` (pass `id:` to override), replacing the hand-rolled FNV UUID
  derivation.
- Opacity and corner-radius values for custom chrome (plan cards, stats
  panels, pills, badges, hero surfaces, permission rows) now come from
  `KikiDesignTokens` instead of per-component literals. Selected-card
  tint stroke is unified at 50% and muted separator strokes at 40%.
- `KikiSettingsStatusRow` collapses its two initializers into one with
  `tint: Color = .accentColor`.
- Settings default sizing changed to fit menu-bar utility Settings:
  width fixed at 500, height min 480 / ideal 620 / max 780 (was 540 /
  540 / 640 / 720). Fresh windows now open at ideal height so the
  busiest expected tab (Cat Lock's Lock pane) fits without clipping the
  trailing section — the previous `max(current, minimum)` flow let
  AppKit clamp fresh windows to 480 and stopped growing.
- `KikiPaywall.swift` split into seven focused files
  (`KikiPaywallTypes` / `Sheet` / `Shell` / `PlanViews` / `Atoms` /
  `StatusHeader` / `WindowController`). No public API change; incremental
  edits get scoped diffs.
- `KikiOnboardingPermissionRow` visual polish: dropped the trailing
  chevron (misled users into thinking the card had a detail view), the
  loud orange "Needs Permission" pill (a first-launch state doesn't
  warrant a warning tone), and moved the authorized label to a soft
  systemGreen pill.
- `KikiAuthorizationAssistant` overlay redesigned for a more native
  popover feel — corner radius 18 → 12, dirty separator border removed,
  chip shadow removed (both were reading as grit against the material),
  and a subtle tint radial-gradient wash added at the top for depth.
  The bottom drag chip is now a passive visual anchor; the entire
  overlay is a drag source, so users don't have to aim for a 40pt
  strip. The overlay auto-dismisses when the permission is granted
  (1s poll) — no need for a manual close button.

### Fixed

- `KikiPaywallActionLabel`'s loading spinner now tints with the passed
  `tint` instead of the system default accent.
- Paywall primary/secondary buttons no longer apply a manual disabled
  opacity on top of the native bordered disabled treatment.
- `KikiOnboardingRowsContent` asserts in debug when more than
  `KikiOnboardingDefaults.maxRowsPerStep` (3) rows are passed, instead
  of silently dropping them.
- Authorization overlay drag hint switched from `arrow.up.circle.fill`
  (read as an upload button, invited clicks on a non-interactive glyph)
  to `hand.point.up.left`, and the chip detail copy from "Drag to the
  list above" to "Drag me into the list". Hover deepens the chip fill
  and swaps the cursor to `openHand`.

## 0.8.2 - 2026-07-19

### Fixed

- Paywall actions now use native bordered button styles, Return/Escape keyboard
  roles, stable action/stat identities, semantic typography, and tint-safe badge
  treatments.
- Settings uses bounded ideal/minimum/maximum geometry instead of forcing every
  pane to `540×560` or restoring an unbounded oversized frame; onboarding
  content scrolls when copy or localization exceeds the welcome-window envelope.
- Settings, Onboarding, Paywall, and Overlay replace hardcoded text point sizes
  with semantic styles. Overlay palettes now use adaptive macOS system colors.
- About access status intentionally uses orange for inactive/expired states and
  the Kiki purple accent for trial/Pro/lifetime states unless the host supplies
  an explicit tint.
- Onboarding rows derive stable value identities instead of allocating a new
  UUID each time a view model is rebuilt.
- Paywall plan cards always show the plan name, including cards with badges,
  and expose their full label and selected state to accessibility clients.
- The standard Settings menu title now uses the native ellipsis character.
- Onboarding scaffolds can omit the primary action for event-driven steps that
  advance automatically.

### Deprecated

- `KikiDesignColor.brandAccent`, `brand_accent`, and `system_accent` remain
  source-compatible aliases but are scheduled for removal in `0.9.0`; use
  `proAccent` for Pro status and `systemAccent` for the macOS accent color.
- The four width/height-based `KikiPaywallSheet` compatibility initializers are
  scheduled for removal in `0.9.0` after the downstream app matrix migrates to
  `KikiPaywallSheetSize`.

## 0.8.1 - 2026-07-14

### Fixed

- Transparent utility windows now keep their non-opaque rounded content clip
  through sheet presentation and focus/resize transitions, so an onboarding
  window stays rounded behind an attached paywall sheet.

## 0.8.0 - 2026-07-14

### Fixed

- Onboarding custom steps now receive distinct page identities and direction-aware slide transitions, preventing stale text/image remnants during navigation.
- A lone onboarding action now stays centered at the Command Reopen `200pt` width instead of expanding across the window when Skip is disabled.
- Transparent onboarding utilities now use a borderless, non-opaque window with a draggable background, preserving material transparency without the detached title-bar shadow line.
- Transparent utilities now clip their hosted content to a continuous 20pt corner radius while retaining the native window shadow.
- Onboarding actions can be disabled for event-driven steps such as waiting for a trigger-corner gesture.
- Onboarding paywall sheets now fit inside the welcome-window envelope at `520×520` instead of expanding to `560×620`.

- Resolve the host app icon from `CFBundleIconFile` / `CFBundleIconName` in the
  main bundle before falling back to `NSApp.applicationIconImage`, so standard
  About panes do not display AppKit's generic placeholder.
- Restore the onboarding welcome-window default to `560×520`; taller paywall
  sheets remain a separate presentation instead of defining welcome geometry.
- Restored the source-compatible `windowTitle` parameter on
  `KikiSettingsWindowController.init`. The parameter remains a no-op, but Starter was a real 0.7 caller and
  proved that repository-local usage search was not a safe compatibility gate.

### Documentation

- Defined Feature presets as the default App integration layer and Atoms as the
  advanced escape layer for Settings, Onboarding, and Paywall.
- Added a cross-repository public API compatibility rule.

## 0.7.3 - 2026-07-05

### Changed

- `KikiAccessStatusTone` now carries the canonical tone→SF Symbol→color
  mapping (`systemImage`, `settingsTone`, `foregroundColor(tint:)`). Hosts
  no longer reimplement the per-tone icon/color switch. `trial` uses
  `clock.badge.checkmark` + `.secondary`; `active` uses `checkmark.seal` +
  host tint (no longer `.green`); `expired` uses `exclamationmark.triangle`
  + `.orange`; `neutral` uses `info.circle` + `.secondary`.
- `KikiSettingsStatusRow` accepts a `tint: Color` parameter. When the tone
  is `.accent`, the row renders with the host-supplied tint instead of a
  hardcoded purple. `KikiStandardAboutPane` threads the tint through so
  the access-status row matches the app's brand color.
- `KikiStandardAboutLinks` defaults to three links: `website`, `feedback`,
  `github`. `terms` and `privacy` moved out — they belong in the paywall
  footer now. `support` renamed to `github` with a code-bracket SF Symbol.
  `KikiStandardAboutLink` derives `envelope` for `mailto:` URLs (was
  `doc`).
- `KikiPaywallSheet` renders plans as vertical `KikiPaywallPlanCard`s in
  an `HStack` instead of horizontal `KikiPaywallPlanRow`s in a `VStack`.
  Stats wrap in a new `KikiPaywallStatsCard` tinted card. The header title
  is 24pt bold (was 28pt rounded). `KikiPaywallMessage` is plain text
  (no pill background). Footer links use `Button` with `.link` style
  instead of `Link` styled `.secondary`.
- `KikiOnboardingScaffold` accepts an optional `appIcon: NSImage?`. When
  provided, renders an 88×88 app-icon hero (cornerRadius 20, shadow)
  instead of the SF Symbol. Title is 24pt bold (was 30pt rounded). Primary
  button uses `.tint(tint)`. Optional `stepIndex`/`stepCount` show
  `KikiOnboardingProgressDots` above the action area.
- `KikiOnboardingWindowController` uses `KikiWindow.transparentUtility`
  with `hiddenButtons: .all` — transparent titlebar, no traffic lights.
  Default size is 680×680 (was 560×520).

### Added

- `KikiOnboardingProgressDots` atom: `count` + `currentIndex` + `tint`,
  renders a row of capsules (active = tint, inactive = secondary 0.25).
- `KikiPaywallStatsCard` atom: wraps `KikiPaywallStatItem`s in a tinted
  rounded card.
- `KikiSettingsDebugPreviewRow<Item>` atom: segmented picker with debug
  defaults ("Test override" title, `hammer` icon, orange tint when
  override active). Generic over `Hashable` `Item` so hosts wire it to
  their own preview-mode enum.

## 0.7.2 - 2026-07-05

### Changed

- `KikiStandardAboutPane` now composes the existing row atoms
  (`KikiAppIdentityView` + `KikiSettingsStatusRow` +
  `KikiSettingsLinkRow` + `KikiSettingsCopyRow`) instead of rendering a
  custom `KikiAccessStatusCard` and minimal link buttons. Status appears
  as a tappable row with value + chevron; links show title + derived
  host/email value + trailing icon. `KikiAccessStatusCard` remains as an
  atom for other contexts.
- `KikiStandardAboutLink` now carries non-optional `value`, `systemImage`,
  and `kind` fields, derived in the init. `mailto:` URLs auto-resolve to
  `.copy` kind with the email as value; `https` URLs derive the host as
  value. Hosts can override any field by constructing the link directly.
- `KikiOnboardingPaywall` now delegates to `KikiPaywallSheet` with
  `size: .onboarding` instead of duplicating the sheet's stats/features/
  plans/actions layout (~70 lines removed). Added `KikiPaywallSheetSize`
  enum (`.compact` / `.onboarding`) and a `size` parameter on every
  `KikiPaywallSheet` initializer.
- `KikiOnboardingCoordinator`'s paywall-handoff placeholder now uses a
  new `KikiOnboardingLoadingScaffold` atom that shares the scaffold's
  background, frame, and accessibility label, instead of a hand-rolled
  `VStack { ProgressView(); Text("Loading…") }`.
- Onboarding step transitions use `.transition(.opacity.combined(with:
  .move(edge: .trailing)))` + `.animation(.easeInOut(duration: 0.22))`
  instead of `.id(currentStepIndex)` rebuilds, so advancing/backing
  animates instead of jumping.

### Removed

- `KikiStandardAboutPane.onOpenLink` parameter. No consumer used it, and
  `KikiSettingsLinkRow` already opens URLs via `NSWorkspace`. Hosts
  needing custom routing build their own about from the same atoms.

## 0.7.1 - 2026-07-05

### Fixed

- Onboarding welcome step's optional skip button now routes through
  `coordinator.skip()` instead of calling `coordinator.finish()` directly.
  When `configuration.canSkip == false`, the skip button is hidden rather
  than presenting a working skip affordance that bypasses the documented
  guard.
- `KikiOnboardingCoordinator.back()` now re-runs non-interactive step
  handling. Stepping back into a `.paywallHandoff` step re-fires
  `onPaywallHandoff` (or auto-advances when no callback is set) instead of
  leaving the placeholder visible.
- `KikiSettingsCoordinator<Tab>` no longer exposes `navigation`,
  `opener`, `windowController`, and `tabs` as public properties. Hosts
  route through `select(_:)`, `open(tab:)`, `close()`, and `prepare()`;
  `KikiSettingsCoordinatorView` still composes them internally.
- `KikiStandardAboutPane` is `@MainActor`-isolated so the
  `NSApp.applicationIconImage` default argument evaluates on the main
  actor under Swift 6 strict concurrency.
- `KikiAccessStatusCard` renders a disabled button when
  `presentation.actionTitle` is set but no `action` is supplied, instead
  of silently dropping the affordance.
- `KikiPaywallActionPresentation` and `KikiPaywallActionConfig` now
  conform to `Identifiable` with a stable `UUID` id. Paywall presets
  use `ForEach(…, id: \.id)` instead of `id: \.offset`, so reordering
  or inserting secondary actions no longer glitches SwiftUI animations.
- `KikiAuthorizationAssistant.init()` is `public` again. The 0.6.0
  regression that made it `private` broke callers that constructed their
  own assistant and blocked testability of the new AX-observer logic.
- Removed the no-op `windowTitle` parameter from
  `KikiSettingsWindowController.init`. This was later restored as a deprecated
  overload after the workspace Starter proved it was still a source caller.

### Documentation

- `Docs/KikiCommerce.md` clarifies that `KikiCommerce` was removed *in*
  0.7.0, not before.
- `CHANGELOG.md` 0.7.0 entry now lists all three `KikiCommerceKit`
  targets (`KikiCommerceCore` + `KikiRevenueCat` + `KikiCommercePresentation`)
  and names `CommerceClient` migration consistently with the new package.

## 0.7.0 - 2026-07-05

### Added

- `KikiPaywallPresentation`, `KikiPaywallAccessState`,
  `KikiPaywallPlanPresentation`, `KikiPaywallActionPresentation`, and
  `KikiPaywallLinkPresentation`: Commerce-agnostic view models for paywall
  surfaces. The host supplies the primary and ordered secondary actions, so
  Kit does not infer purchase, restore, trial, or dismiss policy.
- `KikiCompactPaywall` and `KikiOnboardingPaywall` preset views that
  consume a `KikiPaywallPresentation` plus a selected-plan binding.
- `KikiAppMetadata`, `KikiAppMetadata.bundle(_:)`, `KikiStandardAboutLink`,
  and `KikiStandardAboutLinks` in `KikiSettings`.
- `KikiAccessStatusTone`, `KikiAccessStatusPresentation`, and
  `KikiAccessStatusCard` for a Commerce-agnostic access status card.
- `KikiStandardAboutPane` composing `KikiAboutPane` with an optional
  status card and the ordered `KikiStandardAboutLinks` rows.
- `KikiSettingsCoordinator<Tab>` and `KikiSettingsCoordinatorView` for a
  preset Settings flow that owns navigation, opener, and window
  controller.
- `KikiOnboardingStep` (welcome / features / permission / success /
  paywallHandoff / custom) with typed content structs. The `custom` view
  builder receives a `KikiOnboardingNavigation` so it can drive
  `advance` / `back` / `skip` / `finish` without capturing the
  coordinator.
- `KikiOnboardingNavigation`: small struct of `@MainActor` closures
  built by `KikiOnboardingCoordinator` and handed to custom step views.
- `KikiOnboardingConfiguration.canSkip` (default `false`) plus
  `KikiOnboardingCoordinator.canSkip` and `skip()`. `skip()` is a guarded
  no-op when `canSkip` is false; otherwise it commits completion through
  `finish()`.
- `KikiSettingsCoordinator.close()` and
  `KikiSettingsWindowController.close()` for dismissing the Settings
  window imperatively from any trigger.
- `KikiOnboardingConfiguration`, `KikiOnboardingCompletionStore`
  protocol, `KikiOnboardingUserDefaultsCompletionStore`,
  `KikiOnboardingInMemoryCompletionStore`, and
  `KikiOnboardingCoordinator` that drive a multi-step onboarding flow
  with an app-namespaced completion store.
- Configurable onboarding window and minimum sizes plus
  `KikiOnboardingCloseDisposition` for explicit close semantics.
- Exact Settings-window registration through `kikiSettingsWindow(_:)`, used
  automatically by `KikiSettingsCoordinatorView`.

### Changed

- `KikiSettingsWindowController` now tracks the exact SwiftUI Settings window
  registered by its view instead of scanning or mutating `NSApp.windows`.
- `KikiPaywallSheet` supports multiple secondary actions while preserving its
  single-secondary-action initializer.
- Compact and onboarding paywalls render messages, footnotes, and footer links
  together and share host-supplied action semantics.
- Empty onboarding step lists complete immediately instead of presenting an
  empty window.

### Removed

- The `KikiCommerce` target (and its `KikiCommerceTests`). Its types
  (`KikiProAccessManager`, `KikiProPlan`, `KikiProAccessConfiguration`,
  `KikiProPaywallSheet`, `KikiProUpgradeCard`, `KikiProStatusCard`, etc.)
  now live in the separate `KikiCommerceKit` package
  (`KikiCommerceCore` + `KikiRevenueCat` + `KikiCommercePresentation`).
  Replace `import KikiCommerce` with `import KikiCommerceCore` and
  `import KikiCommercePresentation` (and `import KikiRevenueCat` for the
  RevenueCat-backed `CommerceClient`).
- The `RevenueCatCommerceKit` package dependency. Apps that need the
  RevenueCat-backed `CommerceClient` now depend on `KikiCommerceKit`
  and `import KikiRevenueCat`.

### Migration

- 0.6 atom APIs remain available. Apps using the former `KikiCommerce` product
  must move imports and dependencies to `KikiCommerceKit`; see
  `Docs/KikiCommerce.md`.

## 0.6.0 - 2026-06-27

### Added

- tracked `KikiSettingsOpener` fallback logging when the standard
  `Settings...` main-menu item cannot be performed and the package must fall
  back to `showSettingsWindow:`.
- `KikiSettingsMenuPickerRow` for three-or-more-option enumerated settings,
  per macOS HIG.
- `KikiMenuBuilder.menu(from:title:)` pure function so hosts that own their
  own `NSStatusItem` can reuse `KikiMenuItem` semantics without
  `KikiMenuBarController`.
- `KikiOnboarding` module: `KikiOnboardingScaffold`, `KikiOnboardingRow`,
  `KikiOnboardingPermissionRow`, `KikiOnboardingAction`, and
  `KikiOnboardingWindowController`.
- `KikiActivation` module: `KikiActivationPolicyCoordinator` for menu bar
  apps that temporarily promote to `.regular` and restore the previous
  frontmost app.
- `KikiPaywallSheet` preset that arranges header, stats, features, plan
  cards, and primary/secondary actions for the most common paywall shape.
- `KikiOverlayTone` enum (`.alert`, `.success`, `.warning`) so overlay
  presets express intent without hand-tuned color pairs.

### Changed

- `KikiAuthorizationAssistant` follows the System Settings window with
  AX move/resize observers plus the existing workspace activation observer
  instead of a 0.18s `Timer`.
- `KikiSettingsPane` chrome is now just `Form(.grouped)` with top alignment.
  Custom backgrounds, hidden scroll backgrounds, and extra scene padding are
  removed so panes match the system Settings app.
- `KikiScreenEdgeOverlayStyle` public surface narrows to four host-tunable
  values (`glowIntensity`, `toastWidth`, `panelLevel`, `toastDuration`); the
  remaining timing/visual parameters move to internal defaults.
- documented the `KikiPaywallSheet` preset direction for future
  `KikiCommerce.KikiProPaywallSheet` convergence.

### Removed

- `KikiSettingsUI` namespace and its `FormPane`, `LinkButton`, `CopyRow`
  shims and the `AppIdentityView`, `ApplicationRow`, `ApplicationPicker`
  type aliases.
- Deprecated
  `KikiMenuItem.action(title:keyEquivalent:modifierMask:isEnabled:action:)`
  static helper.
- public mutation of `KikiScreenEdgeOverlayStyle` internals; host tuning now
  flows through the narrowed initializer and `screenEdge(glowIntensity:)`.

## 0.5.0 - 2026-06-23

### Added

- Promoted `KikiCommerce` to a first-class documented kit boundary for reusable
  paid-access workflow, not just an implementation detail beside UI modules.
- Added boundary documentation that clarifies the split between
  `RevenueCatCommerceKit` provider transport and `KikiCommerce` app-facing
  reusable monetization workflow.
- Added shared Settings status tones and an authorization status row for
  reusable permission states in menu bar app Settings.
- Added the `KikiTriggerCorner` product for reusable trigger-corner geometry,
  dwell/cooldown state, and AppKit pointer-location monitoring.

### Changed

- Switched `Kiki_mackit` to a remote SwiftPM dependency on
  `RevenueCatCommerceKit` so `KikiCommerce` can ship as a real consumable
  package product instead of a local-only setup.
- Updated README, API conventions, and agent guidance to define Kiki as a
  reusable app kit that may contain reusable UI, platform, authorization, and
  commerce workflow modules.
- `KikiSettingsShell` now keeps tab content alive when switching tabs instead of
  recreating non-selected panes.
- Kept `KikiSettingsOpener.openForMenuBarApp()` in accessory mode when opening
  SwiftUI Settings for menu bar apps, matching Command Reopen's approach and
  avoiding temporary Dock icons.
- Refined `KikiOverlay` toasts into a more compact Raycast-like material
  treatment with smaller accent icons and success palette support.

### Fixed

- `KikiSettingsWindowController` no longer falls back to mutating arbitrary
  visible windows when preparing the Settings scene.
- `KikiSingleWindowController` no longer recenters windows with autosaved
  frames every time they reopen, preserving native macOS window placement
  behavior.

### Tests

- Added focused tests for menu toggle state mapping, Settings opener menu
  traversal, KikiDesign construction, KikiWindow construction, expanded paywall
  display components, and the reusable KikiCommerce workflow.

## 0.4.0 - 2026-05-16

### Added

- Added the `KikiDesign` product for adaptive glass and reusable material surface primitives.
- Added the `KikiWindow` product for SwiftUI-hosted single-window presentation and transparent AppKit window background helpers.
- Expanded `KikiMenuBar` with native menu item declarations, standard shortcuts, status/link/toggle items, settings/about/quit helpers, and SwiftUI popover support.
- Expanded `KikiPaywall` with reusable paywall display models, shell layout, plan cards, feature rows, action labels, and optional standalone window presentation.
- Added an internal `KikiCore` target for package-shared AppKit helpers.

### Changed

- Split `KikiSettings` into focused source files while preserving the public API surface.
- Updated Settings, MenuBar, Paywall, Design, and Window documentation to reflect the current module boundaries.
- Routed repeated URL-opening behavior through shared package-internal helpers.
- Updated app activation helpers to use the macOS 14+ activation API when available.

### Fixed

- Documented the Settings opener fallback selector used after the explicit main-menu Settings item search fails.
- Improved Settings opener behavior coverage for disabled menu items.
