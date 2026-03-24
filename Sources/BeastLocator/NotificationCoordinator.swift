import Foundation
import UserNotifications
#if ENABLE_WIDGET_KIT
import WidgetKit
#endif
import BeastLocatorShared
#if ENABLE_ACTIVITY_KIT
import ActivityKit
#endif

@MainActor
final class NotificationCoordinator: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()
    private let localizer = AppLocalizer(store: .shared)

    #if ENABLE_ACTIVITY_KIT
    @available(iOS 16.1, *)
    private var currentActivity: Activity<ApproachProgressAttributes>? {
        Activity<ApproachProgressAttributes>.activities.first
    }
    #endif

    override init() {
        super.init()
        center.delegate = self
    }

    func requestAuthorization() async {
        _ = try? await center.requestAuthorization(options: [.alert, .badge, .sound])
    }

    func showArrivalNotification(body: String) {
        let content = UNMutableNotificationContent()
        content.title = localizer.text("notification_title")
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(
            identifier: "beastlocator.arrival",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        center.add(request)
    }

    func updateWidgets() {
        #if ENABLE_WIDGET_KIT
        guard AppRuntime.supportsWidgets, !AppRuntime.isHostedByAnotherApp else { return }
        WidgetCenter.shared.reloadAllTimelines()
        #endif
    }

    func endApproachActivity() {
        #if ENABLE_ACTIVITY_KIT
        if #available(iOS 16.1, *),
           AppRuntime.supportsLiveActivities,
           !AppRuntime.isHostedByAnotherApp {
            Task {
                for activity in Activity<ApproachProgressAttributes>.activities {
                    await activity.end(nil, dismissalPolicy: .immediate)
                }
            }
        }
        #endif
    }

    func updateApproachActivity(distanceMeters: Double, progressPercent: Int, destination: DestinationCoordinate, isArrived: Bool) {
        #if ENABLE_ACTIVITY_KIT
        guard #available(iOS 16.1, *) else { return }
        guard AppRuntime.supportsLiveActivities else { return }
        guard !AppRuntime.isHostedByAnotherApp else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }

        let contentState = ApproachProgressAttributes.ContentState(
            remainingMeters: distanceMeters,
            progressPercent: progressPercent,
            destinationAnswered: isArrived
        )

        if let activity = currentActivity {
            Task {
                await activity.update(ActivityContent(state: contentState, staleDate: nil))
                if isArrived {
                    await activity.end(ActivityContent(state: contentState, staleDate: nil), dismissalPolicy: .immediate)
                }
            }
            return
        }

        guard !isArrived else { return }
        let attributes = ApproachProgressAttributes(destinationLat: destination.lat, destinationLng: destination.lng)
        do {
            _ = try Activity.request(
                attributes: attributes,
                content: ActivityContent(state: contentState, staleDate: nil)
            )
        } catch {
            return
        }
        #endif
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }
}
