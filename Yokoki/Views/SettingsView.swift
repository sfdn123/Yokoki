import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Toggle("Show Shelf on Desktop", isOn: $settings.isDesktopShelfEnabled)

            VStack(alignment: .leading, spacing: 10) {
                Text("Display Position")
                    .font(.headline)

                Picker("Display Position", selection: $settings.preferredEdge) {
                    ForEach(ShelfPanelEdge.allCases, id: \.self) { edge in
                        Text(edge.settingsTitle)
                            .tag(edge)
                    }
                }
                .labelsHidden()
                .pickerStyle(.radioGroup)
                .disabled(!settings.isDesktopShelfEnabled)
            }

            Text("Shelf size and position are restored automatically after relaunch.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(20)
        .frame(minWidth: 420, minHeight: 250, alignment: .topLeading)
    }
}
