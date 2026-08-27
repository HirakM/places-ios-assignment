import Foundation

protocol LocationsFetching: Sendable {
    func fetchLocations() async throws -> [PlaceLocation]
}

enum LocationsServiceError: LocalizedError, Equatable {
    case invalidURL
    case invalidResponse
    case httpStatus(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "The locations URL is invalid."
        case .invalidResponse:
            return "The server returned an unexpected response."
        case .httpStatus(let code):
            return "The server returned HTTP \(code)."
        }
    }
}

actor LocationsService: LocationsFetching {
    static let defaultEndpoint = URL(string: "https://raw.githubusercontent.com/abnamrocoesd/assignment-ios/main/locations.json")!

    private let url: URL
    private let session: URLSession
    private let decoder: JSONDecoder

    init(url: URL = LocationsService.defaultEndpoint, session: URLSession = .shared) {
        self.url = url
        self.session = session
        self.decoder = JSONDecoder()
    }

    func fetchLocations() async throws -> [PlaceLocation] {
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else {
            throw LocationsServiceError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw LocationsServiceError.httpStatus(http.statusCode)
        }
        let decoded = try decoder.decode(LocationsResponse.self, from: data)
        return decoded.locations.map { $0.asPlaceLocation() }
    }
}
