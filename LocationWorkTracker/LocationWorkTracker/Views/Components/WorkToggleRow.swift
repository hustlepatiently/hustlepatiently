import SwiftUI

struct WorkToggleRow: View {
    @Binding var isWorkDay: Bool

    var body: some View {
        Button {
            isWorkDay.toggle()
        } label: {
            HStack(spacing: 16) {
                Image(systemName: isWorkDay ? "briefcase.fill" : "house.fill")
                    .font(.title2)
                    .foregroundStyle(isWorkDay ? .blue : .green)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(isWorkDay ? "Working Today" : "Day Off")
                        .font(.headline)
                    Text(isWorkDay ? "Income earned today is trackable" : "Non-work day — not apportioned")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Toggle("", isOn: $isWorkDay)
                    .labelsHidden()
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }
}
