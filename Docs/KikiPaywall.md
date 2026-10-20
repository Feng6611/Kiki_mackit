# KikiPaywall

## Feature List

- Lightweight paywall plan model.
- Reusable paywall sheet/content shell and header.
- Optional standalone paywall window controller.
- Reusable plan card, feature row, stat item, and action label views.
- Loading, disabled, selected, and unavailable visual states.

## Recommended Adoption

Most Apps should render a `KikiCompactPaywall` or `KikiOnboardingPaywall` from a
`KikiPaywallPresentation` supplied by the host or `KikiCommercePresentation`.
This is the Feature layer and owns the repeated layout and interaction state.

Use `KikiPaywallSheet`, `KikiPaywallShell`, and individual cards/rows only for a
proven custom surface. Purchase, restore, trial calculation, feature gating, and
post-success routing remain outside Base Kit in both cases.

## Technical Decisions

- SwiftUI-first because this module is presentation-focused.
- No RevenueCat dependency; purchasing and entitlement policy belong to the app
  or the separate `KikiCommerceKit` package.
- `KikiPaywallShell` extracts a stable small-app paywall sheet structure:
  header/content over a fixed action/footer area, optional close button,
  default sheet sizes, and subtle native material background.
- The shell sizes itself to its content, between a floor and a ceiling. It
  lays an unclamped hidden copy of its content out at the real width, reads
  that height, and clamps it; content taller than the ceiling scrolls, and
  nothing below it does. The previous fixed heights hid overflow under the
  actions area, so every new arrangement — a stats card, a second bordered
  button — needed another slack constant to stop clipping the plan cards.
  Those constants (`baseContentSlack`, `statsRowHeight`, `planRowHeight`,
  `secondaryActionRowHeight`, `minimumActionsGap`) are deprecated.
- An onboarding paywall's ceiling is its own height, because it is hosted
  inside the welcome window and may not grow past it. A compact sheet owns the
  screen and may grow to `maximumSheetHeight`.
- Brand tint is reserved for the primary CTA and the selected plan card, the
  only two controls a paywall needs the eye to find. Stat figures, feature
  marks, the stats panel and the sheet background are neutral: when all of
  them carried the tint, the two controls had nothing to stand out against.
- Preset primary/secondary actions use native
  `.borderedProminent`/`.bordered` buttons. Return activates the primary action;
  Escape activates an available close action.
- Stats and ordered actions require stable identities so a refreshed
  presentation does not reset SwiftUI diffing, focus, or animation state.
- Accent pills and plan badges use a tinted foreground on a low-opacity tinted
  background instead of assuming white is legible on every host tint.
- `KikiPaywallWindowController` is only a presentation adapter. It uses
  `KikiWindow` to host app-provided paywall content in a standalone `NSWindow`
  when a sheet is not the right product surface.
- The shell is not a full purchase flow. The host app or `KikiCommerceKit` supplies
  content, action buttons, footer links, loading state, close behavior, and all
  side effects.
- Dismissal policy belongs to the host app. `KikiPaywall` components may render
  close affordances, but they should not decide whether closing means dismissing
  a settings sheet, completing onboarding, skipping a trial prompt, or opening a
  follow-up settings window.

## Host Flow Guidance

When a paywall appears inside onboarding, make every flow-out path explicit. A
common bug is to show onboarding based on `hasSeenOnboarding == false`, but only
mark it complete on purchase or trial start. If the user closes the app, restores
later, is already Pro, or closes the paywall without buying, onboarding can keep
appearing on every launch.

A common pattern is:

1. The onboarding controller owns `hasSeenOnboarding`.
2. Showing onboarding does not mark it complete.
3. Starting a trial, completing a purchase, restoring an entitlement, or tapping
   the onboarding paywall close button marks onboarding complete.
4. The host app decides what happens next, such as closing the onboarding window
   and opening Settings for follow-up configuration.

Before shipping, audit the onboarding flow for all exits: primary CTA, purchase
success, restore success, close button, app quit/relaunch, already-entitled
accounts, and error/cancel paths. Every intentional exit from onboarding should
either complete the flow or deliberately keep it pending.

Keep this orchestration in the app, starter template, or `KikiCommerceKit`. Do not
move entitlement state, onboarding persistence, RevenueCat calls, or
post-onboarding routing into `KikiPaywall`.

## API Shape

- `KikiPaywallShell`: sheet/content-level chrome for paywall surfaces.
- `KikiPaywallWindowController`: optional standalone window presenter.
- `KikiPaywallHeader`: icon, title, and subtitle block.
- `KikiPaywallPlan`: display-only plan model.
- `KikiPaywallPlanCard`: selectable plan card.
- `KikiPaywallFeatureRow`: reusable benefit row.
- `KikiPaywallStatItem`: compact stat display.
- `KikiPaywallActionLabel`: primary/secondary action label with loading state.
- `KikiPaywallDefaults`: default sheet/window sizes and padding.
- `KikiPaywallLayout`, `KikiPaywallPlanLayout`: optional hero, plan rows, width
  and replacement content for the presets.
- `KikiPaywallSheet`: one-call preset that arranges header, stats, features,
  plan cards, primary CTA, and footer for the most common host shape.

## High-Level Feature: `KikiPaywallPresentation`

`KikiPaywallSheet` is an atom layer that takes raw closures and stats. Most
apps go through one more level of indirection: a Commerce-agnostic
presentation that captures *what the user should see right now* without
embedding RevenueCat types or trial math.

- `KikiPaywallAccessState`: `.notStarted | .trial | .expired | .entitled`.
  Host code (or `KikiCommerceKit`) derives this from its own commerce stack.
- `KikiPaywallPlanPresentation`: pure display fields for a plan; maps to the
  `KikiPaywallPlan` atom via `paywallPlan`.
- `KikiPaywallActionPresentation`: caller-owned title, loading state,
  plan-aware enabled predicate, and action. There is no purchase-specific action
  enum in Base Kit. Supply an explicit stable `id` when the host rebuilds the
  presentation from computed state.
- `KikiPaywallPresentation`: full snapshot — access state, header copy,
  plans, features, stats, typed feedback, footnote, footer links, interaction
  state, one primary action, ordered secondary actions, and optional dismiss.

Two preset views consume this presentation:

- `KikiCompactPaywall`: settings-sheet-sized preset.
- `KikiOnboardingPaywall`: larger onboarding-paywall preset.

Neither view touches Commerce or decides which action is purchase, restore,
trial, or dismiss. The host (or `KikiCommerceKit` adapter) constructs the
presentation and feeds it in.

```swift
let presentation = KikiPaywallPresentation(
    accessState: .notStarted,
    headerTitle: "My App Pro",
    headerSubtitle: "Unlock all features",
    plans: planPresentations,
    primaryAction: KikiPaywallActionPresentation(
        title: "Unlock",
        isEnabled: { planID in availablePlanIDs.contains(planID) },
        action: { planID in purchase(planID) }
    ),
    secondaryActions: [
        KikiPaywallActionPresentation(title: "Restore", action: restore)
    ]
)
KikiCompactPaywall(presentation: presentation, selectedPlanID: $planID)
```

## Default Shape With KikiPaywallSheet

The shell + atoms approach stays available, but most apps only need the
preset. `KikiPaywallSheet` accepts data and closures:

```swift
KikiPaywallSheet(
    header: .init(title: "My App", subtitle: "Unlock the full app"),
    stats: [.init(value: "3", label: "Reusable kits")],
    features: ["Menu bar shell", "Settings shell", "Paywall preset"],
    plans: planProducts,
    selectedPlanID: $selectedPlanID,
    primary: .init(
        title: isPro ? "Already Pro" : "Mock Purchase",
        isLoading: isPurchasing,
        isEnabled: !isPro,
        action: purchaseSelectedPlan
    ),
    secondary: .init(
        title: "Restore Purchase",
        isLoading: false,
        isEnabled: !isPro,
        action: restore
    )
)
```

The sheet builds on top of `KikiPaywallShell`, so hosts that need custom
sections can drop down to the shell and atoms without losing visual parity.

The legacy width/height initializers remain only for source compatibility and
are scheduled for removal in `0.9.0`; new code selects `KikiPaywallSheetSize`.

## Hero, Plan Rows And Replacement Content

`KikiPaywallLayout` carries optional host layout for `KikiPaywallSheet`,
`KikiCompactPaywall` and `KikiOnboardingPaywall` (`layout:`). The default
(`.standard`) is the icon header, padded content, plan cards and the preset width.

- `hero`: an `AnyView` that replaces the icon, title and subtitle. It is drawn
  full-bleed (no horizontal padding, flush with the top and side edges) and
  decides its own height; the close button stays on top with a material backing.
  `KikiPaywallShell(headerIsEdgeToEdge:)` is the underlying option. Features,
  plans, actions and footer keep their padding.
- `planLayout`: `.cards` (default) or `.rows`. Rows are `KikiPaywallPlanRow(style: .ring)`:
  title, billing detail, price and badge; a 2-point tint ring marks the selected
  row, a hairline the others, and no radio circle is drawn. Each row is one button
  labeled with title and price that reports the selected trait.
- `width`: overrides the size's width.
- `featuresHeading`: a small headline above the features list.
- `replacementContent`: replaces the header or hero, stats, features and plans
  (an owner summary, a purchase success view). Full-bleed; the actions and footer
  below it are unchanged.

## TODO & Checklist

- Put shared RevenueCat, trial, restore, and entitlement state in
  `KikiCommerceKit`, not `KikiPaywall`.
- Keep grandfathering, product ids, and product-specific access gating outside
  this module.
- Validate visual parity in host apps after replacing local private components.
