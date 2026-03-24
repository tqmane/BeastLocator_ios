import Foundation
import CoreFoundation

public enum AppRuntime {
    public static let appGroupInfoKey = "BeastLocatorAppGroupID"

    public static let bundle: Bundle = {
        let resolved = Bundle(for: BundleProbe.self)
        return normalizedURL(for: resolved) == normalizedURL(for: .main) ? .main : resolved
    }()

    public static var isHostedByAnotherApp: Bool {
        normalizedURL(for: bundle) != normalizedURL(for: .main)
    }

    public static var configuredAppGroupID: String {
        stringValue(forKey: appGroupInfoKey, bundles: [bundle, .main]) ?? AppConstants.defaultAppGroupID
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
        for key in forwardedInfoKeys {
            guard !hasNonEmptyValue(mutableInfoDictionary[key]) else { continue }
            if let value = bundle.object(forInfoDictionaryKey: key) {
                mutableInfoDictionary[key] = value
            }
        }
    }

    private static let forwardedInfoKeys = [
        "BeastLocatorAppGroupID",
        "BeastLocatorVersionLabel",
        "BeastLocatorRevisionID",
        "CFBundleDisplayName",
        "CFBundleName",
        "CFBundleShortVersionString",
        "CFBundleVersion",
        "NSLocationWhenInUseUsageDescription",
        "NSLocationAlwaysAndWhenInUseUsageDescription",
        "NSLocationAlwaysUsageDescription",
        "NSMotionUsageDescription",
        "NSSupportsLiveActivities",
    ]

    private static func hostBundleHasUsageDescription(_ key: String) -> Bool {
        hasNonEmptyValue(Bundle.main.object(forInfoDictionaryKey: key))
    }

    private static func stringValue(forKey key: String, bundles: [Bundle]) -> String? {
        for bundle in bundles {
            guard let value = bundle.object(forInfoDictionaryKey: key) as? String else { continue }
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                return trimmed
            }
        }
        return nil
    }

    private static func hasNonEmptyValue(_ value: Any?) -> Bool {
        switch value {
        case let string as String:
            return !string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case nil:
            return false
        default:
            return true
        }
    }

    private static func normalizedURL(for bundle: Bundle) -> URL {
        bundle.bundleURL.standardizedFileURL.resolvingSymlinksInPath()
    }
}

private final class BundleProbe: NSObject {}
