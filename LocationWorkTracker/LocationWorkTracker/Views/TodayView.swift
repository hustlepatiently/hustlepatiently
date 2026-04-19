import SwiftUI
import SwiftData
import CoreLocation

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \AppSettings.morningHour) private var settingsArray: [AppSettings]
    @Query private var allRecords: [DayRecord]

    @State private var isPinging = false
    @State private var pingError: String?
    @State private var showPermissionBanner = false

    private var settings: AppSettings {
        settingsArray.first ?? AppSettings()
    }

    private var todayRecord: DayRecord? {
        let today = DayRecord.normalizedDate()
        return allRecords.first { $0.normalizedDate == today }
    }

    private var currentHour: Int {
        Calendar.current.component(.hour, from: .now)
    }

    private var morningWindowPassed: Bool { currentHour >= 14 }
    private var eveningWindowPassed: Bool { currentHour >= 23 }

    private var monthRecords: [DayRecord] {
        let cal = Calendar.current
        let now = Date.now
        return allRecords.filter {
            cal.isDate($0.normalizedDate, equalTo: now, toGranularity: .month)
        }
    }

    private var ytdRecords: [DayRecord] {
        let year = Calendar.current.component(.year, from: .now)
        return allRecords.filter {
            Calendar.current.component(.year, from: $0.normalizedDate) == year
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    if showPermissionBanner {
                        permissionBanner
                    }

                    if let error = pingError {
                        errorBanner(error)
                    }

                    // AM / PM location cards
                    HStack(spacing: 12) {
                        LocationStatusCard(
                            title: "Morning",
                            reading: todayRecord?.amReading,
                            windowPassed: morningWindowPassed
                        ) {
                            pingNow(slot: .morning)
                        }

                        LocationStatusCard(
                            title: "Evening",
                            reading: todayRecord?.pmReading,
                            windowPassed: eveningWindowPassed
                        ) {
                            pingNow(slot: .evening)
                        }
                    }

                    // Work status toggle
                    WorkToggleRow(isWorkDay: Binding(
                        get: { todayRecord?.isWorkDay ?? true },
                        set: { newValue in
                            let record = ensureTodayRecord()
                            record.isWorkDay = newValue
                            try? modelContext.save()
                        }
                    ))

                    // Stats
                    StatSummaryCard(
                        title: "This Month",
                        records: monthRecords,
                        taxState: settings.taxStateToTrack
                    )

                    StatSummaryCard(
                        title: "Year to Date",
                        records: ytdRecords,
                        taxState: settings.taxStateToTrack
                    )
                }
                .padding()
            }
            .navigationTitle(Date.now, style: .date)
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if isPinging {
                        ProgressView()
                    }
                }
            }
            .onAppear {
                checkPermissions()
                checkMissedPings()
            }
        }
    }

    // MARK: - Subviews

    private var permissionBanner: some View {
        HStack {
            Image(systemName: "location.slash.fill")
                .foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 2) {
                Text("Location access limited")
                    .font(.subheadline.bold())
                Text("Enable \"Always\" access for automatic background pings.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(.caption.bold())
        }
        .padding()
        .background(.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 10))
    }

    private func errorBanner(_ message: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.caption)
            Spacer()
            Button("Dismiss") { pingError = nil }
                .font(.caption.bold())
        }
        .padding()
        .background(.red.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Actions

    private func pingNow(slot: LocationReading.SlotType) {
        isPinging = true
        pingError = nil
        Task {
            do {
                let reading = try await LocationService.shared.fetchAndCreateReading(
                    slotType: slot,
                    source: .foregroundManual
                )
                let record = ensureTodayRecord()
                switch slot {
                case .morning: record.amReading = reading
                case .evening: record.pmReading = reading
                }
                modelContext.insert(reading)
                try modelContext.save()
                NotificationService.shared.cancelReminder(for: .now, slot: slot)
            } catch {
                pingError = error.localizedDescription
            }
            isPinging = false
        }
    }

    @discardableResult
    private func ensureTodayRecord() -> DayRecord {
        if let existing = todayRecord { return existing }
        let record = DayRecord(normalizedDate: DayRecord.normalizedDate())
        modelContext.insert(record)
        return record
    }

    private func checkPermissions() {
        Task {
            let status = await LocationService.shared.authorizationStatus
            showPermissionBanner = status != .authorizedAlways
        }
    }

    private func checkMissedPings() {
        let record = todayRecord
        if morningWindowPassed && record?.amReading == nil {
            NotificationService.shared.scheduleMissedReadingReminder(for: .now, slot: .morning)
        }
        if eveningWindowPassed && record?.pmReading == nil {
            NotificationService.shared.scheduleMissedReadingReminder(for: .now, slot: .evening)
        }
    }
}
