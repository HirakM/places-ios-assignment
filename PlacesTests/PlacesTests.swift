import XCTest
@testable import Places

final class PlaceLocationDecodingTests: XCTestCase {
    func testDecodesNamedAndUnnamedLocations() throws {
        let json = """
        {
          "locations": [
            { "name": "Amsterdam", "lat": 52.3547498, "long": 4.8339215 },
            { "lat": 40.4380638, "long": -3.7495758 }
          ]
        }
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode(LocationsResponse.self, from: json)
        XCTAssertEqual(decoded.locations.count, 2)
        XCTAssertEqual(decoded.locations[0].name, "Amsterdam")
        XCTAssertEqual(decoded.locations[0].lat, 52.3547498, accuracy: 0.0001)
        XCTAssertNil(decoded.locations[1].name)

        let unnamed = decoded.locations[1].asPlaceLocation()
        XCTAssertEqual(unnamed.displayName, "Unnamed location")
        XCTAssertTrue(unnamed.coordinateDescription.contains("40.4381"))
    }
}

final class CoordinateValidatorTests: XCTestCase {
    func testAcceptsValidCoordinates() {
        XCTAssertTrue(CoordinateValidator.isValid(latitude: 52.35, longitude: 4.83))
        XCTAssertTrue(CoordinateValidator.isValid(latitude: -90, longitude: 180))
        XCTAssertTrue(CoordinateValidator.isValid(latitude: 90, longitude: -180))
    }

    func testRejectsOutOfRangeCoordinates() {
        XCTAssertFalse(CoordinateValidator.isValid(latitude: 91, longitude: 0))
        XCTAssertFalse(CoordinateValidator.isValid(latitude: 0, longitude: 181))
    }

    func testParsesCommaDecimals() {
        XCTAssertEqual(CoordinateValidator.parse("52,35"), 52.35)
        XCTAssertNil(CoordinateValidator.parse("  "))
        XCTAssertNil(CoordinateValidator.parse("abc"))
    }
}

final class WikipediaPlacesDeepLinkTests: XCTestCase {
    func testBuildsPlacesURLWithName() throws {
        let url = try XCTUnwrap(
            WikipediaPlacesDeepLink.makeURL(latitude: 52.3547498, longitude: 4.8339215, name: "Amsterdam")
        )
        XCTAssertEqual(url.scheme, "wikipedia")
        XCTAssertEqual(url.host, "places")
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertEqual(items.first(where: { $0.name == "lat" })?.value, "52.3547498")
        XCTAssertEqual(items.first(where: { $0.name == "long" })?.value, "4.8339215")
        XCTAssertEqual(items.first(where: { $0.name == "name" })?.value, "Amsterdam")
    }

    func testOmitsBlankName() throws {
        let url = try XCTUnwrap(
            WikipediaPlacesDeepLink.makeURL(latitude: 1, longitude: 2, name: "  ")
        )
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertNil(items.first(where: { $0.name == "name" }))
    }
}

private struct StubLocationsFetcher: LocationsFetching {
    let result: Result<[PlaceLocation], Error>

    func fetchLocations() async throws -> [PlaceLocation] {
        try result.get()
    }
}

private enum StubError: LocalizedError {
    case network

    var errorDescription: String? { "The network request failed." }
}

@MainActor
private final class RecordingWikipediaOpener: WikipediaOpening {
    var opened: (latitude: Double, longitude: Double, name: String?)?
    var errorToThrow: Error?

    func openPlaces(latitude: Double, longitude: Double, name: String?) async throws {
        if let errorToThrow {
            throw errorToThrow
        }
        opened = (latitude, longitude, name)
    }
}

@MainActor
final class PlacesListViewModelTests: XCTestCase {
    func testLoadLocationsSuccess() async {
        let places = [PlaceLocation(name: "Mumbai", latitude: 19.08, longitude: 72.81)]
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .success(places)),
            wikipediaOpener: RecordingWikipediaOpener()
        )

        await viewModel.loadLocations()

        XCTAssertEqual(viewModel.loadState, .loaded)
        XCTAssertEqual(viewModel.locations, places)
    }

    func testLoadLocationsFailure() async {
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .failure(StubError.network)),
            wikipediaOpener: RecordingWikipediaOpener()
        )

        await viewModel.loadLocations()

        XCTAssertEqual(viewModel.loadState, .failed("The network request failed."))
        XCTAssertTrue(viewModel.locations.isEmpty)
    }

    func testOpenPlaceDelegatesToWikipediaOpener() async {
        let opener = RecordingWikipediaOpener()
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .success([])),
            wikipediaOpener: opener
        )
        let place = PlaceLocation(name: "Copenhagen", latitude: 55.67, longitude: 12.52)

        await viewModel.open(place)

        XCTAssertEqual(opener.opened?.latitude, 55.67)
        XCTAssertEqual(opener.opened?.longitude, 12.52)
        XCTAssertEqual(opener.opened?.name, "Copenhagen")
        XCTAssertNil(viewModel.errorMessage)
    }

    func testOpenPlaceSurfacesOpenerError() async {
        let opener = RecordingWikipediaOpener()
        opener.errorToThrow = WikipediaOpenError.wikipediaUnavailable
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .success([])),
            wikipediaOpener: opener
        )

        await viewModel.open(PlaceLocation(name: "Amsterdam", latitude: 52.35, longitude: 4.83))

        XCTAssertEqual(viewModel.errorMessage, WikipediaOpenError.wikipediaUnavailable.localizedDescription)
    }
}
