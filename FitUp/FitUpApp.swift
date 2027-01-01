import SwiftUI
import UserNotifications

@main
struct FitUpApp: App {
    @UIApplicationDelegateAdaptor private var appDelegate: AppDelegate

    var body: some Scene {
        WindowGroup {
            RootView().environment(GameStore.shared)
        }
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate {
    private let notificationDelegate = NotificationDelegate()

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Must be set before launch ends, or a tap on "Done" is lost when the app was closed.
        UNUserNotificationCenter.current().delegate = notificationDelegate
        ReminderCenter.shared.registerCategories()
        GameStore.shared.syncReminders()
        return true
    }
}
