import SwiftUI

struct PlacesListView: View {
    @StateObject private var viewModel: PlacesListViewModel

    init(viewModel: PlacesListViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.loadState {
                case .idle, .loading:
                    ProgressView("Loading locations")
                        .accessibilityIdentifier("places.loading")
                case .failed(let message):
                    ContentUnavailableView {
                        Label("Could not load locations", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Retry") {
                            Task {
                                await viewModel.loadLocations()
                            }
                        }
                        .accessibilityIdentifier("places.retry")
                    }
                case .loaded:
                    locationsList
                }
            }
            .navigationTitle("Places")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink {
                        CustomLocationView(viewModel: viewModel)
                    } label: {
                        Label("Custom location", systemImage: "plus")
                    }
                    .accessibilityIdentifier("places.customLocation")
                    .accessibilityHint("Enter your own coordinates and open them in Wikipedia")
                }
            }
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

    private var locationsList: some View {
        List(viewModel.locations) { place in
            Button {
                Task {
                    await viewModel.open(place)
                }
            } label: {
                PlaceRowView(place: place)
            }
            .accessibilityIdentifier("places.row.\(place.displayName)")
            .accessibilityHint("Opens this location in the Wikipedia Places tab")
        }
        .accessibilityIdentifier("places.list")
        .refreshable {
            await viewModel.loadLocations()
        }
    }
}

struct PlaceRowView: View {
    let place: PlaceLocation

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "mappin.circle.fill")
                .font(.title2)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(place.displayName)
                    .font(.headline)
                    .foregroundStyle(.primary)
                Text(place.coordinateDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "arrow.up.forward.app")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(place.displayName), \(place.coordinateDescription)")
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
    func openPlaces(latitude: Double, longitude: Double, name: String?) async throws {}
}
