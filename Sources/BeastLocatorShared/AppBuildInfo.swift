import Foundation

public enum AppBuildInfo {
    public static func displayedVersion(from bundle: Bundle) -> String {
        bundle.object(forInfoDictionaryKey: "BeastLocatorVersionLabel") as? String ?? AppConstants.displayedVersion
    }

    public static func revisionID(from bundle: Bundle) -> String {
        bundle.object(forInfoDictionaryKey: "BeastLocatorRevisionID") as? String ?? AppConstants.revisionID
    }

    public static func buildNumber(from bundle: Bundle) -> String {
        bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? AppConstants.buildNumber
    }
}
