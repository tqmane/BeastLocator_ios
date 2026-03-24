import Foundation

public enum AppBuildInfo {
    public static func displayedVersion(from bundle: Bundle = .main) -> String {
        bundle.object(forInfoDictionaryKey: "BeastLocatorVersionLabel") as? String ?? AppVariantConfig.versionLabel
    }

    public static func revisionID(from bundle: Bundle = .main) -> String {
        bundle.object(forInfoDictionaryKey: "BeastLocatorRevisionID") as? String ?? AppVariantConfig.revisionID
    }

    public static func buildNumber(from bundle: Bundle = .main) -> String {
        bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? AppVariantConfig.buildNumber
    }
}
