import SwiftUI

struct CustomLocationView: View {
    @ObservedObject var viewModel: PlacesListViewModel
    @State private var name = ""
    @State private var latitudeText = ""
    @State private var longitudeText = ""
    @State private var validationMessage: String?

    var body: some View {
        Form {
            Section {
                TextField("Name (optional)", text: $name)
                    .textInputAutocapitalization(.words)
                    .accessibilityIdentifier("custom.name")
                TextField("Latitude", text: $latitudeText)
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("custom.latitude")
                    .accessibilityLabel("Latitude")
                    .accessibilityHint("Value between minus 90 and 90")
                TextField("Longitude", text: $longitudeText)
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("custom.longitude")
                    .accessibilityLabel("Longitude")
                    .accessibilityHint("Value between minus 180 and 180")
            } header: {
                Text("Location")
            } footer: {
                Text("Wikipedia will open the Places tab centered on these coordinates.")
            }

            if let validationMessage {
                Section {
                    Text(validationMessage)
                        .foregroundStyle(.red)
                        .accessibilityIdentifier("custom.validation")
                }
            }

            Section {
                Button("Open in Wikipedia") {
                    Task {
                        await open()
                    }
                }
                .disabled(latitudeText.isEmpty || longitudeText.isEmpty)
                .accessibilityIdentifier("custom.open")
                .accessibilityHint("Opens Wikipedia Places at the coordinates you entered")
            }
        }
        .navigationTitle("Custom location")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func open() async {
        validationMessage = nil
        guard let latitude = CoordinateValidator.parse(latitudeText),
              let longitude = CoordinateValidator.parse(longitudeText) else {
            validationMessage = "Latitude and longitude must be numbers."
            return
        }
        guard CoordinateValidator.isValid(latitude: latitude, longitude: longitude) else {
            validationMessage = WikipediaOpenError.invalidCoordinates.localizedDescription
            return
        }
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        await viewModel.openWikipedia(
            latitude: latitude,
            longitude: longitude,
            name: trimmedName.isEmpty ? nil : trimmedName
        )
    }
}
