import Foundation

public enum AppVariantConfig {
#if NONJAILBREAK
    public static let variant = "nonjailbreak"
    public static let appGroupID: String? = nil
    public static let supportsWidgets = false
    public static let supportsLiveActivities = false
#else
    public static let variant = "trollstore"
    public static let appGroupID: String? = "group.jp.linkserver.beastlocatorios"
    public static let supportsWidgets = true
    public static let supportsLiveActivities = true
#endif
    public static let bundleIdentifier = "jp.linkserver.beastlocatorios"
    public static let displayName = "BeastLocator"
    public static let bundleName = "BeastLocator"
    public static let shortVersion = "0.9.5"
    public static let buildNumber = "202603281"
    public static let versionLabel = "0.9.5-Beta"
    public static let revisionID = "260328_000001"
    public static let locationWhenInUseUsageDescription = "目的地の方角と距離を表示するために現在地が必要です。"
    public static let locationAlwaysAndWhenInUseUsageDescription = "ウィジェット更新と到達通知を正しく動かすため、バックグラウンド位置情報を使用します。"
    public static let locationAlwaysUsageDescription = "ウィジェット更新と到達通知を正しく動かすため、バックグラウンド位置情報を使用します。"
    public static let motionUsageDescription = "端末の向きを使って目的地の方角を正確に表示します。"
    public static let backgroundModes = ["location", "audio"]
    public static let supportedInterfaceOrientations = ["UIInterfaceOrientationPortrait"]
}
