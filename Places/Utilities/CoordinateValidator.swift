import Foundation

enum CoordinateValidator {
    static func isValid(latitude: Double, longitude: Double) -> Bool {
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }

    static func parse(_ value: String) -> Double? {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed.replacingOccurrences(of: ",", with: "."))
    }

    /// Builds a coordinate from free-text fields used by the custom-location form.
    static func coordinate(
        latitudeText: String,
        longitudeText: String
    ) -> Result<Coordinate, CoordinateInputError> {
        guard let latitude = parse(latitudeText),
              let longitude = parse(longitudeText) else {
            return .failure(.notNumeric)
        }
        let coordinate = Coordinate(latitude: latitude, longitude: longitude)
        guard coordinate.isValid else {
            return .failure(.outOfRange)
        }
        return .success(coordinate)
    }
}

enum CoordinateInputError: LocalizedError, Equatable {
    case notNumeric
    case outOfRange

    var errorDescription: String? {
        switch self {
        case .notNumeric:
            return "Latitude and longitude must be numbers."
        case .outOfRange:
            return "Enter a latitude between -90 and 90 and a longitude between -180 and 180."
        }
    }
}
