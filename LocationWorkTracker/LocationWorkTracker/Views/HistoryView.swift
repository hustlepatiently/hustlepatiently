import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \DayRecord.normalizedDate, order: .reverse) private var records: [DayRecord]
    @Query(sort: \AppSettings.morningHour) private var settingsArray: [AppSettings]

    private var taxState: String {
        settingsArray.first?.taxStateToTrack ?? "California"
    }

    private var groupedRecords: [(key: String, value: [DayRecord])] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        let grouped = Dictionary(grouping: records) { formatter.string(from: $0.normalizedDate) }
        return grouped.sorted { lhs, rhs in
            // Sort months descending
            let f = DateFormatter()
            f.dateFormat = "MMMM yyyy"
            let lDate = f.date(from: lhs.key) ?? .distantPast
            let rDate = f.date(from: rhs.key) ?? .distantPast
            return lDate > rDate
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if records.isEmpty {
                    ContentUnavailableView(
                        "No Records Yet",
                        systemImage: "calendar.badge.clock",
                        description: Text("Location pings will appear here once recorded.")
                    )
                } else {
                    ForEach(groupedRecords, id: \.key) { section in
                        Section(section.key) {
                            ForEach(section.value) { record in
                                NavigationLink(destination: DayDetailView(record: record)) {
                                    DayRowView(record: record, taxState: taxState)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
        }
    }
}

struct DayRowView: View {
    let record: DayRecord
    let taxState: String

    private var dateText: String {
        let f = DateFormatter()
        f.dateFormat = "EEE, MMM d"
        return f.string(from: record.normalizedDate)
    }

    var body: some View {
        HStack(spacing: 12) {
            // State indicator dot
            Circle()
                .fill(record.isInState(taxState) ? Color.orange : Color.blue)
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(dateText)
                    .font(.subheadline.bold())
                Text(record.effectiveState ?? "No location recorded")
                    .font(.caption)
                    .foregroundStyle(record.effectiveState == nil ? .secondary : .primary)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(record.isWorkDay ? "Working" : "Day Off")
                    .font(.caption.bold())
                    .foregroundStyle(record.isWorkDay ? .blue : .green)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(
                        (record.isWorkDay ? Color.blue : Color.green).opacity(0.12),
                        in: Capsule()
                    )

                if !record.isDataComplete {
                    Label("Incomplete", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
            }
        }
        .padding(.vertical, 2)
    }
}
