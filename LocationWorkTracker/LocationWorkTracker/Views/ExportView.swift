import SwiftUI
import SwiftData

struct ExportView: View {
    @Query(sort: \DayRecord.normalizedDate, order: .reverse) private var records: [DayRecord]
    @Query(sort: \AppSettings.morningHour) private var settingsArray: [AppSettings]

    @State private var selectedYear = Calendar.current.component(.year, from: .now)
    @State private var csvContent: String?
    @State private var showShareSheet = false

    private var taxState: String {
        settingsArray.first?.taxStateToTrack ?? "California"
    }

    private var exportService: ExportService {
        ExportService(taxStateToTrack: taxState)
    }

    private var availableYears: [Int] {
        let years = exportService.availableYears(from: records)
        let currentYear = Calendar.current.component(.year, from: .now)
        return years.isEmpty ? [currentYear] : years
    }

    private var summary: TaxYearSummary {
        exportService.generateSummary(for: selectedYear, records: records)
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Tax Year") {
                    Picker("Year", selection: $selectedYear) {
                        ForEach(availableYears, id: \.self) { year in
                            Text(String(year)).tag(year)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("California Tax Summary") {
                    summaryRow("Total Tracked Days", value: summary.totalTrackedDays)
                    summaryRow("\(taxState) Days (any)", value: summary.californiaDays)
                    summaryRow("Work Days in \(taxState)", value: summary.workDaysInCalifornia)
                    summaryRow("Work Days Outside \(taxState)", value: summary.workDaysOutsideCalifornia)
                    summaryRow("Total Work Days", value: summary.totalWorkDays)
                    summaryRow("Non-Work Days", value: summary.nonWorkDays)
                    if summary.incompleteDataDays > 0 {
                        summaryRow("⚠︎ Days With Missing Data", value: summary.incompleteDataDays, color: .orange)
                    }
                }

                Section("Apportionment Ratio") {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("CA Work Days / Total Work Days")
                                .font(.subheadline)
                            Spacer()
                            Text(summary.apportionmentPercentage)
                                .font(.title2.bold())
                                .foregroundStyle(.orange)
                        }
                        Text("Multiply your total annual income by this ratio to estimate California-source income for Form 540NR.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }

                Section("Export") {
                    Button {
                        generateAndShare()
                    } label: {
                        Label("Export CSV for \(selectedYear)", systemImage: "square.and.arrow.up")
                    }
                }
            }
            .navigationTitle("Tax Export")
            .sheet(isPresented: $showShareSheet) {
                if let csv = csvContent {
                    ShareSheet(items: [csv])
                }
            }
        }
    }

    private func summaryRow(_ label: String, value: Int, color: Color = .primary) -> some View {
        LabeledContent(label) {
            Text("\(value)")
                .foregroundStyle(color)
                .bold()
        }
    }

    private func generateAndShare() {
        csvContent = exportService.generateCSV(for: selectedYear, records: records)
        showShareSheet = true
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uvc: UIActivityViewController, context: Context) {}
}
