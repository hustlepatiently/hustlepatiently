import SwiftUI
import SwiftData

struct StatSummaryCard: View {
    let title: String
    let records: [DayRecord]
    let taxState: String

    private var caWorkDays: Int {
        records.filter { $0.isInState(taxState) && $0.isWorkDay }.count
    }

    private var totalWorkDays: Int {
        records.filter { $0.isWorkDay }.count
    }

    private var outsideDays: Int {
        records.filter { !$0.isInState(taxState) && $0.isWorkDay }.count
    }

    private var ratio: Double {
        guard totalWorkDays > 0 else { return 0 }
        return Double(caWorkDays) / Double(totalWorkDays)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            HStack(spacing: 0) {
                statItem(value: caWorkDays, label: "\(taxState) Work Days", color: .orange)
                Divider().frame(height: 40)
                statItem(value: outsideDays, label: "Other Work Days", color: .blue)
                Divider().frame(height: 40)
                statItem(value: totalWorkDays > 0 ? Int(ratio * 100) : 0,
                         label: "CA Apportionment",
                         color: .purple,
                         suffix: "%")
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func statItem(value: Int, label: String, color: Color, suffix: String = "") -> some View {
        VStack(spacing: 2) {
            Text("\(value)\(suffix)")
                .font(.title3.bold())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}
