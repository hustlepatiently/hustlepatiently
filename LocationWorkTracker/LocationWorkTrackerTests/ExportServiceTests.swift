import Testing
import Foundation
@testable import LocationWorkTracker

@Suite("ExportService")
struct ExportServiceTests {
    private let service = ExportService(taxStateToTrack: "California")
    private let year = 2025

    private func makeRecord(date: Date, isWorkDay: Bool, state: String?) -> DayRecord {
        let record = DayRecord(normalizedDate: DayRecord.normalizedDate(for: date), isWorkDay: isWorkDay)
        if let state {
            record.amReading = LocationReading(
                timestamp: date,
                latitude: 0, longitude: 0,
                administrativeArea: state,
                country: "United States",
                isoCountryCode: "US",
                locality: nil,
                accuracy: 100,
                source: .backgroundTask,
                slotType: .morning
            )
        }
        return record
    }

    private func date(_ month: Int, _ day: Int) -> Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day))!
    }

    @Test("apportionmentRatio is zero when no work days")
    func ratioZeroWithNoWorkDays() {
        let records = [
            makeRecord(date: date(1, 1), isWorkDay: false, state: "California"),
            makeRecord(date: date(1, 2), isWorkDay: false, state: "Texas")
        ]
        let summary = service.generateSummary(for: year, records: records)
        #expect(summary.apportionmentRatio == 0)
    }

    @Test("apportionmentRatio is 1.0 when all work days are in California")
    func ratioOneAllCA() {
        let records = [
            makeRecord(date: date(1, 1), isWorkDay: true, state: "California"),
            makeRecord(date: date(1, 2), isWorkDay: true, state: "California")
        ]
        let summary = service.generateSummary(for: year, records: records)
        #expect(summary.apportionmentRatio == 1.0)
    }

    @Test("apportionmentRatio is 0.5 for half CA work days")
    func ratioHalf() {
        let records = [
            makeRecord(date: date(1, 1), isWorkDay: true, state: "California"),
            makeRecord(date: date(1, 2), isWorkDay: true, state: "Texas"),
            makeRecord(date: date(1, 3), isWorkDay: false, state: "California")
        ]
        let summary = service.generateSummary(for: year, records: records)
        #expect(summary.workDaysInCalifornia == 1)
        #expect(summary.workDaysOutsideCalifornia == 1)
        #expect(summary.nonWorkDays == 1)
        #expect(summary.apportionmentRatio == 0.5)
    }

    @Test("generateCSV includes header row")
    func csvHasHeader() {
        let csv = service.generateCSV(for: year, records: [])
        let firstLine = csv.components(separatedBy: "\n").first ?? ""
        #expect(firstLine.contains("Date"))
        #expect(firstLine.contains("AM State"))
        #expect(firstLine.contains("Working"))
        #expect(firstLine.contains("Data Complete"))
    }

    @Test("generateCSV marks incomplete rows correctly")
    func csvMarksIncomplete() {
        let record = makeRecord(date: date(3, 15), isWorkDay: true, state: "California")
        // Only AM reading, no PM → incomplete
        let csv = service.generateCSV(for: year, records: [record])
        let dataLine = csv.components(separatedBy: "\n").dropFirst().first ?? ""
        #expect(dataLine.contains("No"))  // Data Complete = No
    }

    @Test("availableYears returns sorted descending")
    func availableYearsSorted() {
        let records = [
            makeRecord(date: date(1, 1), isWorkDay: true, state: "California"),
            makeRecord(date: Calendar.current.date(from: DateComponents(year: 2024, month: 6, day: 1))!, isWorkDay: true, state: "Texas")
        ]
        let years = service.availableYears(from: records)
        #expect(years.first == 2025)
        #expect(years.last == 2024)
    }
}
