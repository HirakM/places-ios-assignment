import UIKit

enum WikipediaOpenError: LocalizedError, Equatable {
    case invalidCoordinates
    case couldNotBuildURL
    case wikipediaUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidCoordinates:
            return "Enter a latitude between -90 and 90 and a longitude between -180 and 180."
        case .couldNotBuildURL:
            return "Could not build a Wikipedia Places link."
        case .wikipediaUnavailable:
            return "Could not open Wikipedia. Make sure the Wikipedia app is installed."
        }
    }
}

@MainActor
protocol WikipediaOpening: AnyObject {
    func openPlaces(latitude: Double, longitude: Double, name: String?) async throws
}

@MainActor
final class WikipediaOpener: WikipediaOpening {
    func openPlaces(latitude: Double, longitude: Double, name: String?) async throws {
        guard CoordinateValidator.isValid(latitude: latitude, longitude: longitude) else {
            throw WikipediaOpenError.invalidCoordinates
        }
        guard let url = WikipediaPlacesDeepLink.makeURL(latitude: latitude, longitude: longitude, name: name) else {
            throw WikipediaOpenError.couldNotBuildURL
        }
        guard UIApplication.shared.canOpenURL(url) else {
            throw WikipediaOpenError.wikipediaUnavailable
        }
        let opened = await UIApplication.shared.open(url)
        if !opened {
            throw WikipediaOpenError.wikipediaUnavailable
        }
    }
}
