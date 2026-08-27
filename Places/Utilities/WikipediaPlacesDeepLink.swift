import Foundation

/// Builds `wikipedia://places?lat=&long=&name=` URLs.
enum WikipediaPlacesDeepLink {
    static let scheme = "wikipedia"
    static let host = "places"

    static func makeURL(coordinate: Coordinate, name: String?) -> URL? {
        makeURL(latitude: coordinate.latitude, longitude: coordinate.longitude, name: name)
    }

    static func makeURL(latitude: Double, longitude: Double, name: String?) -> URL? {
        var components = URLComponents()
        components.scheme = scheme
        components.host = host
        var items = [
            URLQueryItem(name: "lat", value: String(latitude)),
            URLQueryItem(name: "long", value: String(longitude))
        ]
        let trimmedName = name?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !trimmedName.isEmpty {
            items.append(URLQueryItem(name: "name", value: trimmedName))
        }
        components.queryItems = items
        return components.url
    }
}
