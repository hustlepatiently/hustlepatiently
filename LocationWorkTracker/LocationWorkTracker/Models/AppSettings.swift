import Foundation
import SwiftData

@Model
final class AppSettings {
    var id: UUID
    var morningHour: Int
    var morningMinute: Int
    var eveningHour: Int
    var eveningMinute: Int
    var homeState: String
    var taxStateToTrack: String
    var notificationsEnabled: Bool
    var lastScheduledPingDate: Date?

    init(
        morningHour: Int = 8,
        morningMinute: Int = 0,
        eveningHour: Int = 20,
        eveningMinute: Int = 0,
        homeState: String = "Texas",
        taxStateToTrack: String = "California",
        notificationsEnabled: Bool = true
    ) {
        self.id = UUID()
        self.morningHour = morningHour
        self.morningMinute = morningMinute
        self.eveningHour = eveningHour
        self.eveningMinute = eveningMinute
        self.homeState = homeState
        self.taxStateToTrack = taxStateToTrack
        self.notificationsEnabled = notificationsEnabled
    }

    func nextPingDate(after date: Date = .now) -> Date {
        let cal = Calendar.current
        let hour = cal.component(.hour, from: date)
        let minute = cal.component(.minute, from: date)
        let currentMinutes = hour * 60 + minute
        let morningMinutes = morningHour * 60 + morningMinute
        let eveningMinutes = eveningHour * 60 + eveningMinute

        var components = cal.dateComponents([.year, .month, .day], from: date)

        if currentMinutes < morningMinutes {
            components.hour = morningHour
            components.minute = morningMinute
        } else if currentMinutes < eveningMinutes {
            components.hour = eveningHour
            components.minute = eveningMinute
        } else {
            // Both windows passed today — schedule for morning tomorrow
            let tomorrow = cal.date(byAdding: .day, value: 1, to: date)!
            var tomorrowComponents = cal.dateComponents([.year, .month, .day], from: tomorrow)
            tomorrowComponents.hour = morningHour
            tomorrowComponents.minute = morningMinute
            return cal.date(from: tomorrowComponents) ?? date.addingTimeInterval(3600)
        }

        return cal.date(from: components) ?? date.addingTimeInterval(3600)
    }
}
