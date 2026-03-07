import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        Form {
            Toggle("Show Shelf on Desktop", isOn: $settings.isDesktopShelfEnabled)

            Picker("Display Position", selection: $settings.preferredEdge) {
                ForEach(ShelfPanelEdge.allCases, id: \.self) { edge in
                    Text(edge.settingsTitle)
                        .tag(edge)
                }
            }
            .pickerStyle(.radioGroup)
            .disabled(!settings.isDesktopShelfEnabled)

            Text("Shelf size and position are restored automatically after relaunch.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(width: 340)
    }
}
