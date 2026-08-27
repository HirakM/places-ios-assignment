import Foundation

struct PlaceLocation: Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String?
    let latitude: Double
    let longitude: Double

    init(id: UUID = UUID(), name: String?, latitude: Double, longitude: Double) {
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
    }

    var displayName: String {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Unnamed location" : trimmed
    }

    var coordinateDescription: String {
        String(format: "Lat %.4f, Long %.4f", latitude, longitude)
    }
}

struct LocationsResponse: Decodable, Sendable {
    let locations: [DecodablePlace]
}

struct DecodablePlace: Decodable, Sendable {
    let name: String?
    let lat: Double
    let long: Double

    func asPlaceLocation() -> PlaceLocation {
        PlaceLocation(name: name, latitude: lat, longitude: long)
    }
}
