import SwiftUI
import SwiftData
import MapKit

struct DayDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var record: DayRecord
    @State private var isPinging = false
    @State private var pingError: String?

    private let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .full
        return f
    }()

    var body: some View {
        List {
            Section("Date") {
                Text(dateFormatter.string(from: record.normalizedDate))
                    .font(.headline)
            }

            Section("Work Status") {
                Toggle("Working today", isOn: $record.isWorkDay)
                    .onChange(of: record.isWorkDay) { _, _ in
                        try? modelContext.save()
                    }
            }

            readingSection(title: "Morning Reading", reading: record.amReading, slot: .morning)
            readingSection(title: "Evening Reading", reading: record.pmReading, slot: .evening)

            Section("Notes") {
                TextField("Add notes…", text: Binding(
                    get: { record.notes ?? "" },
                    set: { record.notes = $0.isEmpty ? nil : $0 }
                ), axis: .vertical)
                .lineLimit(3...)
                .onChange(of: record.notes) { _, _ in
                    try? modelContext.save()
                }
            }

            if let error = pingError {
                Section {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(.red)
                        .font(.caption)
                }
            }
        }
        .navigationTitle(dateFormatter.string(from: record.normalizedDate))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func readingSection(title: String, reading: LocationReading?, slot: LocationReading.SlotType) -> some View {
        Section(title) {
            if let reading {
                LabeledContent("State / Region", value: reading.administrativeArea ?? "—")
                LabeledContent("Country", value: reading.country ?? "—")
                if let city = reading.locality {
                    LabeledContent("City", value: city)
                }
                LabeledContent("Time", value: reading.timestamp, format: .dateTime.hour().minute().second())
                LabeledContent("Coordinates") {
                    Text(String(format: "%.4f, %.4f", reading.latitude, reading.longitude))
                        .font(.caption.monospaced())
                }
                LabeledContent("Accuracy", value: "\(Int(reading.accuracy))m")
                LabeledContent("Source", value: reading.source == .backgroundTask ? "Auto (background)" : "Manual")
            } else {
                Text("Not recorded")
                    .foregroundStyle(.secondary)
            }

            Button(reading == nil ? "Record Now" : "Re-record") {
                reRecord(slot: slot)
            }
            .disabled(isPinging)
        }
    }

    private func reRecord(slot: LocationReading.SlotType) {
        isPinging = true
        pingError = nil
        Task {
            do {
                let reading = try await LocationService.shared.fetchAndCreateReading(
                    slotType: slot,
                    source: .foregroundManual
                )
                modelContext.insert(reading)
                switch slot {
                case .morning: record.amReading = reading
                case .evening: record.pmReading = reading
                }
                try modelContext.save()
            } catch {
                pingError = error.localizedDescription
            }
            isPinging = false
        }
    }
}
