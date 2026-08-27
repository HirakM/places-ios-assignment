import Foundation
import UIKit

enum WikipediaOpenError: LocalizedError, Equatable {
    case invalidCoordinates
    case couldNotBuildURL
    case wikipediaUnavailable

    var errorDescription: String? {
        switch self {
        case .invalidCoordinates:
            return CoordinateInputError.outOfRange.errorDescription
        case .couldNotBuildURL:
            return "Could not build a Wikipedia Places link."
        case .wikipediaUnavailable:
            return "Could not open Wikipedia. Make sure the Wikipedia app is installed."
        }
    }
}

@MainActor
protocol WikipediaOpening: AnyObject {
    func openPlaces(coordinate: Coordinate, name: String?) async throws
}

/// Opens the system URL handler. Kept small so `WikipediaOpener` can be tested with a fake.
@MainActor
protocol URLOpening {
    func canOpenURL(_ url: URL) -> Bool
    func open(_ url: URL) async -> Bool
}

@MainActor
struct ApplicationURLOpener: URLOpening {
    func canOpenURL(_ url: URL) -> Bool {
        UIApplication.shared.canOpenURL(url)
    }

    func open(_ url: URL) async -> Bool {
        await UIApplication.shared.open(url)
    }
}

@MainActor
final class WikipediaOpener: WikipediaOpening {
    private let urlOpener: any URLOpening

    init(urlOpener: any URLOpening = ApplicationURLOpener()) {
        self.urlOpener = urlOpener
    }

    func openPlaces(coordinate: Coordinate, name: String?) async throws {
        guard coordinate.isValid else {
            throw WikipediaOpenError.invalidCoordinates
        }
        guard let url = WikipediaPlacesDeepLink.makeURL(coordinate: coordinate, name: name) else {
            throw WikipediaOpenError.couldNotBuildURL
        }
        guard urlOpener.canOpenURL(url) else {
            throw WikipediaOpenError.wikipediaUnavailable
        }
        let opened = await urlOpener.open(url)
        if !opened {
            throw WikipediaOpenError.wikipediaUnavailable
        }
    }
}
