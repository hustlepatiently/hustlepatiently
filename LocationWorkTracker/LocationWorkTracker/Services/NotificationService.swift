import UserNotifications
import Foundation

final class NotificationService {
    static let shared = NotificationService()
    private init() {}

    func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let (granted, _) = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? (false, nil)
        return granted
    }

    var isAuthorized: Bool {
        get async {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            return settings.authorizationStatus == .authorized
        }
    }

    func scheduleMissedReadingReminder(for date: Date, slot: LocationReading.SlotType) {
        let id = notificationId(for: date, slot: slot)
        let content = UNMutableNotificationContent()
        content.title = "Location not recorded"
        content.body = slot == .morning
            ? "Open the app to log your morning location for tax tracking."
            : "Open the app to log your evening location for tax tracking."
        content.sound = .default

        // Fire in 30 minutes from now
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 30 * 60, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    func cancelReminder(for date: Date, slot: LocationReading.SlotType) {
        let id = notificationId(for: date, slot: slot)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }

    private func notificationId(for date: Date, slot: LocationReading.SlotType) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "missed-\(slot.rawValue)-\(formatter.string(from: date))"
    }
}
