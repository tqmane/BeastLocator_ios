import Foundation

public final class SharedStore: @unchecked Sendable {
    public static let shared = SharedStore()

    public let defaults: UserDefaults

    public init(defaults: UserDefaults? = nil) {
        self.defaults = defaults ?? SharedStore.makeDefaults() ?? .standard
    }

    public var radiusKilometers: Double {
        get { defaults.object(forKey: Keys.radiusKilometers) as? Double ?? 5 }
        set { defaults.set(newValue, forKey: Keys.radiusKilometers) }
    }

    public var destinationAnswered: Bool {
        get { defaults.bool(forKey: Keys.destinationAnswered) }
        set {
            defaults.set(newValue, forKey: Keys.destinationAnswered)
            clearLiveUpdateAnchorDistanceMeters()
            if !newValue {
                defaults.removeObject(forKey: Keys.arrivalDestinationName)
            }
        }
    }

    public var arrivalRearmRequired: Bool {
        get { defaults.bool(forKey: Keys.arrivalRearmRequired) }
        set { defaults.set(newValue, forKey: Keys.arrivalRearmRequired) }
    }

    public var arrivalDestinationName: String? {
        get { defaults.string(forKey: Keys.arrivalDestinationName) }
        set { defaults.set(newValue, forKey: Keys.arrivalDestinationName) }
    }

    public var lastKnownLocation: DestinationCoordinate? {
        get {
            guard let lat = defaults.object(forKey: Keys.lastLatitude) as? Double,
                  let lng = defaults.object(forKey: Keys.lastLongitude) as? Double else {
                return nil
            }
            return DestinationCoordinate(lat: lat, lng: lng)
        }
        set {
            if let newValue {
                defaults.set(newValue.lat, forKey: Keys.lastLatitude)
                defaults.set(newValue.lng, forKey: Keys.lastLongitude)
            } else {
                defaults.removeObject(forKey: Keys.lastLatitude)
                defaults.removeObject(forKey: Keys.lastLongitude)
            }
        }
    }

    public var lastKnownHeading: Double? {
        get { defaults.object(forKey: Keys.lastHeading) as? Double }
        set {
            if let newValue {
                defaults.set(newValue, forKey: Keys.lastHeading)
            } else {
                defaults.removeObject(forKey: Keys.lastHeading)
            }
        }
    }

    public var liveUpdateEnabled: Bool {
        get { defaults.object(forKey: Keys.liveUpdateEnabled) as? Bool ?? true }
        set {
            defaults.set(newValue, forKey: Keys.liveUpdateEnabled)
            if !newValue {
                clearLiveUpdateAnchorDistanceMeters()
            }
        }
    }

    public var liveUpdateStartDistanceMeters: Int {
        get {
            let raw = defaults.object(forKey: Keys.liveUpdateStartDistanceMeters) as? Int ?? AppConstants.defaultLiveUpdateStartDistanceMeters
            return raw.clamped(to: AppConstants.minimumLiveUpdateStartDistanceMeters...AppConstants.maximumMeterSetting)
        }
        set {
            defaults.set(newValue.clamped(to: AppConstants.minimumLiveUpdateStartDistanceMeters...AppConstants.maximumMeterSetting), forKey: Keys.liveUpdateStartDistanceMeters)
        }
    }

    public var liveUpdateAnchorDistanceMeters: Double? {
        get { defaults.object(forKey: Keys.liveUpdateAnchorDistanceMeters) as? Double }
        set {
            if let newValue {
                defaults.set(max(newValue, 0), forKey: Keys.liveUpdateAnchorDistanceMeters)
            } else {
                defaults.removeObject(forKey: Keys.liveUpdateAnchorDistanceMeters)
            }
        }
    }

    public var arrivalNotificationEnabled: Bool {
        get { defaults.object(forKey: Keys.arrivalNotificationEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.arrivalNotificationEnabled) }
    }

    public var backgroundLocationUpdateEnabled: Bool {
        get { defaults.object(forKey: Keys.backgroundLocationUpdateEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.backgroundLocationUpdateEnabled) }
    }

    public var widgetBearingMode: WidgetBearingMode {
        get { WidgetBearingMode(rawValue: defaults.string(forKey: Keys.widgetBearingMode) ?? "absolute") ?? .absolute }
        set { defaults.set(newValue.rawValue, forKey: Keys.widgetBearingMode) }
    }

    public var compassSensorMode: CompassSensorMode {
        get { CompassSensorMode(rawValue: defaults.string(forKey: Keys.compassSensorMode) ?? CompassSensorMode.rotationVector.rawValue) ?? .rotationVector }
        set { defaults.set(newValue.rawValue, forKey: Keys.compassSensorMode) }
    }

    public var compassSmoothingEnabled: Bool {
        get { defaults.object(forKey: Keys.compassSmoothingEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.compassSmoothingEnabled) }
    }

    public var landOnlyDestinationEnabled: Bool {
        get { defaults.bool(forKey: Keys.landOnlyDestinationEnabled) }
        set { defaults.set(newValue, forKey: Keys.landOnlyDestinationEnabled) }
    }

    public var distanceMaskButtonVisible: Bool {
        get { defaults.object(forKey: Keys.distanceMaskButtonVisible) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.distanceMaskButtonVisible) }
    }

    public var manualDistanceMaskEnabled: Bool {
        get { defaults.bool(forKey: Keys.manualDistanceMaskEnabled) }
        set { defaults.set(newValue, forKey: Keys.manualDistanceMaskEnabled) }
    }

    public var screenshotWarningEnabled: Bool {
        get { defaults.object(forKey: Keys.screenshotWarningEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.screenshotWarningEnabled) }
    }

    public var arrivalSoundEnabled: Bool {
        get { defaults.bool(forKey: Keys.arrivalSoundEnabled) }
        set { defaults.set(newValue, forKey: Keys.arrivalSoundEnabled) }
    }

    public var distance114514SoundEnabled: Bool {
        get { defaults.bool(forKey: Keys.distance114514SoundEnabled) }
        set { defaults.set(newValue, forKey: Keys.distance114514SoundEnabled) }
    }

    public var distanceIntervalSoundEnabled: Bool {
        get { defaults.bool(forKey: Keys.distanceIntervalSoundEnabled) }
        set { defaults.set(newValue, forKey: Keys.distanceIntervalSoundEnabled) }
    }

    public var distanceIntervalSoundMeters: Int {
        get {
            let raw = defaults.object(forKey: Keys.distanceIntervalSoundMeters) as? Int ?? AppConstants.defaultDistanceIntervalMeters
            return raw.clamped(to: AppConstants.minimumDistanceIntervalSoundMeters...AppConstants.maximumMeterSetting)
        }
        set {
            defaults.set(newValue.clamped(to: AppConstants.minimumDistanceIntervalSoundMeters...AppConstants.maximumMeterSetting), forKey: Keys.distanceIntervalSoundMeters)
        }
    }

    public var debugMenuVisible: Bool {
        get { defaults.bool(forKey: Keys.debugMenuVisible) }
        set { defaults.set(newValue, forKey: Keys.debugMenuVisible) }
    }

    public var stableDebugMenuUnlockEnabled: Bool {
        get { defaults.bool(forKey: Keys.stableDebugMenuUnlockEnabled) }
        set { defaults.set(newValue, forKey: Keys.stableDebugMenuUnlockEnabled) }
    }

    public var nonJapaneseLanguageEnabled: Bool {
        get { defaults.object(forKey: Keys.nonJapaneseLanguageEnabled) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Keys.nonJapaneseLanguageEnabled) }
    }

    public var backgroundPermissionGuideShown: Bool {
        get { defaults.bool(forKey: Keys.backgroundPermissionGuideShown) }
        set { defaults.set(newValue, forKey: Keys.backgroundPermissionGuideShown) }
    }

    public var welcomeCompleted: Bool {
        get { defaults.bool(forKey: Keys.welcomeCompleted) }
        set { defaults.set(newValue, forKey: Keys.welcomeCompleted) }
    }

    public var debugDistanceOverrideEnabled: Bool {
        get { defaults.bool(forKey: Keys.debugDistanceOverrideEnabled) }
        set { defaults.set(newValue, forKey: Keys.debugDistanceOverrideEnabled) }
    }

    public var debugDestinationOverrideEnabled: Bool {
        get { defaults.bool(forKey: Keys.debugDestinationOverrideEnabled) }
        set { defaults.set(newValue, forKey: Keys.debugDestinationOverrideEnabled) }
    }

    public var currentDestination: DestinationCoordinate {
        if debugDestinationOverrideEnabled,
           let lat = defaults.object(forKey: Keys.debugDestinationOverrideLatitude) as? Double,
           let lng = defaults.object(forKey: Keys.debugDestinationOverrideLongitude) as? Double {
            return DestinationCoordinate(lat: lat, lng: lng)
        }
        return AppConstants.defaultDestination
    }

    public var backgroundLocationUpdateForcedBySound: Bool {
        arrivalSoundEnabled || distance114514SoundEnabled || distanceIntervalSoundEnabled
    }

    public var backgroundLocationUpdateActive: Bool {
        backgroundLocationUpdateEnabled || backgroundLocationUpdateForcedBySound
    }

    public func setDebugDestinationOverride(_ destination: DestinationCoordinate) {
        defaults.set(destination.lat, forKey: Keys.debugDestinationOverrideLatitude)
        defaults.set(destination.lng, forKey: Keys.debugDestinationOverrideLongitude)
        defaults.set(true, forKey: Keys.debugDestinationOverrideEnabled)
        defaults.set(false, forKey: Keys.destinationAnswered)
        defaults.set(false, forKey: Keys.arrivalRearmRequired)
        defaults.removeObject(forKey: Keys.liveUpdateAnchorDistanceMeters)
        defaults.removeObject(forKey: Keys.arrivalDestinationName)
    }

    public func clearDebugDestinationOverride() {
        defaults.removeObject(forKey: Keys.debugDestinationOverrideLatitude)
        defaults.removeObject(forKey: Keys.debugDestinationOverrideLongitude)
        defaults.set(false, forKey: Keys.debugDestinationOverrideEnabled)
        defaults.removeObject(forKey: Keys.destinationAnswered)
        defaults.set(false, forKey: Keys.arrivalRearmRequired)
        defaults.removeObject(forKey: Keys.liveUpdateAnchorDistanceMeters)
        defaults.removeObject(forKey: Keys.arrivalDestinationName)
    }

    public func setLastKnownLocationFromSystem(_ location: DestinationCoordinate) -> Bool {
        guard !debugDistanceOverrideEnabled else { return false }
        lastKnownLocation = location
        return true
    }

    public func setDebugDistanceOverrideLocation(_ location: DestinationCoordinate) {
        lastKnownLocation = location
        defaults.set(true, forKey: Keys.debugDistanceOverrideEnabled)
    }

    public func clearDebugDistanceOverride() {
        lastKnownLocation = nil
        lastKnownHeading = nil
        defaults.set(false, forKey: Keys.debugDistanceOverrideEnabled)
    }

    public func clearLiveUpdateAnchorDistanceMeters() {
        defaults.removeObject(forKey: Keys.liveUpdateAnchorDistanceMeters)
    }

    public func makeWidgetSnapshot() -> WidgetSnapshot {
        WidgetSnapshot(
            destination: currentDestination,
            currentLocation: lastKnownLocation,
            destinationAnswered: destinationAnswered,
            arrivalDestinationName: arrivalDestinationName,
            lastKnownHeading: lastKnownHeading,
            widgetBearingMode: widgetBearingMode,
            allowNonJapaneseLanguage: nonJapaneseLanguageEnabled
        )
    }

    enum Keys {
        static let radiusKilometers = "radius_km"
        static let debugDestinationOverrideEnabled = "debug_dest_override_enabled"
        static let debugDestinationOverrideLatitude = "debug_dest_override_lat"
        static let debugDestinationOverrideLongitude = "debug_dest_override_lng"
        static let destinationAnswered = "dest_answered"
        static let arrivalRearmRequired = "arrival_rearm_required"
        static let lastLatitude = "last_lat"
        static let lastLongitude = "last_lng"
        static let lastHeading = "last_heading"
        static let debugDistanceOverrideEnabled = "debug_distance_override_enabled"
        static let liveUpdateEnabled = "live_update_enabled"
        static let liveUpdateStartDistanceMeters = "live_update_start_distance_meters"
        static let liveUpdateAnchorDistanceMeters = "live_update_anchor_distance_meters"
        static let arrivalNotificationEnabled = "arrival_notification_enabled"
        static let backgroundLocationUpdateEnabled = "widget_background_update_enabled"
        static let widgetBearingMode = "widget_bearing_mode"
        static let compassSensorMode = "compass_sensor_mode"
        static let compassSmoothingEnabled = "compass_smoothing_enabled"
        static let landOnlyDestinationEnabled = "land_only_destination_enabled"
        static let distanceMaskButtonVisible = "distance_mask_button_visible"
        static let manualDistanceMaskEnabled = "manual_distance_mask_enabled"
        static let screenshotWarningEnabled = "screenshot_warning_enabled"
        static let arrivalSoundEnabled = "arrival_sound_enabled"
        static let distance114514SoundEnabled = "distance_114514_sound_enabled"
        static let distanceIntervalSoundEnabled = "distance_interval_sound_enabled"
        static let distanceIntervalSoundMeters = "distance_interval_sound_meters"
        static let debugMenuVisible = "debug_menu_visible"
        static let stableDebugMenuUnlockEnabled = "stable_debug_menu_unlock_enabled"
        static let nonJapaneseLanguageEnabled = "non_japanese_language_enabled"
        static let backgroundPermissionGuideShown = "background_permission_guide_shown"
        static let welcomeCompleted = "welcome_completed"
        static let arrivalDestinationName = "arrival_destination_name"
    }

    private static func makeDefaults() -> UserDefaults? {
        guard let appGroupID = AppConstants.appGroupID else { return nil }
        return UserDefaults(suiteName: appGroupID)
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}
