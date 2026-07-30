import Foundation
import CoreLocation

public enum AppConstants {
    public static let defaultDestination = DestinationCoordinate(lat: 35.665554, lng: 139.669717)
    public static let arrivalThresholdMeters: CLLocationDistance = 50
    public static let distanceMaskStepKilometers = 100
    public static let distance114514Meters: CLLocationDistance = 114_514
    public static let distanceMatchToleranceMeters: CLLocationDistance = 80
    public static let distance114514EnterThresholdMeters = distance114514Meters + distanceMatchToleranceMeters
    public static let defaultLiveUpdateStartDistanceMeters = 300
    public static let defaultDistanceIntervalMeters = 1000
    public static let minimumMeterSetting = 200
    public static let maximumMeterSetting = 5000
    /// Clockwise angle from the image's top edge to the raised fingertip.
    public static let pointerImageTipBearingDegrees = 35.3
    public static let defaultAppGroupID = "group.jp.linkserver.beastlocatorios"
    public static var appGroupID: String? { AppRuntime.configuredAppGroupID }
    public static let displayedVersion = AppVariantConfig.versionLabel
    public static let shortVersion = AppVariantConfig.shortVersion
    public static let buildNumber = AppVariantConfig.buildNumber
    public static let revisionID = AppVariantConfig.revisionID
    public static let widgetSmallKind = "BeastLocatorSmallWidget"
    public static let widgetMediumKind = "BeastLocatorMediumWidget"
}
