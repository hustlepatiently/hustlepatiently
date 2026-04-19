import SwiftUI

struct LocationStatusCard: View {
    let title: String
    let reading: LocationReading?
    let windowPassed: Bool
    let onPingNow: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            if let reading {
                Text(reading.administrativeArea ?? reading.country ?? "Unknown")
                    .font(.title2.bold())
                    .foregroundStyle(.primary)

                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    Text(reading.timestamp, style: .time)
                        .font(.caption)
                    if reading.accuracy > 0 {
                        Text("±\(Int(reading.accuracy))m")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .foregroundStyle(.secondary)

                if let country = reading.country, country != "United States" {
                    Text(country)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else if windowPassed {
                Text("Not recorded")
                    .font(.title2)
                    .foregroundStyle(.secondary)
                Button("Ping Now", action: onPingNow)
                    .font(.caption)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
            } else {
                Text("Scheduled")
                    .font(.title2)
                    .foregroundStyle(.tertiary)
                Image(systemName: "clock.badge")
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}
