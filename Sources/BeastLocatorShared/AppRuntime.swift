import Foundation
import CoreFoundation

public enum AppRuntime {
    public static let appGroupInfoKey = "BeastLocatorAppGroupID"
    public static let widgetSupportInfoKey = "BeastLocatorSupportsWidgets"

    public static let bundle: Bundle = {
        let resolved = Bundle(for: BundleProbe.self)
        return normalizedURL(for: resolved) == normalizedURL(for: .main) ? .main : resolved
    }()

    public static var isHostedByAnotherApp: Bool {
        normalizedURL(for: bundle) != normalizedURL(for: .main)
    }

    public static var configuredAppGroupID: String? {
        stringValue(forKey: appGroupInfoKey, bundles: [bundle, .main])
    }

    public static var supportsWidgets: Bool {
        boolValue(forKey: widgetSupportInfoKey, bundles: [bundle, .main])
        ?? (configuredAppGroupID != nil)
    }

    public static var supportsLiveActivities: Bool {
        boolValue(forKey: "NSSupportsLiveActivities", bundles: [bundle, .main]) ?? false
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
        "BeastLocatorSupportsWidgets",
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

    private static func boolValue(forKey key: String, bundles: [Bundle]) -> Bool? {
        for bundle in bundles {
            guard let value = bundle.object(forInfoDictionaryKey: key) else { continue }
            switch value {
            case let bool as Bool:
                return bool
            case let number as NSNumber:
                return number.boolValue
            case let string as String:
                let normalized = string.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                if ["1", "true", "yes"].contains(normalized) {
                    return true
                }
                if ["0", "false", "no"].contains(normalized) {
                    return false
                }
            default:
                continue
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
