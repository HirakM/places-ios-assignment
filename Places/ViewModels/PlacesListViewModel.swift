import Combine
import Foundation

@MainActor
final class PlacesListViewModel: ObservableObject {
    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    @Published private(set) var locations: [PlaceLocation] = []
    @Published private(set) var loadState: LoadState = .idle
    @Published var errorMessage: String?

    private let fetcher: any LocationsFetching
    private let wikipediaOpener: any WikipediaOpening

    init(
        fetcher: any LocationsFetching = LocationsService(),
        wikipediaOpener: any WikipediaOpening = WikipediaOpener()
    ) {
        self.fetcher = fetcher
        self.wikipediaOpener = wikipediaOpener
    }

    func loadLocations() async {
        loadState = .loading
        errorMessage = nil
        do {
            let places = try await fetcher.fetchLocations()
            guard !Task.isCancelled else { return }
            locations = places
            loadState = .loaded
        } catch is CancellationError {
            return
        } catch {
            guard !Task.isCancelled else { return }
            locations = []
            loadState = .failed(error.localizedDescription)
        }
    }

    func open(_ place: PlaceLocation) async {
        await openWikipedia(latitude: place.latitude, longitude: place.longitude, name: place.name)
    }

    func openWikipedia(latitude: Double, longitude: Double, name: String?) async {
        errorMessage = nil
        do {
            try await wikipediaOpener.openPlaces(latitude: latitude, longitude: longitude, name: name)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
