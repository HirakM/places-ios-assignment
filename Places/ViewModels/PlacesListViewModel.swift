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
        await openWikipedia(coordinate: place.coordinate, name: place.name)
    }

    func openWikipedia(coordinate: Coordinate, name: String?) async {
        errorMessage = nil
        do {
            try await wikipediaOpener.openPlaces(coordinate: coordinate, name: name)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Shared entry point for the custom-location form.
    func openCustomLocation(
        name: String,
        latitudeText: String,
        longitudeText: String
    ) async -> String? {
        switch CoordinateValidator.coordinate(
            latitudeText: latitudeText,
            longitudeText: longitudeText
        ) {
        case .failure(let error):
            return error.localizedDescription
        case .success(let coordinate):
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            await openWikipedia(
                coordinate: coordinate,
                name: trimmedName.isEmpty ? nil : trimmedName
            )
            return nil
        }
    }
}
