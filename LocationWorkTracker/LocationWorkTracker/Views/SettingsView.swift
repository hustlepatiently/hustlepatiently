import SwiftUI
import SwiftData
import CoreLocation

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var settingsArray: [AppSettings]

    @State private var locationStatus: CLAuthorizationStatus = .notDetermined
    @State private var notificationsGranted = false

    private var settings: AppSettings {
        if let existing = settingsArray.first { return existing }
        let s = AppSettings()
        modelContext.insert(s)
        return s
    }

    var body: some View {
        List {
            Section("Permissions") {
                permissionRow(
                    title: "Location",
                    detail: locationStatusText,
                    isOk: locationStatus == .authorizedAlways,
                    warningText: locationStatus == .authorizedWhenInUse
                        ? "Enable \"Always\" for automatic background pings"
                        : locationStatus == .denied ? "Denied — enable in iOS Settings" : nil
                )

                permissionRow(
                    title: "Notifications",
                    detail: notificationsGranted ? "Enabled" : "Not enabled",
                    isOk: notificationsGranted,
                    warningText: notificationsGranted ? nil : "Used for missed-ping reminders"
                )

                Button("Open iOS Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                .foregroundStyle(.blue)
            }

            Section("Ping Schedule") {
                DatePicker(
                    "Morning Ping",
                    selection: Binding(
                        get: { timeDate(hour: settings.morningHour, minute: settings.morningMinute) },
                        set: { settings.morningHour = Calendar.current.component(.hour, from: $0)
                               settings.morningMinute = Calendar.current.component(.minute, from: $0)
                               save() }
                    ),
                    displayedComponents: .hourAndMinute
                )

                DatePicker(
                    "Evening Ping",
                    selection: Binding(
                        get: { timeDate(hour: settings.eveningHour, minute: settings.eveningMinute) },
                        set: { settings.eveningHour = Calendar.current.component(.hour, from: $0)
                               settings.eveningMinute = Calendar.current.component(.minute, from: $0)
                               save() }
                    ),
                    displayedComponents: .hourAndMinute
                )
            }

            Section("Tax Configuration") {
                LabeledContent("Home State") {
                    TextField("Texas", text: Binding(
                        get: { settings.homeState },
                        set: { settings.homeState = $0; save() }
                    ))
                    .multilineTextAlignment(.trailing)
                }

                LabeledContent("Tax State to Track") {
                    TextField("California", text: Binding(
                        get: { settings.taxStateToTrack },
                        set: { settings.taxStateToTrack = $0; save() }
                    ))
                    .multilineTextAlignment(.trailing)
                }
            }

            #if DEBUG
            Section("Developer") {
                Button("Simulate Background Ping") {
                    simulatePing()
                }
                .foregroundStyle(.orange)
            }
            #endif
        }
        .navigationTitle("Settings")
        .task {
            locationStatus = await LocationService.shared.authorizationStatus
            notificationsGranted = await NotificationService.shared.isAuthorized
        }
    }

    private var locationStatusText: String {
        switch locationStatus {
        case .notDetermined: return "Not requested"
        case .restricted: return "Restricted"
        case .denied: return "Denied"
        case .authorizedWhenInUse: return "When In Use (limited)"
        case .authorizedAlways: return "Always (full)"
        @unknown default: return "Unknown"
        }
    }

    private func permissionRow(title: String, detail: String, isOk: Bool, warningText: String?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(title, systemImage: isOk ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                    .foregroundStyle(isOk ? .green : .orange)
                Spacer()
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let warning = warningText {
                Text(warning)
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
    }

    private func timeDate(hour: Int, minute: Int) -> Date {
        var components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components) ?? .now
    }

    private func save() {
        try? modelContext.save()
        BackgroundTaskService.shared.scheduleNextPing()
    }

    #if DEBUG
    private func simulatePing() {
        Task {
            let slot = DayRecord.slotType()
            if let reading = try? await LocationService.shared.fetchAndCreateReading(slotType: slot, source: .foregroundManual) {
                let context = ModelContext(modelContext.container)
                context.insert(reading)
                let today = DayRecord.normalizedDate()
                let descriptor = SwiftData.FetchDescriptor<DayRecord>(predicate: #Predicate { $0.normalizedDate == today })
                let record = (try? context.fetch(descriptor).first) ?? {
                    let r = DayRecord(normalizedDate: today)
                    context.insert(r)
                    return r
                }()
                switch slot {
                case .morning: record.amReading = reading
                case .evening: record.pmReading = reading
                }
                try? context.save()
            }
        }
    }
    #endif
}
