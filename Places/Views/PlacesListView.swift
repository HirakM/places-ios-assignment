import SwiftUI

struct PlacesListView: View {
    @StateObject private var viewModel: PlacesListViewModel

    init(viewModel: PlacesListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            content
                .navigationTitle("Places")
                .toolbar { customLocationButton }
                .alert(
                    "Could not open Wikipedia",
                    isPresented: Binding(
                        get: { viewModel.errorMessage != nil },
                        set: { if !$0 { viewModel.errorMessage = nil } }
                    )
                ) {
                    Button("OK", role: .cancel) {
                        viewModel.errorMessage = nil
                    }
                } message: {
                    Text(viewModel.errorMessage ?? "")
                }
        }
        .task {
            if viewModel.loadState == .idle {
                await viewModel.loadLocations()
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.loadState {
        case .idle, .loading:
            ProgressView("Loading locations")
                .accessibilityIdentifier(AccessibilityID.PlacesList.loading)
        case .failed(let message):
            ContentUnavailableView {
                Label("Could not load locations", systemImage: "wifi.exclamationmark")
            } description: {
                Text(message)
            } actions: {
                Button("Retry") {
                    Task { await viewModel.loadLocations() }
                }
                .accessibilityIdentifier(AccessibilityID.PlacesList.retry)
            }
        case .loaded:
            locationsList
        }
    }

    private var locationsList: some View {
        List(viewModel.locations) { place in
            Button {
                Task { await viewModel.open(place) }
            } label: {
                PlaceRowView(place: place)
            }
            .accessibilityIdentifier(AccessibilityID.PlacesList.row(place.displayName))
            .accessibilityHint("Opens this location in the Wikipedia Places tab")
        }
        .accessibilityIdentifier(AccessibilityID.PlacesList.list)
        .refreshable {
            await viewModel.loadLocations()
        }
    }

    private var customLocationButton: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            NavigationLink {
                CustomLocationView(viewModel: viewModel)
            } label: {
                Label("Custom location", systemImage: "plus")
            }
            .accessibilityIdentifier(AccessibilityID.PlacesList.customLocation)
            .accessibilityHint("Enter your own coordinates and open them in Wikipedia")
        }
    }
}

#Preview {
    PlacesListView(
        viewModel: PlacesListViewModel(
            fetcher: PreviewLocationsFetcher(),
            wikipediaOpener: PreviewWikipediaOpener()
        )
    )
}

private struct PreviewLocationsFetcher: LocationsFetching {
    func fetchLocations() async throws -> [PlaceLocation] {
        [
            PlaceLocation(name: "Amsterdam", latitude: 52.3547498, longitude: 4.8339215),
            PlaceLocation(name: nil, latitude: 40.4380638, longitude: -3.7495758)
        ]
    }
}

@MainActor
private final class PreviewWikipediaOpener: WikipediaOpening {
    func openPlaces(coordinate: Coordinate, name: String?) async throws {}
}
