import AppKit
import SwiftUI

@MainActor
private enum KikiApplicationRowCache {
    struct Entry {
        let displayName: String
        let icon: NSImage?
    }

    private static var entries: [String: Entry] = [:]

    static func entry(for bundleID: String) -> Entry {
        if let cached = entries[bundleID] {
            return cached
        }
        let resolved: Entry
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            resolved = Entry(
                displayName: FileManager.default.displayName(atPath: url.path),
                icon: NSWorkspace.shared.icon(forFile: url.path)
            )
        } else {
            resolved = Entry(displayName: bundleID, icon: nil)
        }
        entries[bundleID] = resolved
        return resolved
    }
}

public struct KikiSettingsApplicationRow: View {
    private let bundleID: String
    private let removeAction: (String) -> Void

    public init(bundleID: String, removeAction: @escaping (String) -> Void) {
        self.bundleID = bundleID
        self.removeAction = removeAction
    }

    public var body: some View {
        let resolved = KikiApplicationRowCache.entry(for: bundleID)
        HStack(spacing: KikiSettingsSpacing.sm) {
            if let nsImage = resolved.icon {
                Image(nsImage: nsImage)
                    .resizable()
                    .frame(width: 16, height: 16)
            } else {
                Image(systemName: "app")
                    .frame(width: 16, height: 16)
                    .foregroundStyle(.secondary)
            }

            Text(resolved.displayName)
                .font(.caption)
                .lineLimit(1)
                .help(bundleID)

            Spacer(minLength: 0)

            Button {
                removeAction(bundleID)
            } label: {
                Image(systemName: "trash")
            }
            .buttonStyle(.borderless)
            .help("Remove \(resolved.displayName)")
            .accessibilityLabel("Remove \(resolved.displayName)")
        }
    }
}

public struct KikiSettingsApplicationPicker<Applications: RandomAccessCollection>: View where Applications.Element == NSRunningApplication {
    private let applications: Applications
    @Binding private var selection: String?
    private let isDisabled: Bool
    private let addAction: (String) -> Void

    public init(
        applications: Applications,
        selection: Binding<String?>,
        isDisabled: Bool,
        addAction: @escaping (String) -> Void
    ) {
        self.applications = applications
        self._selection = selection
        self.isDisabled = isDisabled
        self.addAction = addAction
    }

    public var body: some View {
        HStack {
            Picker(selection: $selection) {
                Text(String(localized: "Select an app…", bundle: .main, comment: "Placeholder in an app-picker before the user selects an app.")).tag(String?.none)
                ForEach(pickerApplications) { application in
                    Text(application.displayName)
                        .tag(Optional(application.bundleID))
                }
            } label: {
                EmptyView()
            }
            .labelsHidden()
            .disabled(isDisabled)

            Button("Add") {
                guard let selection else {
                    return
                }

                addAction(selection)
                self.selection = nil
            }
            .disabled(selection == nil || isDisabled)
        }
    }

    private var pickerApplications: [KikiApplicationPickerItem] {
        var seenBundleIDs = Set<String>()
        return applications.compactMap { application -> KikiApplicationPickerItem? in
            guard let bundleID = application.bundleIdentifier else {
                return nil
            }

            guard seenBundleIDs.insert(bundleID).inserted else {
                return nil
            }

            return KikiApplicationPickerItem(
                bundleID: bundleID,
                displayName: application.localizedName ?? bundleID
            )
        }
    }
}

private struct KikiApplicationPickerItem: Identifiable {
    let bundleID: String
    let displayName: String

    var id: String {
        bundleID
    }
}
