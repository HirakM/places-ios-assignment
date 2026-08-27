import Foundation

struct PlaceLocation: Identifiable, Hashable, Sendable {
    let id: UUID
    let name: String?
    let coordinate: Coordinate

    init(id: UUID = UUID(), name: String?, coordinate: Coordinate) {
        self.id = id
        self.name = name
        self.coordinate = coordinate
    }

    init(id: UUID = UUID(), name: String?, latitude: Double, longitude: Double) {
        self.init(
            id: id,
            name: name,
            coordinate: Coordinate(latitude: latitude, longitude: longitude)
        )
    }

    var latitude: Double { coordinate.latitude }
    var longitude: Double { coordinate.longitude }

    var displayName: String {
        let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Unnamed location" : trimmed
    }

    var coordinateDescription: String { coordinate.displayText }
}
