import Testing
import Foundation
@testable import LocationWorkTracker

@Suite("DayRecord")
struct DayRecordTests {

    @Test("normalizedDate strips time components")
    func normalizedDateStripsTime() {
        let now = Date.now
        let normalized = DayRecord.normalizedDate(for: now)
        let components = Calendar.current.dateComponents([.hour, .minute, .second, .nanosecond], from: normalized)
        #expect(components.hour == 0)
        #expect(components.minute == 0)
        #expect(components.second == 0)
    }

    @Test("slotType returns morning for hour < 14")
    func slotTypeMorning() {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        components.hour = 9
        let morning = Calendar.current.date(from: components)!
        #expect(DayRecord.slotType(for: morning) == .morning)
    }

    @Test("slotType returns evening for hour >= 14")
    func slotTypeEvening() {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        components.hour = 20
        let evening = Calendar.current.date(from: components)!
        #expect(DayRecord.slotType(for: evening) == .evening)
    }

    @Test("effectiveState prefers PM reading")
    func effectiveStatePrefersPN() {
        let record = DayRecord(normalizedDate: .now)
        let amReading = LocationReading(
            timestamp: .now, latitude: 37, longitude: -122,
            administrativeArea: "California", country: "United States",
            isoCountryCode: "US", locality: "San Francisco",
            accuracy: 100, source: .backgroundTask, slotType: .morning
        )
        let pmReading = LocationReading(
            timestamp: .now, latitude: 30, longitude: -97,
            administrativeArea: "Texas", country: "United States",
            isoCountryCode: "US", locality: "Austin",
            accuracy: 100, source: .backgroundTask, slotType: .evening
        )
        record.amReading = amReading
        record.pmReading = pmReading
        #expect(record.effectiveState == "Texas")
    }

    @Test("effectiveState falls back to AM when PM is nil")
    func effectiveStateFallsBackToAM() {
        let record = DayRecord(normalizedDate: .now)
        let amReading = LocationReading(
            timestamp: .now, latitude: 37, longitude: -122,
            administrativeArea: "California", country: "United States",
            isoCountryCode: "US", locality: nil,
            accuracy: 100, source: .backgroundTask, slotType: .morning
        )
        record.amReading = amReading
        #expect(record.effectiveState == "California")
    }

    @Test("isDataComplete requires both AM and PM")
    func isDataComplete() {
        let record = DayRecord(normalizedDate: .now)
        #expect(record.isDataComplete == false)
        record.amReading = LocationReading(
            timestamp: .now, latitude: 0, longitude: 0,
            administrativeArea: nil, country: nil, isoCountryCode: nil,
            locality: nil, accuracy: 0, source: .foregroundManual, slotType: .morning
        )
        #expect(record.isDataComplete == false)
        record.pmReading = LocationReading(
            timestamp: .now, latitude: 0, longitude: 0,
            administrativeArea: nil, country: nil, isoCountryCode: nil,
            locality: nil, accuracy: 0, source: .foregroundManual, slotType: .evening
        )
        #expect(record.isDataComplete == true)
    }

    @Test("isInState is case-insensitive")
    func isInStateCaseInsensitive() {
        let record = DayRecord(normalizedDate: .now)
        record.amReading = LocationReading(
            timestamp: .now, latitude: 37, longitude: -122,
            administrativeArea: "California", country: "United States",
            isoCountryCode: "US", locality: nil,
            accuracy: 100, source: .backgroundTask, slotType: .morning
        )
        #expect(record.isInState("california") == true)
        #expect(record.isInState("CALIFORNIA") == true)
        #expect(record.isInState("Texas") == false)
    }
}
