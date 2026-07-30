import Foundation
import CoreLocation
#if canImport(ActivityKit)
@preconcurrency import ActivityKit
#endif

public struct DestinationCoordinate: Codable, Equatable, Hashable, Sendable {
    public var lat: Double
    public var lng: Double

    public init(lat: Double, lng: Double) {
        self.lat = lat
        self.lng = lng
    }

    public var location: CLLocation {
        CLLocation(latitude: lat, longitude: lng)
    }
}

public enum WidgetBearingMode: String, CaseIterable, Codable, Sendable {
    case absolute
    case relative
}

public enum CompassSensorMode: String, CaseIterable, Codable, Sendable {
    case rotationVector = "rotation_vector"
    case legacyOrientation = "legacy_orientation"
}

public enum SupportedLanguage: String, CaseIterable, Sendable {
    case japanese = "ja"
    case english = "en"
    case simplifiedChinese = "zh-Hans"

    public static func resolve(allowNonJapanese: Bool, preferredLanguages: [String]) -> SupportedLanguage {
        guard allowNonJapanese else { return .japanese }
        let normalized = preferredLanguages.first?.lowercased() ?? "ja"
        if normalized.hasPrefix("zh") {
            return .simplifiedChinese
        }
        if normalized.hasPrefix("en") {
            return .english
        }
        return .japanese
    }
}

public struct WidgetSnapshot: Codable, Sendable {
    public var destination: DestinationCoordinate
    public var currentLocation: DestinationCoordinate?
    public var destinationAnswered: Bool
    public var arrivalDestinationName: String?
    public var lastKnownHeading: Double?
    public var widgetBearingMode: WidgetBearingMode
    public var allowNonJapaneseLanguage: Bool

    public init(
        destination: DestinationCoordinate,
        currentLocation: DestinationCoordinate?,
        destinationAnswered: Bool,
        arrivalDestinationName: String?,
        lastKnownHeading: Double?,
        widgetBearingMode: WidgetBearingMode,
        allowNonJapaneseLanguage: Bool
    ) {
        self.destination = destination
        self.currentLocation = currentLocation
        self.destinationAnswered = destinationAnswered
        self.arrivalDestinationName = arrivalDestinationName
        self.lastKnownHeading = lastKnownHeading
        self.widgetBearingMode = widgetBearingMode
        self.allowNonJapaneseLanguage = allowNonJapaneseLanguage
    }
}

#if canImport(ActivityKit)
@available(iOS 16.1, *)
public struct ApproachProgressAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var remainingMeters: Double
        public var progressPercent: Int
        public var destinationAnswered: Bool

        public init(remainingMeters: Double, progressPercent: Int, destinationAnswered: Bool) {
            self.remainingMeters = remainingMeters
            self.progressPercent = progressPercent
            self.destinationAnswered = destinationAnswered
        }
    }

    public var destinationLat: Double
    public var destinationLng: Double

    public init(destinationLat: Double, destinationLng: Double) {
        self.destinationLat = destinationLat
        self.destinationLng = destinationLng
    }
}
#endif
