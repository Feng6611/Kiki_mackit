import Foundation

package enum KikiLocalization {
    private static let missing = "__KikiLocalizationMissingValue__"
    private static let catalogs = NSCache<NSURL, Catalog>()

    /// Resolves each key independently so the host can override part of a catalog.
    package static func string(
        _ key: String,
        module: Bundle,
        host: Bundle = .main,
        preferredLanguages: [String] = Locale.preferredLanguages
    ) -> String {
        let value = String.LocalizationValue(key)
        if host.localizedString(forKey: key, value: missing, table: nil) != missing {
            return String(localized: value, bundle: host)
        }

        if module.localizedString(forKey: key, value: missing, table: nil) != missing {
            return String(localized: value, bundle: module)
        }

        // Xcode compiles catalogs into .lproj tables. The SwiftPM command line
        // copies the catalog verbatim, so read that same resource when needed.
        guard let url = module.url(forResource: "Localizable", withExtension: "xcstrings"),
              let catalog = catalog(at: url),
              let translations = catalog.strings[key]?.localizations else { return key }
        let matched = Bundle.preferredLocalizations(
            from: translations.keys.sorted(),
            forPreferences: preferredLanguages + [catalog.sourceLanguage]
        ).first
        return matched.flatMap { translations[$0]?.stringUnit.value } ?? key
    }

    private static func catalog(at url: URL) -> Catalog? {
        if let catalog = catalogs.object(forKey: url as NSURL) { return catalog }
        guard let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(Catalog.self, from: data) else { return nil }
        catalogs.setObject(catalog, forKey: url as NSURL)
        return catalog
    }

    private final class Catalog: Decodable {
        struct Entry: Decodable {
            struct Translation: Decodable {
                struct Unit: Decodable { let value: String }
                let stringUnit: Unit
            }
            let localizations: [String: Translation]
        }
        let sourceLanguage: String
        let strings: [String: Entry]
    }
}
