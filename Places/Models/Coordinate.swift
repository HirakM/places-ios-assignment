import Foundation

/// Shared lat/long value used by list items and the custom-location form.
struct Coordinate: Hashable, Sendable {
    let latitude: Double
    let longitude: Double

    var isValid: Bool {
        CoordinateValidator.isValid(latitude: latitude, longitude: longitude)
    }

    var displayText: String {
        String(format: "Lat %.4f, Long %.4f", latitude, longitude)
    }
}
