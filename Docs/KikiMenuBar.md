# KikiMenuBar

`KikiMenuBar` owns AppKit menu bar plumbing for small macOS apps. It exposes a
menu-item model that hosts declare with closures, two controllers, and a
pure-function builder so non-controller hosts can reuse the same model.

## Public Types

- `KikiMenuItem`: action, toggle, link, status, settings, about, quit,
  separator. Hosts construct an array per refresh; the controller rebuilds the
  `NSMenu` on every show.
- `KikiMenuShortcut`: `KikiMenuShortcut.settings` (command-comma) and
  `KikiMenuShortcut.quit` (command-Q) as the documented defaults; custom keys
  use the explicit init.
- `KikiMenuBuilder.menu(from:title:)`: pure helper that turns
  `[KikiMenuItem]` into an `NSMenu`. Hosts that must own their own
  `NSStatusItem` (for example to control `length` directly) can call this
  without going through `KikiMenuBarController`.
- `KikiMenuBarController`: high-level controller that owns the `NSStatusItem`,
  installs an image/tooltip, and refreshes the menu via the items provider.
- `KikiMenuBarPopoverController`: same `NSStatusItem` lifecycle but uses
  `NSPopover` to host SwiftUI content. Hosts own popover content; Kiki owns
  the AppKit bridge. Pass `contextMenuItems` to show that menu on right-click
  and control-click; left-click still toggles the popover.
  `updateButtonImage(_:)` accepts a host-supplied `NSImage` (including a custom
  asset-catalog symbol), marks it as a template, and displays only the image.
  The host supplies its accessibility description on the image before calling.
- `KikiMenuBarDropConfiguration`: optional drag-and-drop behavior for a popover
  button. The host declares accepted pasteboard types, handles the pasteboard,
  and may observe supported drag entry and exit.

### Popover button drops

Only `KikiMenuBarPopoverController` accepts this configuration. The existing
initializer remains source-compatible; pass `dropConfiguration:` to its new
overload or install/remove a handler later with `setDropHandler(_:)`.

```swift
let dropConfiguration = KikiMenuBarDropConfiguration(
    acceptedTypes: [.string, .URL, .fileURL, NSPasteboard.PasteboardType("public.png")],
    onDrop: { pasteboard in
        hostHandlesDrop(pasteboard)
    },
    onDragEntered: {
        hostUpdatesDropPreview(isActive: true)
    },
    onDragExited: {
        hostUpdatesDropPreview(isActive: false)
    }
)

let controller = KikiMenuBarPopoverController(
    title: appName,
    systemImageName: "clipboard",
    popoverSize: CGSize(width: 320, height: 400),
    dropConfiguration: dropConfiguration
) {
    PopoverContent()
}
```

Kiki registers the declared types on the status item's window and installs a
small window delegate that implements `NSDraggingDestination`. This lets
AppKit's window hit testing route the drag without covering the status button;
the delegate only accepts drags while the pointer is inside that button's
bounds. Kiki waits one main-actor turn for the button's window to appear and
checks for window changes while drops are enabled. The proxy forwards non-drag
window delegate messages to the delegate that was already installed and
restores that delegate when drops are disabled or the controller is removed.

It accepts a drag when the pasteboard contains at least one declared type. The
status button uses its system highlight while an accepted drag is over it;
normal button hit testing, clicks, context menus, and the popover remain
available. On drop, Kiki passes the pasteboard to `onDrop` only when its types
still match and returns that closure's `Bool` as the drop result. The optional
`onDragEntered` and `onDragExited` callbacks are main-actor notifications for
accepted drag hover; dropping clears the highlight without reporting a drag
exit. Calling `setDropHandler(nil)` unregisters the window's dragged types and
restores its prior delegate.

The handler decides what the dropped data means and how to process it. Kiki
does not parse pasteboard contents or add visible strings. Any product feedback
and its localization remain the host app's responsibility. The button's
existing accessibility description is unchanged.

## When To Use Each

- Standard menu bar app with a popup menu: `KikiMenuBarController`.
- Menu bar app with a SwiftUI popover: `KikiMenuBarPopoverController`.
- Specialized status item (custom `length`, dual items, hand-rolled click
  routing, accessibility identifier): construct your own `NSStatusItem`, then
  set `statusItem.menu = KikiMenuBuilder.menu(from: items, title: title)`
  inside the click handler. This is the path Hidden Dot uses.

## Style Rules

- Lock/unlock-style modes should prefer one stable symbol and
  `updateButtonState(isActive:)`. Use `updateButtonTint(_:)` only when the
  active state needs more contrast than the system tint provides.
- Menu item actions stay closures, not selectors, so the host does not need
  Objective-C trampolines.
- `Settings...` and `Quit ...` titles come from `KikiMenuItem.settings` and
  `KikiMenuItem.quit(appName:)`; do not hand-author them so the standard
  shortcuts stay attached.

## Removed in 0.6.0

- `KikiMenuItem.action(title:keyEquivalent:modifierMask:isEnabled:action:)`
  static helper. Use
  `.action(title:shortcut:isEnabled:action:)` with `KikiMenuShortcut`.
