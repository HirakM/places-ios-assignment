import SwiftUI

struct CustomLocationView: View {
    @ObservedObject var viewModel: PlacesListViewModel
    @State private var name = ""
    @State private var latitudeText = ""
    @State private var longitudeText = ""
    @State private var validationMessage: String?

    private var canSubmit: Bool {
        !latitudeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !longitudeText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        Form {
            Section {
                TextField("Name (optional)", text: $name)
                    .textInputAutocapitalization(.words)
                    .accessibilityIdentifier(AccessibilityID.CustomLocation.name)

                TextField("Latitude", text: $latitudeText)
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier(AccessibilityID.CustomLocation.latitude)
                    .accessibilityLabel("Latitude")
                    .accessibilityHint("Value between minus 90 and 90")

                TextField("Longitude", text: $longitudeText)
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier(AccessibilityID.CustomLocation.longitude)
                    .accessibilityLabel("Longitude")
                    .accessibilityHint("Value between minus 180 and 180")
            } header: {
                Text("Location")
            } footer: {
                Text("Wikipedia opens the Places tab centered on these coordinates.")
            }

            if let validationMessage {
                Section {
                    Text(validationMessage)
                        .foregroundStyle(.red)
                        .accessibilityIdentifier(AccessibilityID.CustomLocation.validation)
                }
            }

            Section {
                Button("Open in Wikipedia") {
                    Task { await submit() }
                }
                .disabled(!canSubmit)
                .accessibilityIdentifier(AccessibilityID.CustomLocation.open)
                .accessibilityHint("Opens Wikipedia Places at the coordinates you entered")
            }
        }
        .navigationTitle("Custom location")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func submit() async {
        validationMessage = await viewModel.openCustomLocation(
            name: name,
            latitudeText: latitudeText,
            longitudeText: longitudeText
        )
    }
}
