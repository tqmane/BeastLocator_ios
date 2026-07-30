import SwiftUI
import BeastLocatorShared

private struct OssEntry: Identifiable {
    let id = UUID()
    let title: String
    let license: String
    let url: String?
    let body: String?
}

struct SettingsScreen: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    @State private var showingDestinationEditor = false
    @State private var showingDistanceEditor = false
    @State private var debugLatitude = ""
    @State private var debugLongitude = ""
    @State private var debugDistance = ""

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient(for: colorScheme)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        ScreenHeader(
                            title: model.text("settings"),
                            subtitle: model.text("settings_subtitle"),
                            onBack: { dismiss() }
                        )

                        SectionCard {
                            VStack(alignment: .leading, spacing: 2) {
                                SectionTitle(text: model.text("fixed_destination_title"))
                                Text(model.text("fixed_destination_help"))
                                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                    .font(.system(size: 12))
                                Text(model.fixedDestinationSummary)
                                    .font(.system(size: 20, weight: .bold, design: .monospaced))
                                    .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                                    .padding(.top, 10)
                            }
                        }

                        if model.supportsWidgets {
                            SectionCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    SectionTitle(text: model.text("widget_settings_title"))
                                    Text(model.text("widget_settings_help"))
                                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                        .font(.system(size: 12))

                                    AccentCaption(text: model.text("widget_bearing_mode_title"))
                                        .padding(.top, 4)

                                    SelectionButton(
                                        title: model.text("widget_bearing_mode_absolute"),
                                        selected: model.widgetBearingMode == .absolute
                                    ) {
                                        model.setWidgetBearingMode(.absolute)
                                    }
                                    SelectionButton(
                                        title: model.text("widget_bearing_mode_relative"),
                                        selected: model.widgetBearingMode == .relative
                                    ) {
                                        model.setWidgetBearingMode(.relative)
                                    }
                                }
                            }
                        }

                        SectionCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionTitle(text: model.text("compass_settings_title"))
                                Text(model.text("compass_settings_help"))
                                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                    .font(.system(size: 12))

                                ToggleRow(
                                    title: model.text("compass_legacy_mode_title"),
                                    help: model.text("compass_legacy_mode_summary"),
                                    isOn: Binding(
                                        get: { model.compassSensorMode == .legacyOrientation },
                                        set: { model.setLegacyCompassModeEnabled($0) }
                                    )
                                )
                            }
                        }

                        SectionCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionTitle(text: model.text("privacy_guard_title"))
                                Text(model.text("privacy_guard_help"))
                                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                    .font(.system(size: 12))

                                ToggleRow(
                                    title: model.text("screenshot_mask_toggle"),
                                    help: model.text("screenshot_mask_toggle_help"),
                                    isOn: Binding(
                                        get: { model.distanceMaskButtonVisible },
                                        set: { model.setDistanceMaskButtonVisible($0) }
                                    )
                                )

                                ToggleRow(
                                    title: model.text("screenshot_warning_toggle"),
                                    help: model.text("screenshot_warning_toggle_help"),
                                    isOn: Binding(
                                        get: { model.screenshotWarningEnabled },
                                        set: { model.setScreenshotWarningEnabled($0) }
                                    )
                                )
                            }
                        }

                        SectionCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionTitle(text: model.text("background_location_section_title"))
                                Text(model.text("background_location_section_help"))
                                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                    .font(.system(size: 12))

                                ToggleRow(
                                    title: model.text("background_location_update_toggle"),
                                    help: model.isBackgroundToggleLocked
                                        ? model.text("background_location_update_help_forced")
                                        : model.text("background_location_update_help"),
                                    isOn: Binding(
                                        get: { model.backgroundLocationUpdateEnabled || model.isBackgroundToggleLocked },
                                        set: { newValue in
                                            if model.isBackgroundToggleLocked { return }
                                            if newValue {
                                                model.activeAlert = AppAlertState(
                                                    title: model.text("background_location_update_warning_title"),
                                                    message: model.text("background_location_update_warning_message"),
                                                    primaryTitle: okTitle(for: model),
                                                    primaryAction: {
                                                        model.requestBackgroundLocationToggleChange(true)
                                                    },
                                                    secondaryTitle: cancelTitle(for: model),
                                                    secondaryAction: {
                                                        model.requestBackgroundLocationToggleChange(false)
                                                    }
                                                )
                                            } else {
                                                model.requestBackgroundLocationToggleChange(false)
                                            }
                                        }
                                    ),
                                    isEnabled: !model.isBackgroundToggleLocked
                                )
                            }
                        }

                        SectionCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionTitle(text: model.text("notification_title_group"))
                                Text(model.text("notification_help"))
                                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                    .font(.system(size: 12))

                                ToggleRow(
                                    title: model.text("arrival_notification_toggle"),
                                    help: model.text("arrival_notification_toggle_help"),
                                    isOn: Binding(
                                        get: { model.arrivalNotificationEnabled },
                                        set: { model.setArrivalNotificationEnabled($0) }
                                    )
                                )

                                if model.supportsLiveActivities {
                                    ToggleRow(
                                        title: model.text("live_update_toggle"),
                                        help: model.text("live_update_toggle_help"),
                                        isOn: Binding(
                                            get: { model.liveUpdateEnabled },
                                            set: { model.setLiveUpdateEnabled($0) }
                                        )
                                    )

                                    AccentCaption(text: model.text("live_update_start_distance_title"))
                                        .padding(.top, 2)
                                    Text(model.text("live_update_start_distance_help"))
                                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                        .font(.system(size: 12))
                                    Text(model.liveUpdateDistanceLabel)
                                        .font(.system(size: 24, weight: .bold, design: .monospaced))
                                        .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                                        .opacity(model.liveUpdateEnabled ? 1 : 0.5)
                                    Slider(
                                        value: Binding(
                                            get: { Double(model.liveUpdateStartDistanceMeters) },
                                            set: { model.setLiveUpdateStartDistance(Int($0.rounded())) }
                                        ),
                                        in: Double(AppConstants.minimumMeterSetting)...Double(AppConstants.maximumMeterSetting),
                                        step: 100
                                    )
                                    .tint(AppTheme.primary(for: colorScheme))
                                    .disabled(!model.liveUpdateEnabled)
                                    .opacity(model.liveUpdateEnabled ? 1 : 0.5)
                                }
                            }
                        }

                        if model.canAccessDebugToggle, model.debugMenuVisible {
                            SectionCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    SectionTitle(text: model.text("debug_section_title"))
                                    AccentCaption(text: model.text("debug_revision_title"))
                                    Text(model.revisionID)
                                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                                        .foregroundStyle(AppTheme.onSurface(for: colorScheme))

                                    AccentCaption(text: model.text("debug_destination_override_title"))
                                    Text(model.debugDestinationSummary)
                                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                                        .foregroundStyle(AppTheme.onSurface(for: colorScheme))

                                    Button(model.text("debug_destination_edit_button")) {
                                        debugLatitude = GeoMath.formattedCoordinate(model.currentDestination.lat)
                                        debugLongitude = GeoMath.formattedCoordinate(model.currentDestination.lng)
                                        showingDestinationEditor = true
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(AppTheme.primary(for: colorScheme))

                                    Button(model.text("debug_destination_reset_button")) {
                                        model.debugResetDestination()
                                    }
                                    .buttonStyle(.bordered)

                                    DebugActionButton(title: model.text("debug_show_reached")) {
                                        model.debugMarkReached()
                                    }
                                    DebugActionButton(title: model.text("debug_start_approach")) {
                                        model.debugStartApproach()
                                    }
                                    DebugActionButton(title: model.text("debug_set_distance_button")) {
                                        debugDistance = model.currentDistanceMeters.map { String(Int($0.rounded())) } ?? "1000"
                                        showingDistanceEditor = true
                                    }
                                    DebugActionButton(title: model.text("debug_reset_distance_button")) {
                                        model.debugResetDistance()
                                    }
                                }
                            }
                        }

                        NavigationLink {
                            ExperimentalSettingsScreen(model: model)
                        } label: {
                            NavigationCard(
                                title: model.text("experimental_settings_title"),
                                help: model.text("experimental_settings_help")
                            )
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            AboutScreen(model: model)
                        } label: {
                            NavigationCard(
                                title: model.text("about_section_title"),
                                help: model.text("about_section_help")
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(20)
                }

                HStack {
                    if model.canAccessDebugToggle {
                        Button(model.debugMenuVisible ? model.text("debug_toggle_hide") : model.text("debug_toggle_show")) {
                            model.setDebugMenuVisible(!model.debugMenuVisible)
                        }
                        .font(.system(size: 11))
                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                    }
                    Spacer()
                    Text(model.versionFooterText)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 14)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingDestinationEditor) {
            DestinationEditorSheet(
                title: model.text("debug_destination_edit_title"),
                message: model.text("debug_destination_edit_message"),
                latitude: $debugLatitude,
                longitude: $debugLongitude,
                saveTitle: okTitle(for: model),
                cancelTitle: cancelTitle(for: model)
            ) {
                let lat = Double(debugLatitude.trimmingCharacters(in: .whitespacesAndNewlines))
                let lng = Double(debugLongitude.trimmingCharacters(in: .whitespacesAndNewlines))
                if let lat, let lng {
                    model.debugSaveDestination(lat: lat, lng: lng)
                    showingDestinationEditor = false
                } else {
                    model.toastMessage = model.text("manual_destination_invalid")
                }
            }
        }
        .sheet(isPresented: $showingDistanceEditor) {
            SingleFieldEditorSheet(
                title: model.text("debug_set_distance_title"),
                message: model.text("debug_set_distance_message"),
                value: $debugDistance,
                keyboardType: .numberPad,
                saveTitle: okTitle(for: model),
                cancelTitle: cancelTitle(for: model)
            ) {
                if let distance = Double(debugDistance.trimmingCharacters(in: .whitespacesAndNewlines)) {
                    model.debugSetDistance(distance)
                    showingDistanceEditor = false
                } else {
                    model.toastMessage = model.text("debug_set_distance_invalid")
                }
            }
        }
    }
}

struct ExperimentalSettingsScreen: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient(for: colorScheme)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScreenHeader(
                        title: model.text("experimental_settings_screen_title"),
                        subtitle: model.text("experimental_settings_screen_help"),
                        onBack: { dismiss() }
                    )

                    SectionCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle(text: model.text("experimental_language_title"))
                            Text(model.text("experimental_language_help"))
                                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                .font(.system(size: 12))

                            ToggleRow(
                                title: model.text("experimental_language_toggle"),
                                help: model.text("experimental_language_toggle_help"),
                                isOn: Binding(
                                    get: { model.nonJapaneseLanguageEnabled },
                                    set: { model.setNonJapaneseLanguageEnabled($0) }
                                )
                            )

                            Button(model.text("experimental_language_open_settings")) {
                                model.openAppSettings()
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(AppTheme.primary(for: colorScheme))
                            .disabled(!model.allowLanguageSettingsButton)
                            .opacity(model.allowLanguageSettingsButton ? 1 : 0.5)
                        }
                    }

                    SectionCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle(text: model.text("experimental_compass_title"))
                            Text(model.text("experimental_compass_help"))
                                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                .font(.system(size: 12))

                            ToggleRow(
                                title: model.text("experimental_compass_smoothing_toggle"),
                                help: model.text("experimental_compass_smoothing_toggle_help"),
                                isOn: Binding(
                                    get: { model.compassSmoothingEnabled },
                                    set: { model.setCompassSmoothingEnabled($0) }
                                )
                            )
                        }
                    }

                    SectionCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionTitle(text: model.text("sound_settings_title"))
                            Text(model.text("sound_settings_help"))
                                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                .font(.system(size: 12))

                            ToggleRow(
                                title: model.text("arrival_sound_toggle"),
                                help: model.text("arrival_sound_toggle_help"),
                                isOn: Binding(
                                    get: { model.arrivalSoundEnabled },
                                    set: { model.setArrivalSoundEnabled($0) }
                                )
                            )

                            ToggleRow(
                                title: model.text("distance_114514_sound_toggle"),
                                help: model.text("distance_114514_sound_toggle_help"),
                                isOn: Binding(
                                    get: { model.distance114514SoundEnabled },
                                    set: { model.setDistance114514SoundEnabled($0) }
                                )
                            )

                            Button(model.text("distance_114514_link_button")) {
                                model.openExternalURL("https://www.nicovideo.jp/watch/sm33266722")
                            }
                            .buttonStyle(.bordered)

                            ToggleRow(
                                title: model.text("distance_interval_sound_toggle"),
                                help: model.text("distance_interval_sound_toggle_help"),
                                isOn: Binding(
                                    get: { model.distanceIntervalSoundEnabled },
                                    set: { model.setDistanceIntervalSoundEnabled($0) }
                                )
                            )

                            AccentCaption(text: model.text("distance_interval_sound_distance_title"))
                                .padding(.top, 2)
                            Text(model.text("distance_interval_sound_distance_help"))
                                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                .font(.system(size: 12))
                                .opacity(model.distanceIntervalSoundEnabled ? 1 : 0.5)
                            Text(model.intervalDistanceLabel)
                                .font(.system(size: 24, weight: .bold, design: .monospaced))
                                .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                                .opacity(model.distanceIntervalSoundEnabled ? 1 : 0.5)
                            Slider(
                                value: Binding(
                                    get: { Double(model.distanceIntervalSoundMeters) },
                                    set: { model.setDistanceIntervalSoundMeters(Int($0.rounded())) }
                                ),
                                in: Double(AppConstants.minimumMeterSetting)...Double(AppConstants.maximumMeterSetting),
                                step: 100
                            )
                            .tint(AppTheme.primary(for: colorScheme))
                            .disabled(!model.distanceIntervalSoundEnabled)
                            .opacity(model.distanceIntervalSoundEnabled ? 1 : 0.5)
                        }
                    }
                }
                .padding(20)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

struct AboutScreen: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @State private var showingVersionDetails = false
    @State private var showingEasterEgg = false

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient(for: colorScheme)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScreenHeader(title: model.text("about_screen_title"), subtitle: nil, onBack: { dismiss() })

                    SectionCard(background: AppTheme.primaryContainer(for: colorScheme), borderColor: AppTheme.primary(for: colorScheme), lineWidth: 2) {
                        HStack(spacing: 14) {
                            AppResourceImage(name: "AppIcon")
                                .scaledToFit()
                                .frame(width: 64, height: 64)
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .onLongPressGesture {
                                    showingEasterEgg = true
                                }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(model.text("app_name"))
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                                Text(model.format("about_version_label", channelLabel(for: model), model.displayedVersion, Int(model.buildNumber) ?? 0))
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                            }
                            Spacer()
                        }
                    }

                    HStack(spacing: 10) {
                        CompactInfoCard(
                            title: model.text("about_dev_channel_title"),
                            value: model.developmentChannelText
                        ) {
                            model.activeAlert = AppAlertState(
                                title: model.format("about_dev_channel_dialog_title", model.developmentChannelText),
                                message: channelDescription(for: model),
                                primaryTitle: okTitle(for: model),
                                primaryAction: {},
                                secondaryTitle: nil,
                                secondaryAction: nil
                            )
                        }

                        CompactInfoCard(
                            title: model.text("about_simple_version_title"),
                            value: model.simpleVersionText
                        ) {
                            showingVersionDetails = true
                        }
                    }

                    SectionCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(text: model.text("about_support_title"))
                            Text(model.text("about_support_help"))
                                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                .font(.system(size: 12))
                            AboutMetadataRow(
                                title: model.text("about_creator_name_label"),
                                value: model.text("about_ios_creator_name")
                            )
                            AboutMetadataRow(
                                title: model.text("about_creator_site_label"),
                                value: model.text("about_ios_creator_site_url")
                            )
                            AboutMetadataRow(
                                title: model.text("about_creator_x_label"),
                                value: model.text("about_ios_creator_twitter_url")
                            )
                            HStack(spacing: 8) {
                                Button(model.text("about_support_open_site")) {
                                    model.openExternalURL(model.text("about_ios_creator_site_url"))
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(AppTheme.primary(for: colorScheme))
                                Button(model.text("about_support_open_twitter")) {
                                    model.openExternalURL(model.text("about_ios_creator_twitter_url"))
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }

                    SectionCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(text: model.text("about_parent_creator_title"))
                            Text(model.text("about_parent_creator_help"))
                                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                .font(.system(size: 12))
                            AboutMetadataRow(
                                title: model.text("about_creator_name_label"),
                                value: model.text("about_parent_creator_name")
                            )
                            AboutMetadataRow(
                                title: model.text("about_parent_project_label"),
                                value: model.text("about_parent_project_url")
                            )
                            AboutMetadataRow(
                                title: model.text("about_creator_site_label"),
                                value: model.text("about_support_site_url")
                            )
                            AboutMetadataRow(
                                title: model.text("about_creator_x_label"),
                                value: model.text("about_support_twitter_url")
                            )
                            VStack(alignment: .leading, spacing: 8) {
                                Button(model.text("about_parent_project_open")) {
                                    model.openExternalURL(model.text("about_parent_project_url"))
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(AppTheme.primary(for: colorScheme))

                                HStack(spacing: 8) {
                                    Button(model.text("about_support_open_site")) {
                                        model.openExternalURL(model.text("about_support_site_url"))
                                    }
                                    .buttonStyle(.bordered)

                                    Button(model.text("about_support_open_twitter")) {
                                        model.openExternalURL(model.text("about_support_twitter_url"))
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                        }
                    }

                    SectionCard {
                        VStack(alignment: .leading, spacing: 6) {
                            SectionTitle(text: model.text("about_update_title"))
                            Text(model.updateVersionText)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                            Text(model.text("about_update_notes"))
                                .font(.system(size: 13))
                                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                        }
                    }

                    NavigationLink {
                        OssLicensesScreen(model: model)
                    } label: {
                        NavigationCard(
                            title: model.text("about_oss_title"),
                            help: model.text("about_oss_help")
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showingVersionDetails) {
            VersionDetailsSheet(model: model)
        }
        .sheet(isPresented: $showingEasterEgg) {
            EasterEggSheet(model: model)
        }
    }
}

struct OssLicensesScreen: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private let entries: [OssEntry] = []

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient(for: colorScheme)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ScreenHeader(title: model.text("oss_screen_title"), subtitle: nil, onBack: { dismiss() })

                    if entries.isEmpty {
                        SectionCard {
                            VStack(alignment: .leading, spacing: 4) {
                                SectionTitle(text: model.text("oss_no_dependencies_title"))
                                Text(model.text("oss_no_dependencies_message"))
                                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                    .font(.system(size: 13))
                            }
                        }
                    } else {
                        ForEach(entries) { entry in
                            SectionCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(entry.title)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                                    Text(entry.license)
                                        .font(.system(size: 12))
                                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                                    HStack(spacing: 8) {
                                        Button(model.text("oss_button_open_url")) {
                                            if let url = entry.url {
                                                model.openExternalURL(url)
                                            }
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .tint(AppTheme.primary(for: colorScheme))
                                        .disabled(entry.url == nil)
                                        .opacity(entry.url == nil ? 0.5 : 1)
                                        if let body = entry.body, !body.isEmpty {
                                            Button(model.text("oss_button_show_text")) {
                                                model.activeAlert = AppAlertState(
                                                    title: entry.title,
                                                    message: body,
                                                    primaryTitle: okTitle(for: model),
                                                    primaryAction: {},
                                                    secondaryTitle: nil,
                                                    secondaryAction: nil
                                                )
                                            }
                                            .buttonStyle(.bordered)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(20)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

private struct VersionDetailsSheet: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()

                VStack(alignment: .leading, spacing: 12) {
                    Text(model.text("about_version_details_title"))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                    Text(versionLine)
                        .font(.system(size: 15))
                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                    Text(internalVersionLine)
                        .font(.system(size: 15))
                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                    Button(action: model.recordStableBuildNumberTap) {
                        Text(buildNumberLine)
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                            .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    Spacer()
                }
                .padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(cancelTitle(for: model)) {
                        dismiss()
                    }
                }
            }
        }
    }

    private var versionLine: String {
        "\(model.text("about_simple_version_title")): \(model.displayedVersion)"
    }

    private var internalVersionLine: String {
        "\(model.text("about_internal_version_title")): \(model.buildNumber)"
    }

    private var buildNumberLine: String {
        "\(model.text("debug_revision_title")): \(model.revisionID)"
    }
}

private struct EasterEggSheet: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()

                VStack(spacing: 16) {
                    Text(model.text("about_easter_egg_title"))
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(AppTheme.onSurface(for: colorScheme))

                    AppResourceImage(name: "annyui")
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke(AppTheme.outline(for: colorScheme), lineWidth: 1)
                        )
                }
                .padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(cancelTitle(for: model)) {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct DestinationEditorSheet: View {
    let title: String
    let message: String
    @Binding var latitude: String
    @Binding var longitude: String
    let saveTitle: String
    let cancelTitle: String
    let onSave: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()
                VStack(alignment: .leading, spacing: 12) {
                    Text(title)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                    Text(message)
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                    TextField("Latitude", text: $latitude)
                        .keyboardType(.numbersAndPunctuation)
                        .textFieldStyle(.roundedBorder)
                    TextField("Longitude", text: $longitude)
                        .keyboardType(.numbersAndPunctuation)
                        .textFieldStyle(.roundedBorder)
                    Spacer()
                }
                .padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(cancelTitle) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saveTitle) { onSave() }
                }
            }
        }
    }
}

private struct SingleFieldEditorSheet: View {
    let title: String
    let message: String
    @Binding var value: String
    let keyboardType: UIKeyboardType
    let saveTitle: String
    let cancelTitle: String
    let onSave: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.backgroundGradient(for: colorScheme)
                    .ignoresSafeArea()
                VStack(alignment: .leading, spacing: 12) {
                    Text(title)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                    Text(message)
                        .font(.system(size: 14))
                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                    TextField("", text: $value)
                        .keyboardType(keyboardType)
                        .textFieldStyle(.roundedBorder)
                    Spacer()
                }
                .padding(24)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(cancelTitle) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saveTitle) { onSave() }
                }
            }
        }
    }
}

private struct ScreenHeader: View {
    let title: String
    let subtitle: String?
    let onBack: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                    .frame(width: 48, height: 48)
            }
            .buttonStyle(.plain)
            .padding(.bottom, 8)

            Text(title)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(AppTheme.onSurface(for: colorScheme))
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                    .padding(.top, 4)
            }
        }
    }
}

private struct SectionCard<Content: View>: View {
    let background: Color?
    let borderColor: Color?
    let lineWidth: CGFloat
    @ViewBuilder var content: Content
    @Environment(\.colorScheme) private var colorScheme

    init(background: Color? = nil, borderColor: Color? = nil, lineWidth: CGFloat = 1, @ViewBuilder content: () -> Content) {
        self.background = background
        self.borderColor = borderColor
        self.lineWidth = lineWidth
        self.content = content()
    }

    var body: some View {
        let card = VStack(alignment: .leading, spacing: 0) {
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)

        if #available(iOS 26.0, *), background == nil, borderColor == nil {
            card.glassEffect(.regular, in: .rect(cornerRadius: 20))
        } else {
            card.background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(background ?? AppTheme.surfaceCard(for: colorScheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(borderColor ?? AppTheme.outline(for: colorScheme), lineWidth: lineWidth)
                    )
            )
        }
    }
}

private struct SectionTitle: View {
    let text: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text(text)
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(AppTheme.onSurface(for: colorScheme))
    }
}

private struct AccentCaption: View {
    let text: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(AppTheme.primary(for: colorScheme))
    }
}

private struct AboutMetadataRow: View {
    let title: String
    let value: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
            Text(value)
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                .textSelection(.enabled)
        }
    }
}

private struct ToggleRow: View {
    let title: String
    let help: String
    @Binding var isOn: Bool
    var isEnabled: Bool = true
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Toggle(isOn: $isOn) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: 14))
                    .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                Text(help)
                    .font(.system(size: 12))
                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
            }
        }
        .tint(AppTheme.primary(for: colorScheme))
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.7)
    }
}

private struct SelectionButton: View {
    let title: String
    let selected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selected ? AppTheme.primary(for: colorScheme) : AppTheme.onSurfaceVariant(for: colorScheme))
                Text(title)
                    .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                Spacer()
            }
            .font(.system(size: 14))
        }
        .buttonStyle(.plain)
    }
}

private struct NavigationCard: View {
    let title: String
    let help: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        SectionCard {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    SectionTitle(text: title)
                    Text(help)
                        .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                        .font(.system(size: 12))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
            }
        }
    }
}

private struct DebugActionButton: View {
    let title: String
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(title, action: action)
            .buttonStyle(.bordered)
            .tint(AppTheme.primary(for: colorScheme))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CompactInfoCard: View {
    let title: String
    let value: String
    let action: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11))
                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                Text(value)
                    .font(.system(size: 21, weight: .bold, design: .monospaced))
                    .foregroundStyle(AppTheme.onSurface(for: colorScheme))
            }
            .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
            .padding(16)
            .adaptiveGlassCard(for: colorScheme)
        }
        .buttonStyle(.plain)
    }
}

private extension View {
    @ViewBuilder
    func adaptiveGlassCard(for colorScheme: ColorScheme) -> some View {
        if #available(iOS 26.0, *) {
            glassEffect(.regular.interactive(), in: .rect(cornerRadius: 20))
        } else {
            background(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(AppTheme.surfaceCard(for: colorScheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(AppTheme.outline(for: colorScheme), lineWidth: 1)
                    )
            )
        }
    }
}

@MainActor
private func okTitle(for model: AppModel) -> String {
    model.text("dialog_ok")
}

@MainActor
private func cancelTitle(for model: AppModel) -> String {
    model.text("dialog_cancel")
}

@MainActor
private func channelLabel(for model: AppModel) -> String {
    switch model.developmentChannelText.lowercased() {
    case "intdev":
        return model.text("about_dev_channel_value_intdev")
    case "beta":
        return model.text("about_dev_channel_value_beta")
    case "stable":
        return model.text("about_dev_channel_value_stable")
    default:
        return model.text("about_dev_channel_value_unknown")
    }
}

@MainActor
private func channelDescription(for model: AppModel) -> String {
    switch model.developmentChannelText.lowercased() {
    case "intdev":
        return model.text("about_dev_channel_desc_intdev")
    case "beta":
        return model.text("about_dev_channel_desc_dev")
    case "stable":
        return model.text("about_dev_channel_desc_stable")
    default:
        return model.text("about_dev_channel_desc_unknown")
    }
}
