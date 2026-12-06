import Foundation
import Testing

struct PackageBoundaryTests {
    private var packageRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    private func swiftSourceFiles() throws -> [URL] {
        let sourcesURL = packageRoot.appendingPathComponent("Sources")
        let enumerator = FileManager.default.enumerator(
            at: sourcesURL,
            includingPropertiesForKeys: nil
        )
        var files: [URL] = []
        while let url = enumerator?.nextObject() as? URL {
            if url.pathExtension == "swift" {
                files.append(url)
            }
        }
        return files.sorted { $0.path < $1.path }
    }

    @Test("Package.swift has zero third-party dependencies and keeps KikiCore internal")
    func packageManifestInvariants() throws {
        let manifest = try String(
            contentsOf: packageRoot.appendingPathComponent("Package.swift"),
            encoding: .utf8
        )
        #expect(!manifest.contains(".package("), "Kiki_mackit must remain free of external package dependencies")
        #expect(
            !manifest.contains(".library(name: \"KikiCore\""),
            "KikiCore must never be exposed as a public library product"
        )
    }

    @Test("Sources contain no NSLocalizedString calls or forbidden SDK imports")
    func sourceImportAndLocalizationInvariants() throws {
        let forbiddenImports = ["import RevenueCat", "import PostHog", "import KikiCommerce"]
        for file in try swiftSourceFiles() {
            let content = try String(contentsOf: file, encoding: .utf8)
            let rel = file.path.replacingOccurrences(of: packageRoot.path + "/", with: "")
            #expect(!content.contains("NSLocalizedString"), "\(rel) must not use NSLocalizedString")
            for forbidden in forbiddenImports {
                #expect(!content.contains(forbidden), "\(rel) must not contain '\(forbidden)'")
            }
        }
    }

    @Test("Private Selector(( usage is restricted to the allowlisted Settings fallback")
    func privateSelectorAllowlist() throws {
        let allowlist: Set<String> = [
            "Sources/KikiSettings/KikiSettingsWindow.swift"
        ]
        var unexpected: [String] = []
        for file in try swiftSourceFiles() {
            let content = try String(contentsOf: file, encoding: .utf8)
            let rel = file.path.replacingOccurrences(of: packageRoot.path + "/", with: "")
            if content.contains("Selector((") && !allowlist.contains(rel) {
                unexpected.append(rel)
            }
        }
        #expect(unexpected.isEmpty, "Unexpected Selector(( private API usage in: \(unexpected.joined(separator: ", "))")
    }
}
