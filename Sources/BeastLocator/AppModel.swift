import Foundation
import SwiftUI
import UIKit
import CoreLocation
import BeastLocatorShared

struct AppAlertState: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let primaryTitle: String
    let primaryAction: () -> Void
    let secondaryTitle: String?
    let secondaryAction: (() -> Void)?
}

@MainActor
final class AppModel: NSObject, ObservableObject, LocationCoordinatorDelegate {
    @Published var currentLocation: DestinationCoordinate?
    @Published var currentHeading: Double
    @Published var currentDestination: DestinationCoordinate
    @Published var destinationAnswered: Bool
    @Published var arrivalRearmRequired: Bool
    @Published var arrivalDestinationName: String?
    @Published var isWelcomePresented: Bool = false
    @Published var toastMessage: String?
    @Published var activeAlert: AppAlertState?
    @Published var arrivalNotificationEnabled: Bool
    @Published var liveUpdateEnabled: Bool
    @Published var liveUpdateStartDistanceMeters: Int
    @Published var distanceMaskButtonVisible: Bool
    @Published var manualDistanceMaskEnabled: Bool
    @Published var screenshotWarningEnabled: Bool
    @Published var backgroundLocationUpdateEnabled: Bool
    @Published var widgetBearingMode: WidgetBearingMode
    @Published var compassSensorMode: CompassSensorMode
    @Published var compassSmoothingEnabled: Bool
    @Published var arrivalSoundEnabled: Bool
    @Published var distance114514SoundEnabled: Bool
    @Published var distanceIntervalSoundEnabled: Bool
    @Published var distanceIntervalSoundMeters: Int
    @Published var debugMenuVisible: Bool
    @Published var stableDebugMenuUnlockEnabled: Bool
    @Published var nonJapaneseLanguageEnabled: Bool

    private let store: SharedStore
    private let localizer: AppLocalizer
    private let locationCoordinator: LocationCoordinator
    private let notificationCoordinator: NotificationCoordinator
    private let audioCoordinator: AudioCoordinator
    private let geocoder = CLGeocoder()

    private var hasLaunched = false
    private var sceneIsActive = false
    private var timeoutTask: DispatchWorkItem?
    private var locationTimedOut = false
    private var locationStartFailed = false
    private var previousDistanceMeters: Double?
    private var lastIntervalBucket: Int?
    private var distance114514SoundPlayed = false
    private var preciseGuideShown = false
    private var backgroundGuideShown = false
    private var stableBuildTapCount = 0
    private var lastWidgetReloadDate = Date.distantPast
    private var hasHeadingSample: Bool

    init(
        store: SharedStore = .shared,
        locationCoordinator: LocationCoordinator = LocationCoordinator(),
        notificationCoordinator: NotificationCoordinator = NotificationCoordinator(),
        audioCoordinator: AudioCoordinator = AudioCoordinator()
    ) {
        self.store = store
        self.localizer = AppLocalizer(store: store)
        self.locationCoordinator = locationCoordinator
        self.notificationCoordinator = notificationCoordinator
        self.audioCoordinator = audioCoordinator
        self.currentLocation = store.lastKnownLocation
        self.currentHeading = store.lastKnownHeading.flatMap { heading in
            guard heading.isFinite else { return nil }
            let normalized = GeoMath.normalizeTo360(heading)
            return normalized.isFinite ? normalized : nil
        } ?? 0
        self.currentDestination = store.currentDestination
        self.destinationAnswered = store.destinationAnswered
        self.arrivalRearmRequired = store.arrivalRearmRequired
        self.arrivalDestinationName = store.arrivalDestinationName
        self.arrivalNotificationEnabled = store.arrivalNotificationEnabled
        self.liveUpdateEnabled = store.liveUpdateEnabled
        self.liveUpdateStartDistanceMeters = store.liveUpdateStartDistanceMeters
        self.distanceMaskButtonVisible = store.distanceMaskButtonVisible
        self.manualDistanceMaskEnabled = store.manualDistanceMaskEnabled
        self.screenshotWarningEnabled = store.screenshotWarningEnabled
        self.backgroundLocationUpdateEnabled = store.backgroundLocationUpdateEnabled
        self.widgetBearingMode = store.widgetBearingMode
        self.compassSensorMode = store.compassSensorMode
        self.compassSmoothingEnabled = store.compassSmoothingEnabled
        self.arrivalSoundEnabled = store.arrivalSoundEnabled
        self.distance114514SoundEnabled = store.distance114514SoundEnabled
        self.distanceIntervalSoundEnabled = store.distanceIntervalSoundEnabled
        self.distanceIntervalSoundMeters = store.distanceIntervalSoundMeters
        self.debugMenuVisible = store.debugMenuVisible
        self.stableDebugMenuUnlockEnabled = store.stableDebugMenuUnlockEnabled
        self.nonJapaneseLanguageEnabled = store.nonJapaneseLanguageEnabled
        self.hasHeadingSample = store.lastKnownHeading?.isFinite == true
        super.init()
        self.locationCoordinator.delegate = self
    }

    func onLaunch(initialScenePhase: ScenePhase) {
        guard !hasLaunched else { return }
        hasLaunched = true
        sceneIsActive = initialScenePhase == .active
        registerScreenshotObserver()
        Task {
            await notificationCoordinator.requestAuthorization()
        }
        evaluatePermissionFlow()
        configureRuntime()
        resolveArrivalNameIfNeeded(notifyWhenResolved: false)
    }

    func handleScenePhase(_ phase: ScenePhase) {
        sceneIsActive = phase == .active
        if sceneIsActive {
            evaluatePermissionFlow()
        }
        configureRuntime()
    }

    var displayedVersion: String {
        AppBuildInfo.displayedVersion()
    }

    var revisionID: String {
        AppBuildInfo.revisionID()
    }

    var buildNumber: String {
        AppBuildInfo.buildNumber()
    }

    var isStableChannel: Bool {
        splitVersionAndChannel().1.caseInsensitiveCompare("Stable") == .orderedSame
    }

    var canAccessDebugToggle: Bool {
        !isStableChannel || stableDebugMenuUnlockEnabled
    }

    private var channelLabelText: String {
        switch splitVersionAndChannel().1.lowercased() {
        case "intdev":
            return text("about_dev_channel_value_intdev")
        case "beta":
            return text("about_dev_channel_value_beta")
        case "stable":
            return text("about_dev_channel_value_stable")
        default:
            return text("about_dev_channel_value_unknown")
        }
    }

    var isBackgroundToggleLocked: Bool {
        arrivalSoundEnabled || distance114514SoundEnabled || distanceIntervalSoundEnabled
    }

    var backgroundLocationUpdateActive: Bool {
        AppRuntime.supportsBackgroundLocation && (backgroundLocationUpdateEnabled || isBackgroundToggleLocked)
    }

    var displayDistanceText: String {
        guard !destinationAnswered else {
            return arrivalTitle
        }
        guard let distance = currentDistanceMeters else {
            return statusTitleText
        }
        if manualDistanceMaskEnabled {
            let distanceKm = distance / 1000
            let masked = distanceKm <= Double(AppConstants.distanceMaskStepKilometers)
                ? AppConstants.distanceMaskStepKilometers
                : Int(ceil(distanceKm / Double(AppConstants.distanceMaskStepKilometers))) * AppConstants.distanceMaskStepKilometers
            return localizer.format("distance_masked_format_km", masked)
        }
        return GeoMath.formattedDistanceValue(distance)
    }

    var displayDirectionText: String {
        guard !destinationAnswered else { return "" }
        guard let bearing = absoluteBearing else {
            return statusDetailText
        }
        if manualDistanceMaskEnabled {
            return text("direction_placeholder")
        }
        return format("direction_label", GeoMath.cardinalFromBearing(bearing))
    }

    var arrowRotationDegrees: Double {
        guard let bearing = absoluteBearing else { return 0 }
        return GeoMath.normalizeSignedRotation(bearing - currentHeading - 45)
    }

    var shouldShowLoadingArrow: Bool {
        !destinationAnswered && currentLocation == nil
    }

    var showMaskButton: Bool {
        distanceMaskButtonVisible
    }

    var currentDistanceMeters: Double? {
        guard let currentLocation else { return nil }
        return GeoMath.safeDistanceMeters(from: currentLocation, to: currentDestination)
    }

    var absoluteBearing: Double? {
        guard let currentLocation else { return nil }
        return GeoMath.safeBearingDegrees(from: currentLocation, to: currentDestination)
    }

    var arrivalTitle: String {
        text("arrival_title")
    }

    var arrivalNameText: String {
        if let arrivalDestinationName, !arrivalDestinationName.isEmpty {
            return arrivalDestinationName
        }
        return text("arrival_name_placeholder")
    }

    var arrivalCoordinatesText: String {
        format("arrival_coords_format", currentDestination.lat, currentDestination.lng)
    }

    var fixedDestinationSummary: String {
        format(
            "fixed_destination_value_format",
            GeoMath.formattedCoordinate(currentDestination.lat),
            GeoMath.formattedCoordinate(currentDestination.lng)
        )
    }

    var debugDestinationSummary: String {
        let key = store.debugDestinationOverrideEnabled ? "debug_destination_mode_override" : "debug_destination_mode_default"
        return format(
            key,
            GeoMath.formattedCoordinate(currentDestination.lat),
            GeoMath.formattedCoordinate(currentDestination.lng)
        )
    }

    var versionFooterText: String {
        format("version_format", displayedVersion)
    }

    var aboutVersionLabel: String {
        format("about_version_label", channelLabelText, displayedVersion, Int(buildNumber) ?? 0)
    }

    var simpleVersionText: String {
        format("about_simple_version_value", splitVersionAndChannel().0)
    }

    var updateVersionText: String {
        format("about_update_latest_format", displayedVersion, Int(buildNumber) ?? 0)
    }

    var developmentChannelText: String {
        splitVersionAndChannel().1
    }

    var liveUpdateDistanceLabel: String {
        formattedMeterSetting(liveUpdateStartDistanceMeters, meterKey: "live_update_start_distance_value_m", kilometerKey: "live_update_start_distance_value_km")
    }

    var intervalDistanceLabel: String {
        formattedMeterSetting(distanceIntervalSoundMeters, meterKey: "distance_interval_sound_distance_value_m", kilometerKey: "distance_interval_sound_distance_value_km")
    }

    var allowLanguageSettingsButton: Bool {
        nonJapaneseLanguageEnabled
    }

    var supportsWidgets: Bool {
        AppRuntime.supportsWidgets && !AppRuntime.isHostedByAnotherApp
    }

    var supportsLiveActivities: Bool {
        AppRuntime.supportsLiveActivities && !AppRuntime.isHostedByAnotherApp
    }

    private var authorizationStatus: CLAuthorizationStatus {
        locationCoordinator.authorizationStatus
    }

    private var statusTitleText: String {
        if !locationCoordinator.locationServicesEnabled {
            return text("location_service_disabled")
        }
        switch authorizationStatus {
        case .denied, .restricted:
            return text("permission_needed")
        case .notDetermined:
            return text("waiting_location")
        case .authorizedWhenInUse, .authorizedAlways:
            if locationStartFailed {
                return text("location_update_start_failed")
            }
            if locationTimedOut {
                return text("location_timeout")
            }
            return text("waiting_location")
        @unknown default:
            return text("waiting_location")
        }
    }

    private var statusDetailText: String {
        if !locationCoordinator.locationServicesEnabled {
            return ""
        }
        return ""
    }

    func text(_ key: String) -> String {
        localizer.text(key)
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: localizer.locale, arguments: arguments)
    }

    private func format(_ key: String, _ args: [CVarArg]) -> String {
        String(format: text(key), locale: localizer.locale, arguments: args)
    }

    func setArrivalNotificationEnabled(_ enabled: Bool) {
        arrivalNotificationEnabled = enabled
        store.arrivalNotificationEnabled = enabled
    }

    func setLiveUpdateEnabled(_ enabled: Bool) {
        guard supportsLiveActivities else {
            liveUpdateEnabled = false
            store.liveUpdateEnabled = false
            store.clearLiveUpdateAnchorDistanceMeters()
            notificationCoordinator.endApproachActivity()
            return
        }
        liveUpdateEnabled = enabled
        store.liveUpdateEnabled = enabled
        if !enabled {
            notificationCoordinator.endApproachActivity()
        }
        processDistanceState(refreshWidgets: false)
    }

    func setLiveUpdateStartDistance(_ distance: Int) {
        let clamped = min(max(distance, AppConstants.minimumLiveUpdateStartDistanceMeters), AppConstants.maximumMeterSetting)
        liveUpdateStartDistanceMeters = clamped
        store.liveUpdateStartDistanceMeters = clamped
        processDistanceState(refreshWidgets: false)
    }

    func setDistanceMaskButtonVisible(_ visible: Bool) {
        distanceMaskButtonVisible = visible
        store.distanceMaskButtonVisible = visible
        if !visible {
            setManualDistanceMaskEnabled(false)
        }
    }

    func setManualDistanceMaskEnabled(_ enabled: Bool) {
        manualDistanceMaskEnabled = enabled
        store.manualDistanceMaskEnabled = enabled
    }

    func setScreenshotWarningEnabled(_ enabled: Bool) {
        screenshotWarningEnabled = enabled
        store.screenshotWarningEnabled = enabled
    }

    func requestBackgroundLocationToggleChange(_ enabled: Bool) {
        backgroundLocationUpdateEnabled = enabled
        store.backgroundLocationUpdateEnabled = enabled
        backgroundGuideShown = false
        configureRuntime()
        evaluatePermissionFlow()
    }

    func setWidgetBearingMode(_ mode: WidgetBearingMode) {
        guard supportsWidgets else { return }
        widgetBearingMode = mode
        store.widgetBearingMode = mode
        forceWidgetReload()
    }

    func setCompassSensorMode(_ mode: CompassSensorMode) {
        compassSensorMode = mode
        store.compassSensorMode = mode
        configureRuntime()
    }

    func setCompassSmoothingEnabled(_ enabled: Bool) {
        compassSmoothingEnabled = enabled
        store.compassSmoothingEnabled = enabled
    }

    func setArrivalSoundEnabled(_ enabled: Bool) {
        arrivalSoundEnabled = enabled
        store.arrivalSoundEnabled = enabled
        enforceBackgroundRequirementForSounds()
    }

    func setDistance114514SoundEnabled(_ enabled: Bool) {
        distance114514SoundEnabled = enabled
        store.distance114514SoundEnabled = enabled
        enforceBackgroundRequirementForSounds()
    }

    func setDistanceIntervalSoundEnabled(_ enabled: Bool) {
        distanceIntervalSoundEnabled = enabled
        store.distanceIntervalSoundEnabled = enabled
        enforceBackgroundRequirementForSounds()
        if !enabled {
            lastIntervalBucket = nil
        }
    }

    func setDistanceIntervalSoundMeters(_ distance: Int) {
        let clamped = min(max(distance, AppConstants.minimumDistanceIntervalSoundMeters), AppConstants.maximumMeterSetting)
        distanceIntervalSoundMeters = clamped
        store.distanceIntervalSoundMeters = clamped
    }

    func setDebugMenuVisible(_ visible: Bool) {
        debugMenuVisible = visible
        store.debugMenuVisible = visible
    }

    func setNonJapaneseLanguageEnabled(_ enabled: Bool) {
        nonJapaneseLanguageEnabled = enabled
        store.nonJapaneseLanguageEnabled = enabled
        objectWillChange.send()
        forceWidgetReload()
    }

    func completeWelcome() {
        store.welcomeCompleted = true
        isWelcomePresented = false
    }

    func togglePrivacyMask() {
        setManualDistanceMaskEnabled(!manualDistanceMaskEnabled)
    }

    func resetArrivalStatus() {
        destinationAnswered = false
        arrivalRearmRequired = true
        arrivalDestinationName = nil
        store.destinationAnswered = false
        store.arrivalRearmRequired = true
        store.arrivalDestinationName = nil
        distance114514SoundPlayed = false
        previousDistanceMeters = currentDistanceMeters
        lastIntervalBucket = nil
        configureRuntime()
        processDistanceState(refreshWidgets: true)
    }

    func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    func openExternalURL(_ string: String) {
        guard let url = URL(string: string) else { return }
        UIApplication.shared.open(url) { [weak self] success in
            guard !success else { return }
            Task { @MainActor in
                self?.showToast(self?.text("oss_open_failed") ?? "")
            }
        }
    }

    func debugSaveDestination(lat: Double, lng: Double) {
        guard (-90...90).contains(lat), (-180...180).contains(lng) else {
            showToast(text("manual_destination_invalid"))
            return
        }
        let destination = DestinationCoordinate(lat: lat, lng: lng)
        store.setDebugDestinationOverride(destination)
        currentDestination = destination
        destinationAnswered = false
        arrivalRearmRequired = false
        arrivalDestinationName = nil
        store.arrivalDestinationName = nil
        configureRuntime()
        processDistanceState(refreshWidgets: true)
        showToast(text("debug_destination_saved"))
    }

    func debugResetDestination() {
        store.clearDebugDestinationOverride()
        currentDestination = store.currentDestination
        destinationAnswered = store.destinationAnswered
        arrivalRearmRequired = store.arrivalRearmRequired
        arrivalDestinationName = store.arrivalDestinationName
        configureRuntime()
        processDistanceState(refreshWidgets: true)
        showToast(text("debug_destination_reset"))
    }

    func debugMarkReached() {
        markArrived(notify: true)
    }

    func debugStartApproach() {
        guard let distance = currentDistanceMeters else {
            showToast(text("debug_missing_location"))
            return
        }
        guard distance > AppConstants.arrivalThresholdMeters else {
            showToast(text("debug_approach_out_of_range"))
            return
        }
        store.liveUpdateAnchorDistanceMeters = distance
        updateApproachActivity(distanceMeters: distance)
    }

    func debugSetDistance(_ distanceMeters: Double) {
        guard (0...20_000_000).contains(distanceMeters) else {
            showToast(text("debug_set_distance_invalid"))
            return
        }
        let mockCurrent = GeoMath.buildCalibratedOffsetFromDestination(
            destination: currentDestination,
            targetDistanceMeters: distanceMeters,
            bearingDegrees: 180
        )
        let previous = currentDistanceMeters
        store.setDebugDistanceOverrideLocation(mockCurrent)
        currentLocation = mockCurrent
        if distanceMeters > AppConstants.arrivalThresholdMeters {
            destinationAnswered = false
            arrivalRearmRequired = false
            store.destinationAnswered = false
            store.arrivalRearmRequired = false
        }
        triggerDebugDistanceSounds(previousDistanceMeters: previous, currentDistanceMeters: distanceMeters)
        processDistanceState(refreshWidgets: true)
        showToast(format("debug_set_distance_done", Int(distanceMeters.rounded())))
    }

    func debugResetDistance() {
        store.clearDebugDistanceOverride()
        currentLocation = nil
        previousDistanceMeters = nil
        hasHeadingSample = store.lastKnownHeading?.isFinite == true
        configureRuntime()
        forceWidgetReload()
        showToast(text("debug_reset_distance_done"))
    }

    func recordStableBuildNumberTap() {
        guard isStableChannel else { return }
        stableBuildTapCount += 1
        if stableBuildTapCount >= 7 {
            stableBuildTapCount = 0
            stableDebugMenuUnlockEnabled = true
            store.stableDebugMenuUnlockEnabled = true
            debugMenuVisible = true
            store.debugMenuVisible = true
            showToast(text("debug_toggle_show"))
        }
    }

    func locationCoordinator(_ coordinator: LocationCoordinator, didUpdateLocation location: CLLocation) {
        guard !store.debugDistanceOverrideEnabled else { return }
        let coordinate = location.coordinate
        guard coordinate.latitude.isFinite, coordinate.longitude.isFinite else { return }
        locationTimedOut = false
        locationStartFailed = false
        cancelLocationTimeout()
        let destination = DestinationCoordinate(lat: coordinate.latitude, lng: coordinate.longitude)
        currentLocation = destination
        currentDestination = store.currentDestination
        _ = store.setLastKnownLocationFromSystem(destination)
        store.lastKnownHeading = currentHeading
        processDistanceState(refreshWidgets: true)
    }

    func locationCoordinator(_ coordinator: LocationCoordinator, didUpdateHeading heading: Double) {
        guard let normalizedHeading = sanitizeHeading(heading) else { return }
        let resolvedHeading = applyCompassSmoothing(to: normalizedHeading)
        currentHeading = resolvedHeading
        hasHeadingSample = true
        if !store.debugDistanceOverrideEnabled {
            store.lastKnownHeading = resolvedHeading
        }
        objectWillChange.send()
    }

    func locationCoordinatorDidChangeAuthorization(_ coordinator: LocationCoordinator) {
        preciseGuideShown = false
        backgroundGuideShown = false
        evaluatePermissionFlow()
        configureRuntime()
    }

    func locationCoordinator(_ coordinator: LocationCoordinator, didFail error: Error?) {
        locationStartFailed = true
        updateLocationPresentation()
    }

    func locationCoordinatorDidEnterDestinationRegion(_ coordinator: LocationCoordinator) {
        guard !destinationAnswered, !arrivalRearmRequired else { return }
        markArrived(notify: true)
    }

    func locationCoordinatorDidExitDestinationRegion(_ coordinator: LocationCoordinator) {
        if arrivalRearmRequired {
            arrivalRearmRequired = false
            store.arrivalRearmRequired = false
        }
    }

    private func configureRuntime() {
        currentDestination = store.currentDestination
        arrivalDestinationName = store.arrivalDestinationName
        let authorizedForForeground = authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
        let authorizedForBackground = authorizationStatus == .authorizedAlways
        locationCoordinator.configureLocationUpdates(
            sceneActive: sceneIsActive && authorizedForForeground,
            backgroundEnabled: backgroundLocationUpdateActive && authorizedForBackground
        )
        locationCoordinator.configureDestinationRegion(
            destinationAnswered ? nil : currentDestination,
            enableBackgroundRegion: !destinationAnswered && authorizedForBackground
        )
        if sceneIsActive && authorizedForForeground {
            locationCoordinator.startHeading(mode: compassSensorMode)
            scheduleLocationTimeoutIfNeeded()
        } else {
            locationCoordinator.stopHeading()
            cancelLocationTimeout()
        }
        updateLocationPresentation()
    }

    private func evaluatePermissionFlow() {
        guard locationCoordinator.locationServicesEnabled else {
            updateLocationPresentation()
            return
        }

        switch authorizationStatus {
        case .notDetermined:
            if !locationCoordinator.requestWhenInUseAuthorization() {
                locationStartFailed = true
            }
        case .restricted, .denied:
            break
        case .authorizedWhenInUse, .authorizedAlways:
            if locationCoordinator.accuracyAuthorization == .reducedAccuracy && !preciseGuideShown {
                preciseGuideShown = true
                activeAlert = AppAlertState(
                    title: text("precise_permission_guide_title"),
                    message: text("precise_permission_guide_message"),
                    primaryTitle: text("precise_permission_guide_positive"),
                    primaryAction: { [weak self] in
                        self?.activeAlert = nil
                        self?.openAppSettings()
                    },
                    secondaryTitle: cancelText,
                    secondaryAction: { [weak self] in
                        self?.activeAlert = nil
                    }
                )
            } else if backgroundLocationUpdateActive
                        && authorizationStatus != .authorizedAlways
                        && !backgroundGuideShown {
                backgroundGuideShown = true
                store.backgroundPermissionGuideShown = true
                activeAlert = AppAlertState(
                    title: text("background_permission_guide_title"),
                    message: text("background_permission_guide_message"),
                    primaryTitle: text("background_permission_guide_positive"),
                    primaryAction: { [weak self] in
                        self?.activeAlert = nil
                        self?.openAppSettings()
                    },
                    secondaryTitle: cancelText,
                    secondaryAction: { [weak self] in
                        self?.activeAlert = nil
                    }
                )
            } else if !store.welcomeCompleted && !isWelcomePresented {
                isWelcomePresented = true
            }
        @unknown default:
            break
        }

        updateLocationPresentation()
    }

    private func processDistanceState(refreshWidgets: Bool) {
        guard let distance = currentDistanceMeters else {
            updateLocationPresentation()
            return
        }

        if arrivalRearmRequired && distance > AppConstants.arrivalThresholdMeters {
            arrivalRearmRequired = false
            store.arrivalRearmRequired = false
        }

        if !arrivalRearmRequired && !destinationAnswered && distance <= AppConstants.arrivalThresholdMeters {
            markArrived(notify: true)
            if refreshWidgets {
                forceWidgetReload()
            }
            previousDistanceMeters = distance
            return
        }

        handleSoundTriggers(distanceMeters: distance)
        updateApproachActivity(distanceMeters: distance)
        previousDistanceMeters = distance
        updateLocationPresentation()
        if refreshWidgets {
            reloadWidgetsThrottled()
        }
    }

    private func handleSoundTriggers(distanceMeters: Double) {
        if distance114514SoundEnabled,
           !distance114514SoundPlayed,
           entered114514Range(previousDistanceMeters: previousDistanceMeters, currentDistanceMeters: distanceMeters) {
            distance114514SoundPlayed = true
            audioCoordinator.play114514IfNeeded()
        }

        if distanceIntervalSoundEnabled {
            let interval = Double(distanceIntervalSoundMeters)
            let currentBucket = Int(distanceMeters / interval)
            if let lastIntervalBucket, currentBucket < lastIntervalBucket, !destinationAnswered {
                audioCoordinator.playIntervalIfNeeded()
            }
            lastIntervalBucket = currentBucket
        } else {
            lastIntervalBucket = nil
        }
    }

    private func updateApproachActivity(distanceMeters: Double) {
        guard liveUpdateEnabled, !destinationAnswered else {
            store.clearLiveUpdateAnchorDistanceMeters()
            notificationCoordinator.endApproachActivity()
            return
        }

        let startDistance = Double(liveUpdateStartDistanceMeters)
        guard distanceMeters <= startDistance, distanceMeters > AppConstants.arrivalThresholdMeters else {
            store.clearLiveUpdateAnchorDistanceMeters()
            notificationCoordinator.endApproachActivity()
            return
        }

        let anchor = max(store.liveUpdateAnchorDistanceMeters ?? distanceMeters, AppConstants.arrivalThresholdMeters + 1)
        if store.liveUpdateAnchorDistanceMeters == nil {
            store.liveUpdateAnchorDistanceMeters = anchor
        }
        let span = max(anchor - AppConstants.arrivalThresholdMeters, 1)
        let progress = Int((((anchor - distanceMeters) / span) * 100).rounded()).clamped(to: 0...100)
        notificationCoordinator.updateApproachActivity(
            distanceMeters: distanceMeters,
            progressPercent: progress,
            destination: currentDestination,
            isArrived: false
        )
    }

    private func markArrived(notify: Bool) {
        guard !destinationAnswered else { return }
        destinationAnswered = true
        arrivalRearmRequired = false
        store.destinationAnswered = true
        store.arrivalRearmRequired = false
        let coordinateLabel = "\(GeoMath.formattedCoordinate(currentDestination.lat)), \(GeoMath.formattedCoordinate(currentDestination.lng))"
        arrivalDestinationName = coordinateLabel
        store.arrivalDestinationName = coordinateLabel
        if arrivalSoundEnabled {
            audioCoordinator.playArrivalIfNeeded()
        }
        notificationCoordinator.endApproachActivity()
        if notify && arrivalNotificationEnabled {
            notificationCoordinator.showArrivalNotification(body: format("notification_body", coordinateLabel))
        }
        forceWidgetReload()
        resolveArrivalNameIfNeeded(notifyWhenResolved: notify)
        configureRuntime()
    }

    private func resolveArrivalNameIfNeeded(notifyWhenResolved: Bool) {
        guard destinationAnswered else { return }
        if let arrivalDestinationName, !arrivalDestinationName.contains(",") {
            return
        }
        let target = currentDestination
        Task {
            let resolved = await reverseGeocode(destination: target)
            guard self.destinationAnswered, self.currentDestination == target else { return }
            self.arrivalDestinationName = resolved
            self.store.arrivalDestinationName = resolved
            if notifyWhenResolved && self.arrivalNotificationEnabled {
                self.notificationCoordinator.showArrivalNotification(body: self.format("notification_body", resolved))
            }
            self.forceWidgetReload()
        }
    }

    private func reverseGeocode(destination: DestinationCoordinate) async -> String {
        await withCheckedContinuation { continuation in
            geocoder.reverseGeocodeLocation(destination.location) { placemarks, _ in
                let first = placemarks?.first
                let pieces = [
                    first?.country,
                    first?.administrativeArea,
                    first?.locality,
                    first?.subLocality,
                    first?.name
                ]
                    .compactMap { $0 }
                    .filter { !$0.isEmpty }
                if let text = pieces.joined(separator: " ").nilIfEmpty {
                    continuation.resume(returning: text)
                } else {
                    continuation.resume(returning: "\(GeoMath.formattedCoordinate(destination.lat)), \(GeoMath.formattedCoordinate(destination.lng))")
                }
            }
        }
    }

    private func updateLocationPresentation() {
        objectWillChange.send()
    }

    private func scheduleLocationTimeoutIfNeeded() {
        guard !destinationAnswered, currentLocation == nil else { return }
        cancelLocationTimeout()
        let work = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.locationTimedOut = true
                self?.updateLocationPresentation()
            }
        }
        timeoutTask = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: work)
    }

    private func cancelLocationTimeout() {
        timeoutTask?.cancel()
        timeoutTask = nil
    }

    private func registerScreenshotObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleUserDidTakeScreenshot),
            name: UIApplication.userDidTakeScreenshotNotification,
            object: nil
        )
    }

    @objc private func handleUserDidTakeScreenshot() {
        guard screenshotWarningEnabled else { return }
        showToast(text("screenshot_privacy_warning"))
    }

    private func showToast(_ message: String) {
        toastMessage = message
        let captured = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            guard self?.toastMessage == captured else { return }
            self?.toastMessage = nil
        }
    }

    private func reloadWidgetsThrottled() {
        let now = Date()
        let interval = shouldPrioritizeWidgetReloads
            ? AppConstants.widgetReloadIntervalNearDestinationSeconds
            : AppConstants.widgetReloadIntervalDefaultSeconds
        guard now.timeIntervalSince(lastWidgetReloadDate) >= interval else { return }
        lastWidgetReloadDate = now
        notificationCoordinator.updateWidgets()
    }

    private func forceWidgetReload() {
        lastWidgetReloadDate = Date()
        notificationCoordinator.updateWidgets()
    }

    private func enforceBackgroundRequirementForSounds() {
        if isBackgroundToggleLocked && !backgroundLocationUpdateEnabled {
            backgroundLocationUpdateEnabled = true
            store.backgroundLocationUpdateEnabled = true
        }
        configureRuntime()
        evaluatePermissionFlow()
    }

    private func entered114514Range(previousDistanceMeters: Double?, currentDistanceMeters: Double) -> Bool {
        guard let previousDistanceMeters else { return false }
        return previousDistanceMeters > AppConstants.distance114514EnterThresholdMeters && currentDistanceMeters <= AppConstants.distance114514EnterThresholdMeters
    }

    private func triggerDebugDistanceSounds(previousDistanceMeters: Double?, currentDistanceMeters: Double) {
        if distance114514SoundEnabled,
           entered114514Range(previousDistanceMeters: previousDistanceMeters, currentDistanceMeters: currentDistanceMeters) {
            audioCoordinator.play114514IfNeeded()
        }
        if distanceIntervalSoundEnabled,
           crossedIntervalBoundary(previousDistanceMeters: previousDistanceMeters, currentDistanceMeters: currentDistanceMeters) {
            audioCoordinator.playIntervalIfNeeded()
        }
    }

    private func crossedIntervalBoundary(previousDistanceMeters: Double?, currentDistanceMeters: Double) -> Bool {
        guard let previousDistanceMeters else { return false }
        let interval = Double(distanceIntervalSoundMeters)
        let previousBucket = Int(previousDistanceMeters / interval)
        let currentBucket = Int(currentDistanceMeters / interval)
        return currentBucket < previousBucket
    }

    private func formattedMeterSetting(_ meters: Int, meterKey: String, kilometerKey: String) -> String {
        if meters >= 1000 {
            return format(kilometerKey, Double(meters) / 1000)
        }
        return format(meterKey, meters)
    }

    private func splitVersionAndChannel() -> (String, String) {
        let version = displayedVersion
        if let hyphen = version.lastIndex(of: "-") {
            let core = String(version[..<hyphen]).trimmingCharacters(in: .whitespacesAndNewlines)
            let channel = String(version[version.index(after: hyphen)...]).trimmingCharacters(in: CharacterSet(charactersIn: "() "))
            if !core.isEmpty, !channel.isEmpty {
                return (core, channel)
            }
        }
        if let dot = version.lastIndex(of: ".") {
            let rawChannel = String(version[version.index(after: dot)...]).trimmingCharacters(in: .whitespacesAndNewlines)
            let hasChannelHint = rawChannel.contains { $0.isLetter } || rawChannel.hasPrefix("(") || rawChannel.hasSuffix(")")
            if hasChannelHint {
                let core = String(version[..<dot]).trimmingCharacters(in: CharacterSet(charactersIn: ". "))
                let channel = rawChannel.trimmingCharacters(in: CharacterSet(charactersIn: "() "))
                if !core.isEmpty, !channel.isEmpty {
                    return (core, channel)
                }
            }
        }
        return (version, "unknown")
    }

    private func sanitizeHeading(_ heading: Double) -> Double? {
        guard heading.isFinite else { return nil }
        let normalized = GeoMath.normalizeTo360(heading)
        return normalized.isFinite ? normalized : nil
    }

    private func applyCompassSmoothing(to heading: Double) -> Double {
        guard compassSmoothingEnabled, hasHeadingSample, currentHeading.isFinite else {
            return heading
        }
        let delta = GeoMath.normalizeSignedRotation(heading - currentHeading)
        guard delta.isFinite else { return heading }
        let smoothingFactor = compassSensorMode == .rotationVector ? 0.15 : 0.10
        let smoothed = GeoMath.normalizeTo360(currentHeading + (delta * smoothingFactor))
        return smoothed.isFinite ? smoothed : heading
    }

    private var shouldPrioritizeWidgetReloads: Bool {
        guard liveUpdateEnabled, let currentDistanceMeters else { return false }
        return currentDistanceMeters <= Double(liveUpdateStartDistanceMeters)
    }

    private func resolveChannelLabelKey() -> String {
        switch splitVersionAndChannel().1.lowercased() {
        case "intdev":
            return "about_dev_channel_value_intdev"
        case "beta":
            return "about_dev_channel_value_beta"
        case "stable":
            return "about_dev_channel_value_stable"
        default:
            return "about_dev_channel_value_unknown"
        }
    }

    private var cancelText: String {
        text("dialog_cancel")
    }
}

private extension Int {
    func clamped(to range: ClosedRange<Int>) -> Int {
        Swift.min(Swift.max(self, range.lowerBound), range.upperBound)
    }
}

private extension String {
    var nilIfEmpty: String? {
        isEmpty ? nil : self
    }
}
