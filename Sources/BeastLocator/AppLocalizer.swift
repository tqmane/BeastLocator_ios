import Foundation
import BeastLocatorShared

final class AppLocalizer {
    private let store: SharedStore
    private let bundle: Bundle

    init(store: SharedStore = .shared, bundle: Bundle = AppResources.bundle) {
        self.store = store
        self.bundle = bundle
    }

    var language: SupportedLanguage {
        SupportedLanguage.resolve(
            allowNonJapanese: store.nonJapaneseLanguageEnabled,
            preferredLanguages: Locale.preferredLanguages
        )
    }

    var locale: Locale {
        switch language {
        case .japanese:
            return Locale(identifier: "ja_JP")
        case .english:
            return Locale(identifier: "en_US")
        case .simplifiedChinese:
            return Locale(identifier: "zh_CN")
        }
    }

    func text(_ key: String) -> String {
        bundleForLanguage.localizedString(forKey: key, value: nil, table: "Localizable")
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: locale, arguments: arguments)
    }

    private var bundleForLanguage: Bundle {
        guard let path = bundle.path(forResource: language.rawValue, ofType: "lproj"),
              let localized = Bundle(path: path) else {
            return bundle
        }
        return localized
    }
}
