import Foundation
import SwiftData

@Model
final class DayRecord {
    var id: UUID
    // Midnight local time — unique key per calendar day
    var normalizedDate: Date
    var isWorkDay: Bool
    var notes: String?

    @Relationship(deleteRule: .cascade)
    var amReading: LocationReading?

    @Relationship(deleteRule: .cascade)
    var pmReading: LocationReading?

    init(normalizedDate: Date, isWorkDay: Bool = true) {
        self.id = UUID()
        self.normalizedDate = normalizedDate
        self.isWorkDay = isWorkDay
    }

    // Prefer PM reading; fall back to AM for the "where were you today" answer
    var effectiveState: String? {
        pmReading?.administrativeArea ?? amReading?.administrativeArea
    }

    var effectiveCountry: String? {
        pmReading?.country ?? amReading?.country
    }

    var isDataComplete: Bool {
        amReading != nil && pmReading != nil
    }

    func isInState(_ state: String) -> Bool {
        effectiveState?.lowercased() == state.lowercased()
    }
}

extension DayRecord {
    static func normalizedDate(for date: Date = .now) -> Date {
        Calendar.current.startOfDay(for: date)
    }

    static func slotType(for date: Date = .now) -> LocationReading.SlotType {
        Calendar.current.component(.hour, from: date) < 14 ? .morning : .evening
    }
}
