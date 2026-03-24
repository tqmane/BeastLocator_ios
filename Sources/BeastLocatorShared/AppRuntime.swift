import Foundation
import CoreFoundation

public enum AppRuntime {
    public static let appGroupInfoKey = "BeastLocatorAppGroupID"
    public static let widgetSupportInfoKey = "BeastLocatorSupportsWidgets"
    public static let isHostedByAnotherApp = detectHostedMainBundle()

    public static var configuredAppGroupID: String? {
        normalizedString(AppVariantConfig.appGroupID)
    }

    public static var supportsWidgets: Bool {
        AppVariantConfig.supportsWidgets
    }

    public static var supportsLiveActivities: Bool {
        AppVariantConfig.supportsLiveActivities
    }

    public static var supportsBackgroundLocation: Bool {
        hostBackgroundModes.contains("location")
    }

    public static var canRequestLocationAuthorization: Bool {
        hostBundleHasUsageDescription("NSLocationWhenInUseUsageDescription")
        || hostBundleHasUsageDescription("NSLocationAlwaysAndWhenInUseUsageDescription")
        || hostBundleHasUsageDescription("NSLocationAlwaysUsageDescription")
    }

    public static var canUseMotionServices: Bool {
        hostBundleHasUsageDescription("NSMotionUsageDescription")
    }

    public static func prepareHostedLaunchIfNeeded() {
        guard isHostedByAnotherApp,
              let infoDictionary = CFBundleGetInfoDictionary(CFBundleGetMainBundle()) else {
            return
        }

        let mutableInfoDictionary = unsafeBitCast(infoDictionary, to: NSMutableDictionary.self)
        for (key, value) in forwardedInfoValues() {
            // Keep existing host values when they already exist so hosted launches
            // do not clobber container-specific settings or implicitly enable
            // host capabilities such as background modes.
            guard !hasNonEmptyValue(mutableInfoDictionary[key]) else { continue }
            mutableInfoDictionary[key] = value
        }
    }

    private static func forwardedInfoValues() -> [String: Any] {
        var values: [String: Any] = [
            appGroupInfoKey: AppVariantConfig.appGroupID ?? "",
            widgetSupportInfoKey: AppVariantConfig.supportsWidgets,
            "BeastLocatorVersionLabel": AppVariantConfig.versionLabel,
            "BeastLocatorRevisionID": AppVariantConfig.revisionID,
            "CFBundleDisplayName": AppVariantConfig.displayName,
            "CFBundleName": AppVariantConfig.bundleName,
            "CFBundleShortVersionString": AppVariantConfig.shortVersion,
            "CFBundleVersion": AppVariantConfig.buildNumber,
            "NSLocationWhenInUseUsageDescription": AppVariantConfig.locationWhenInUseUsageDescription,
            "NSLocationAlwaysAndWhenInUseUsageDescription": AppVariantConfig.locationAlwaysAndWhenInUseUsageDescription,
            "NSLocationAlwaysUsageDescription": AppVariantConfig.locationAlwaysUsageDescription,
            "NSMotionUsageDescription": AppVariantConfig.motionUsageDescription,
            "NSSupportsLiveActivities": AppVariantConfig.supportsLiveActivities,
        ]
        if !AppVariantConfig.supportedInterfaceOrientations.isEmpty {
            values["UISupportedInterfaceOrientations"] = AppVariantConfig.supportedInterfaceOrientations
        }
        return values
    }

    private static var hostBackgroundModes: Set<String> {
        Set(arrayValue(forKey: "UIBackgroundModes", bundle: .main).map { $0.lowercased() })
    }

    private static func detectHostedMainBundle() -> Bool {
        let mainBundle = Bundle.main
        if hasNonEmptyValue(mainBundle.object(forInfoDictionaryKey: "BeastLocatorVersionLabel")) {
            return false
        }
        if normalizedString(mainBundle.bundleIdentifier) == AppVariantConfig.bundleIdentifier {
            return false
        }
        return true
    }

    private static func hostBundleHasUsageDescription(_ key: String) -> Bool {
        hasNonEmptyValue(Bundle.main.object(forInfoDictionaryKey: key))
    }

    private static func arrayValue(forKey key: String, bundle: Bundle) -> [String] {
        normalizedStringArray(bundle.object(forInfoDictionaryKey: key)) ?? []
    }

    private static func normalizedString(_ value: Any?) -> String? {
        guard let string = value as? String else { return nil }
        let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    private static func normalizedStringArray(_ value: Any?) -> [String]? {
        guard let values = value as? [Any] else { return nil }
        let normalized = values
            .compactMap { $0 as? String }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        return normalized
    }

    private static func hasNonEmptyValue(_ value: Any?) -> Bool {
        switch value {
        case let string as String:
            return !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case let array as [Any]:
            return !array.isEmpty
        case nil:
            return false
        default:
            return true
        }
    }
}
