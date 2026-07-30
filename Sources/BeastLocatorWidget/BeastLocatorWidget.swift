import SwiftUI
import UIKit
import WidgetKit
import BeastLocatorShared
#if canImport(ActivityKit)
import ActivityKit
#endif

private struct WidgetLocalizer {
    private let store = SharedStore.shared
    private let bundle = WidgetResources.bundle

    var language: SupportedLanguage {
        SupportedLanguage.resolve(
            allowNonJapanese: store.nonJapaneseLanguageEnabled,
            preferredLanguages: Locale.preferredLanguages
        )
    }

    var locale: Locale {
        switch language {
        case .japanese:
            return Locale(identifier: "ja_JP")
        case .english:
            return Locale(identifier: "en_US")
        case .simplifiedChinese:
            return Locale(identifier: "zh_CN")
        }
    }

    func text(_ key: String) -> String {
        bundleForLanguage.localizedString(forKey: key, value: nil, table: "Localizable")
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        String(format: text(key), locale: locale, arguments: arguments)
    }

    private var bundleForLanguage: Bundle {
        guard let path = bundle.path(forResource: language.rawValue, ofType: "lproj"),
              let localized = Bundle(path: path) else {
            return bundle
        }
        return localized
    }
}

private struct WidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

private struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> WidgetEntry {
        WidgetEntry(date: .now, snapshot: SharedStore.shared.makeWidgetSnapshot())
    }

    func getSnapshot(in context: Context, completion: @escaping (WidgetEntry) -> Void) {
        completion(WidgetEntry(date: .now, snapshot: SharedStore.shared.makeWidgetSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WidgetEntry>) -> Void) {
        let entry = WidgetEntry(date: .now, snapshot: SharedStore.shared.makeWidgetSnapshot())
        completion(Timeline(entries: [entry], policy: .after(.now.addingTimeInterval(5 * 60))))
    }
}

@main
struct BeastLocatorWidgetBundle: WidgetBundle {
    var body: some Widget {
        BeastLocatorSmallWidget()
        BeastLocatorMediumWidget()
        if #available(iOS 16.1, *) {
            BeastLocatorLiveActivity()
        }
    }
}

struct BeastLocatorSmallWidget: Widget {
    private let localizer = WidgetLocalizer()

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppConstants.widgetSmallKind, provider: Provider()) { entry in
            WidgetContentView(entry: entry, family: .systemSmall)
        }
        .configurationDisplayName(localizer.text("app_name"))
        .description(localizer.text("widget_description_small"))
        .supportedFamilies([.systemSmall])
    }
}

struct BeastLocatorMediumWidget: Widget {
    private let localizer = WidgetLocalizer()

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppConstants.widgetMediumKind, provider: Provider()) { entry in
            WidgetContentView(entry: entry, family: .systemMedium)
        }
        .configurationDisplayName(localizer.text("app_name"))
        .description(localizer.text("widget_description_large"))
        .supportedFamilies([.systemMedium])
    }
}

private struct WidgetContentView: View {
    let entry: WidgetEntry
    let family: WidgetFamily

    private let localizer = WidgetLocalizer()
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let distanceText = resolvedDistanceText
        let titleText = resolvedTitleText
        let isArrived = entry.snapshot.destinationAnswered

        ZStack {
            RoundedRectangle(cornerRadius: family == .systemSmall ? 20 : 24, style: .continuous)
                .fill(backgroundColor)

            if family == .systemSmall {
                VStack(spacing: 8) {
                    arrowOrParty
                    Text(isArrived ? localizer.text("widget_arrival_short") : distanceText)
                        .font(.system(size: 17, weight: .bold, design: .monospaced))
                        .foregroundStyle(foregroundColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .padding(12)
            } else {
                HStack(spacing: 14) {
                    arrowOrParty
                        .frame(width: 52, height: 52)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(titleText)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(secondaryForegroundColor)
                            .lineLimit(1)
                        Text(isArrived ? localizer.text("widget_arrival_short") : distanceText)
                            .font(.system(size: 24, weight: .bold, design: .monospaced))
                            .foregroundStyle(foregroundColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    Spacer(minLength: 0)
                }
                .padding(16)
            }
        }
        .widgetBackground(backgroundColor)
    }

    private var arrowOrParty: some View {
        Group {
            if entry.snapshot.destinationAnswered {
                Text(localizer.text("widget_arrival_celebration"))
                    .font(.system(size: family == .systemSmall ? 28 : 34))
            } else {
                WidgetResourceImage(name: "yjsnpi")
                    .scaledToFit()
                    .rotationEffect(.degrees(displayRotation))
            }
        }
    }

    private var displayRotation: Double {
        guard let location = entry.snapshot.currentLocation else { return 0 }
        guard let bearing = GeoMath.safeBearingDegrees(from: location, to: entry.snapshot.destination) else {
            return 0
        }
        let displayBearing: Double
        if entry.snapshot.widgetBearingMode == .relative, let heading = entry.snapshot.lastKnownHeading {
            displayBearing = GeoMath.normalizeTo360(bearing - heading)
        } else {
            displayBearing = bearing
        }
        let normalized = GeoMath.normalizeTo360(
            displayBearing - AppConstants.pointerImageTipBearingDegrees
        )
        return normalized.isFinite ? normalized : 0
    }

    private var resolvedDistanceText: String {
        guard let currentLocation = entry.snapshot.currentLocation else {
            return localizer.text("widget_waiting_location")
        }
        guard let distance = GeoMath.safeDistanceMeters(from: currentLocation, to: entry.snapshot.destination) else {
            return localizer.text("widget_waiting_location")
        }
        return GeoMath.formattedWidgetDistanceValue(distance)
    }

    private var resolvedTitleText: String {
        guard let currentLocation = entry.snapshot.currentLocation else {
            return localizer.text("widget_waiting_location")
        }
        guard let bearing = GeoMath.safeBearingDegrees(from: currentLocation, to: entry.snapshot.destination) else {
            return localizer.text("widget_waiting_location")
        }
        return localizer.format("direction_label", GeoMath.cardinalFromBearing(bearing))
    }

    private var backgroundColor: Color {
        colorScheme == .dark ? Color(hex: 0x0F172A) : Color(hex: 0xF6FAFF)
    }

    private var foregroundColor: Color {
        colorScheme == .dark ? Color(hex: 0xF8FAFC) : Color(hex: 0x0F172A)
    }

    private var secondaryForegroundColor: Color {
        colorScheme == .dark ? Color(hex: 0xCBD5E1) : Color(hex: 0x334155)
    }
}

#if canImport(ActivityKit)
@available(iOS 16.1, *)
struct BeastLocatorLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ApproachProgressAttributes.self) { context in
            LiveActivityContentView(state: context.state)
                .activityBackgroundTint(Color(hex: 0x0057D8))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    WidgetResourceImage(name: "yjsnpi")
                        .scaledToFit()
                        .frame(width: 28, height: 28)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(context.state.progressPercent)%")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    LiveActivityContentView(state: context.state)
                }
            } compactLeading: {
                WidgetResourceImage(name: "yjsnpi")
                    .scaledToFit()
            } compactTrailing: {
                Text("\(context.state.progressPercent)%")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
            } minimal: {
                Text("\(context.state.progressPercent)%")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
            }
        }
    }
}

@available(iOS 16.1, *)
private struct LiveActivityContentView: View {
    let state: ApproachProgressAttributes.ContentState
    private let localizer = WidgetLocalizer()

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(localizer.text("live_update_toggle"))
                .font(.system(size: 13, weight: .semibold))
            Text(GeoMath.formattedDistanceValue(state.remainingMeters))
                .font(.system(size: 24, weight: .bold, design: .monospaced))
            ProgressView(value: Double(state.progressPercent), total: 100)
                .tint(.white)
        }
        .foregroundStyle(.white)
        .padding(.vertical, 8)
    }
}
#endif

private extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

private extension View {
    @ViewBuilder
    func widgetBackground(_ color: Color) -> some View {
        if #available(iOS 17.0, *) {
            self.containerBackground(color, for: .widget)
        } else {
            self.background(color)
        }
    }
}

private enum WidgetResources {
    static let bundle: Bundle = {
        resolveBundle(named: "BeastLocator_BeastLocatorWidget") ?? .main
    }()

    static func image(named name: String) -> UIImage? {
        UIImage(named: name, in: bundle, compatibleWith: nil)
            ?? loadImage(named: name, bundle: bundle)
            ?? UIImage(named: name, in: .main, compatibleWith: nil)
            ?? loadImage(named: name, bundle: .main)
    }

    private static func loadImage(named name: String, bundle: Bundle) -> UIImage? {
        for fileExtension in ["png", "jpg", "jpeg"] {
            if let path = bundle.path(forResource: name, ofType: fileExtension),
               let image = UIImage(contentsOfFile: path) {
                return image
            }
        }
        return nil
    }

    private static func resolveBundle(named name: String) -> Bundle? {
        let directURLs = rootBundles.flatMap { root in
            [
                root.resourceURL?.appendingPathComponent("\(name).bundle"),
                root.bundleURL.appendingPathComponent("\(name).bundle"),
                root.builtInPlugInsURL?.appendingPathComponent("\(name).bundle"),
                root.privateFrameworksURL?.appendingPathComponent("\(name).bundle"),
            ]
        }

        for url in directURLs.compactMap({ $0 }) {
            if let bundle = Bundle(url: url) {
                return bundle
            }
        }

        for root in rootBundles {
            if let enumerator = FileManager.default.enumerator(
                at: root.bundleURL,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            ) {
                for case let url as URL in enumerator {
                    guard url.lastPathComponent == "\(name).bundle" else { continue }
                    if let bundle = Bundle(url: url) {
                        return bundle
                    }
                }
            }
        }

        return nil
    }

    private static var rootBundles: [Bundle] {
        var seen = Set<URL>()
        var bundles: [Bundle] = []
        for bundle in [Bundle(for: WidgetBundleProbe.self), Bundle.main] {
            let url = bundle.bundleURL.standardizedFileURL.resolvingSymlinksInPath()
            if seen.insert(url).inserted {
                bundles.append(bundle)
            }
        }
        return bundles
    }
}

private final class WidgetBundleProbe {}

private struct WidgetResourceImage: View {
    let name: String

    var body: some View {
        Group {
            if let image = WidgetResources.image(named: name) {
                Image(uiImage: image)
                    .resizable()
                    .renderingMode(.original)
            } else {
                Color.clear
            }
        }
    }
}
