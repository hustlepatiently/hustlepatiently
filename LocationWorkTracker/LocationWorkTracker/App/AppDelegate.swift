import UIKit
import BackgroundTasks

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        // BGTask handlers MUST be registered before the app finishes launching
        BackgroundTaskService.shared.registerHandlers()
        return true
    }

    func applicationDidEnterBackground(_ application: UIApplication) {
        BackgroundTaskService.shared.scheduleNextPing()
    }
}
