import Foundation

struct TaxYearSummary {
    let year: Int
    let totalTrackedDays: Int
    let californiaDays: Int
    let workDaysInCalifornia: Int
    let workDaysOutsideCalifornia: Int
    let nonWorkDays: Int
    let incompleteDataDays: Int

    var totalWorkDays: Int { workDaysInCalifornia + workDaysOutsideCalifornia }

    var apportionmentRatio: Double {
        guard totalWorkDays > 0 else { return 0 }
        return Double(workDaysInCalifornia) / Double(totalWorkDays)
    }

    var apportionmentPercentage: String {
        String(format: "%.1f%%", apportionmentRatio * 100)
    }
}

struct ExportService {
    let taxStateToTrack: String

    init(taxStateToTrack: String = "California") {
        self.taxStateToTrack = taxStateToTrack
    }

    func generateSummary(for year: Int, records: [DayRecord]) -> TaxYearSummary {
        let yearRecords = records.filter {
            Calendar.current.component(.year, from: $0.normalizedDate) == year
        }

        var californiaDays = 0
        var workDaysInCA = 0
        var workDaysOutsideCA = 0
        var nonWorkDays = 0
        var incomplete = 0

        for record in yearRecords {
            let inCA = record.isInState(taxStateToTrack)
            if inCA { californiaDays += 1 }

            if !record.isDataComplete { incomplete += 1 }

            if record.isWorkDay {
                if inCA { workDaysInCA += 1 } else { workDaysOutsideCA += 1 }
            } else {
                nonWorkDays += 1
            }
        }

        return TaxYearSummary(
            year: year,
            totalTrackedDays: yearRecords.count,
            californiaDays: californiaDays,
            workDaysInCalifornia: workDaysInCA,
            workDaysOutsideCalifornia: workDaysOutsideCA,
            nonWorkDays: nonWorkDays,
            incompleteDataDays: incomplete
        )
    }

    func generateCSV(for year: Int, records: [DayRecord]) -> String {
        let yearRecords = records
            .filter { Calendar.current.component(.year, from: $0.normalizedDate) == year }
            .sorted { $0.normalizedDate < $1.normalizedDate }

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "HH:mm"

        var rows: [String] = [
            "Date,AM State,AM Country,AM Time,PM State,PM Country,PM Time,Working,Notes,Data Complete"
        ]

        for record in yearRecords {
            let date = dateFormatter.string(from: record.normalizedDate)
            let amState = record.amReading?.administrativeArea ?? ""
            let amCountry = record.amReading?.country ?? ""
            let amTime = record.amReading.map { timeFormatter.string(from: $0.timestamp) } ?? ""
            let pmState = record.pmReading?.administrativeArea ?? ""
            let pmCountry = record.pmReading?.country ?? ""
            let pmTime = record.pmReading.map { timeFormatter.string(from: $0.timestamp) } ?? ""
            let working = record.isWorkDay ? "Yes" : "No"
            let notes = record.notes.map { "\"\($0.replacingOccurrences(of: "\"", with: "\"\""))\"" } ?? ""
            let complete = record.isDataComplete ? "Yes" : "No"

            rows.append("\(date),\(amState),\(amCountry),\(amTime),\(pmState),\(pmCountry),\(pmTime),\(working),\(notes),\(complete)")
        }

        return rows.joined(separator: "\n")
    }

    func availableYears(from records: [DayRecord]) -> [Int] {
        let years = Set(records.map { Calendar.current.component(.year, from: $0.normalizedDate) })
        return years.sorted(by: >)
    }
}
