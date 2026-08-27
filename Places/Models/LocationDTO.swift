import Foundation

/// Wire format for the remote locations JSON.
struct LocationsResponse: Decodable, Sendable {
    let locations: [LocationDTO]
}

struct LocationDTO: Decodable, Sendable {
    let name: String?
    let lat: Double
    let long: Double

    func makePlaceLocation() -> PlaceLocation {
        PlaceLocation(
            name: name,
            coordinate: Coordinate(latitude: lat, longitude: long)
        )
    }
}
