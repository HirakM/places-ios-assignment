import XCTest
@testable import Places

// MARK: - Models

final class PlaceLocationTests: XCTestCase {
    func testDisplayNameFallsBackWhenMissingOrBlank() {
        XCTAssertEqual(
            PlaceLocation(name: nil, latitude: 1, longitude: 2).displayName,
            "Unnamed location"
        )
        XCTAssertEqual(
            PlaceLocation(name: "  ", latitude: 1, longitude: 2).displayName,
            "Unnamed location"
        )
        XCTAssertEqual(
            PlaceLocation(name: "Amsterdam", latitude: 1, longitude: 2).displayName,
            "Amsterdam"
        )
    }

    func testCoordinateDescriptionUsesSharedFormatter() {
        let place = PlaceLocation(
            name: "Test",
            coordinate: Coordinate(latitude: 40.4380638, longitude: -3.7495758)
        )
        XCTAssertEqual(place.coordinateDescription, place.coordinate.displayText)
        XCTAssertTrue(place.coordinateDescription.contains("40.4381"))
    }
}

final class LocationDTODecodingTests: XCTestCase {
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

        let amsterdam = decoded.locations[0].makePlaceLocation()
        XCTAssertEqual(amsterdam.displayName, "Amsterdam")
        XCTAssertEqual(amsterdam.latitude, 52.3547498, accuracy: 0.0001)
        XCTAssertEqual(amsterdam.longitude, 4.8339215, accuracy: 0.0001)

        let unnamed = decoded.locations[1].makePlaceLocation()
        XCTAssertEqual(unnamed.displayName, "Unnamed location")
        XCTAssertNil(decoded.locations[1].name)
    }

    func testRejectsMalformedPayload() {
        let json = Data(#"{"locations":[{"name":"x"}]}"#.utf8)
        XCTAssertThrowsError(try JSONDecoder().decode(LocationsResponse.self, from: json))
    }
}

// MARK: - Coordinate validation

final class CoordinateValidatorTests: XCTestCase {
    func testAcceptsBoundaryCoordinates() {
        XCTAssertTrue(Coordinate(latitude: -90, longitude: -180).isValid)
        XCTAssertTrue(Coordinate(latitude: 90, longitude: 180).isValid)
        XCTAssertTrue(CoordinateValidator.isValid(latitude: 52.35, longitude: 4.83))
    }

    func testRejectsOutOfRangeCoordinates() {
        XCTAssertFalse(Coordinate(latitude: 91, longitude: 0).isValid)
        XCTAssertFalse(Coordinate(latitude: 0, longitude: 181).isValid)
        XCTAssertFalse(CoordinateValidator.isValid(latitude: -90.1, longitude: 0))
    }

    func testParsesDecimalAndCommaInput() {
        XCTAssertEqual(CoordinateValidator.parse("52.35"), 52.35)
        XCTAssertEqual(CoordinateValidator.parse("52,35"), 52.35)
        XCTAssertEqual(CoordinateValidator.parse(" 4.83 "), 4.83)
        XCTAssertNil(CoordinateValidator.parse("  "))
        XCTAssertNil(CoordinateValidator.parse("abc"))
    }

    func testCoordinateFromFormTextSuccess() throws {
        let coordinate = try CoordinateValidator.coordinate(
            latitudeText: "52,35",
            longitudeText: "4.83"
        ).get()
        XCTAssertEqual(coordinate.latitude, 52.35)
        XCTAssertEqual(coordinate.longitude, 4.83)
    }

    func testCoordinateFromFormTextNotNumeric() {
        let result = CoordinateValidator.coordinate(latitudeText: "x", longitudeText: "1")
        guard case .failure(let error) = result else {
            return XCTFail("Expected failure")
        }
        XCTAssertEqual(error, .notNumeric)
    }

    func testCoordinateFromFormTextOutOfRange() {
        let result = CoordinateValidator.coordinate(latitudeText: "100", longitudeText: "0")
        guard case .failure(let error) = result else {
            return XCTFail("Expected failure")
        }
        XCTAssertEqual(error, .outOfRange)
    }
}

// MARK: - Deep links

final class WikipediaPlacesDeepLinkTests: XCTestCase {
    func testBuildsPlacesURLWithName() throws {
        let url = try XCTUnwrap(
            WikipediaPlacesDeepLink.makeURL(
                coordinate: Coordinate(latitude: 52.3547498, longitude: 4.8339215),
                name: "Amsterdam"
            )
        )
        XCTAssertEqual(url.scheme, "wikipedia")
        XCTAssertEqual(url.host, "places")

        let items = queryItems(in: url)
        XCTAssertEqual(items["lat"], "52.3547498")
        XCTAssertEqual(items["long"], "4.8339215")
        XCTAssertEqual(items["name"], "Amsterdam")
    }

    func testOmitsBlankName() throws {
        let url = try XCTUnwrap(
            WikipediaPlacesDeepLink.makeURL(latitude: 1, longitude: 2, name: "  ")
        )
        XCTAssertNil(queryItems(in: url)["name"])
    }

    func testEncodesNameWithSpaces() throws {
        let url = try XCTUnwrap(
            WikipediaPlacesDeepLink.makeURL(latitude: 1, longitude: 2, name: "New York")
        )
        XCTAssertEqual(queryItems(in: url)["name"], "New York")
    }

    private func queryItems(in url: URL) -> [String: String] {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        return Dictionary(uniqueKeysWithValues: items.compactMap { item in
            guard let value = item.value else { return nil }
            return (item.name, value)
        })
    }
}

// MARK: - Networking

private struct StubHTTPClient: HTTPClient {
    let result: Result<(Data, URLResponse), Error>

    func data(from url: URL) async throws -> (Data, URLResponse) {
        try result.get()
    }
}

final class LocationsServiceTests: XCTestCase {
    private let endpoint = URL(string: "https://example.com/locations.json")!

    func testMapsSuccessfulPayload() async throws {
        let json = """
        {"locations":[{"name":"Mumbai","lat":19.08,"long":72.81}]}
        """.data(using: .utf8)!
        let response = HTTPURLResponse(
            url: endpoint,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        let service = LocationsService(
            url: endpoint,
            client: StubHTTPClient(result: .success((json, response)))
        )

        let places = try await service.fetchLocations()

        XCTAssertEqual(places.count, 1)
        XCTAssertEqual(places[0].displayName, "Mumbai")
        XCTAssertEqual(places[0].latitude, 19.08, accuracy: 0.001)
    }

    func testThrowsOnHTTPError() async {
        let response = HTTPURLResponse(
            url: endpoint,
            statusCode: 500,
            httpVersion: nil,
            headerFields: nil
        )!
        let service = LocationsService(
            url: endpoint,
            client: StubHTTPClient(result: .success((Data(), response)))
        )

        do {
            _ = try await service.fetchLocations()
            XCTFail("Expected failure")
        } catch let error as LocationsServiceError {
            XCTAssertEqual(error, .httpStatus(500))
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }

    func testThrowsOnNonHTTPResponse() async {
        let response = URLResponse(
            url: endpoint,
            mimeType: nil,
            expectedContentLength: 0,
            textEncodingName: nil
        )
        let service = LocationsService(
            url: endpoint,
            client: StubHTTPClient(result: .success((Data(), response)))
        )

        do {
            _ = try await service.fetchLocations()
            XCTFail("Expected failure")
        } catch let error as LocationsServiceError {
            XCTAssertEqual(error, .invalidResponse)
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }
}

// MARK: - Wikipedia opener

@MainActor
private final class FakeURLOpener: URLOpening {
    var canOpen = true
    var openSucceeds = true
    private(set) var openedURL: URL?

    func canOpenURL(_ url: URL) -> Bool { canOpen }

    func open(_ url: URL) async -> Bool {
        openedURL = url
        return openSucceeds
    }
}

final class WikipediaOpenerTests: XCTestCase {
    @MainActor
    func testOpensValidCoordinateURL() async throws {
        let opener = FakeURLOpener()
        let wikipedia = WikipediaOpener(urlOpener: opener)
        let coordinate = Coordinate(latitude: 52.35, longitude: 4.83)

        try await wikipedia.openPlaces(coordinate: coordinate, name: "Amsterdam")

        let url = try XCTUnwrap(opener.openedURL)
        XCTAssertEqual(url.scheme, "wikipedia")
        XCTAssertEqual(url.host, "places")
    }

    @MainActor
    func testRejectsInvalidCoordinate() async {
        let wikipedia = WikipediaOpener(urlOpener: FakeURLOpener())
        do {
            try await wikipedia.openPlaces(
                coordinate: Coordinate(latitude: 100, longitude: 0),
                name: nil
            )
            XCTFail("Expected failure")
        } catch let error as WikipediaOpenError {
            XCTAssertEqual(error, .invalidCoordinates)
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }

    @MainActor
    func testFailsWhenWikipediaCannotOpen() async {
        let opener = FakeURLOpener()
        opener.canOpen = false
        let wikipedia = WikipediaOpener(urlOpener: opener)

        do {
            try await wikipedia.openPlaces(
                coordinate: Coordinate(latitude: 1, longitude: 2),
                name: nil
            )
            XCTFail("Expected failure")
        } catch let error as WikipediaOpenError {
            XCTAssertEqual(error, .wikipediaUnavailable)
        } catch {
            XCTFail("Unexpected error \(error)")
        }
    }
}

// MARK: - View model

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
    var opened: (coordinate: Coordinate, name: String?)?
    var errorToThrow: Error?

    func openPlaces(coordinate: Coordinate, name: String?) async throws {
        if let errorToThrow {
            throw errorToThrow
        }
        opened = (coordinate, name)
    }
}

final class PlacesListViewModelTests: XCTestCase {
    @MainActor
    func testLoadLocationsSuccess() async {
        let places = [PlaceLocation(name: "Mumbai", latitude: 19.08, longitude: 72.81)]
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .success(places)),
            wikipediaOpener: RecordingWikipediaOpener()
        )

        await viewModel.loadLocations()

        XCTAssertEqual(viewModel.loadState, .loaded)
        XCTAssertEqual(viewModel.locations.map(\.displayName), ["Mumbai"])
        XCTAssertNil(viewModel.errorMessage)
    }

    @MainActor
    func testLoadLocationsFailureClearsList() async {
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .failure(StubError.network)),
            wikipediaOpener: RecordingWikipediaOpener()
        )

        await viewModel.loadLocations()

        XCTAssertEqual(viewModel.loadState, .failed("The network request failed."))
        XCTAssertTrue(viewModel.locations.isEmpty)
    }

    @MainActor
    func testOpenPlaceDelegatesToWikipediaOpener() async {
        let opener = RecordingWikipediaOpener()
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .success([])),
            wikipediaOpener: opener
        )
        let place = PlaceLocation(name: "Copenhagen", latitude: 55.67, longitude: 12.52)

        await viewModel.open(place)

        XCTAssertEqual(opener.opened?.coordinate.latitude, 55.67)
        XCTAssertEqual(opener.opened?.coordinate.longitude, 12.52)
        XCTAssertEqual(opener.opened?.name, "Copenhagen")
        XCTAssertNil(viewModel.errorMessage)
    }

    @MainActor
    func testOpenPlaceSurfacesOpenerError() async {
        let opener = RecordingWikipediaOpener()
        opener.errorToThrow = WikipediaOpenError.wikipediaUnavailable
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .success([])),
            wikipediaOpener: opener
        )

        await viewModel.open(PlaceLocation(name: "Amsterdam", latitude: 52.35, longitude: 4.83))

        XCTAssertEqual(
            viewModel.errorMessage,
            WikipediaOpenError.wikipediaUnavailable.localizedDescription
        )
    }

    @MainActor
    func testOpenCustomLocationValidatesBeforeOpening() async {
        let opener = RecordingWikipediaOpener()
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .success([])),
            wikipediaOpener: opener
        )

        let message = await viewModel.openCustomLocation(
            name: "Test",
            latitudeText: "nope",
            longitudeText: "1"
        )

        XCTAssertEqual(message, CoordinateInputError.notNumeric.localizedDescription)
        XCTAssertNil(opener.opened)
    }

    @MainActor
    func testOpenCustomLocationOpensWhenValid() async {
        let opener = RecordingWikipediaOpener()
        let viewModel = PlacesListViewModel(
            fetcher: StubLocationsFetcher(result: .success([])),
            wikipediaOpener: opener
        )

        let message = await viewModel.openCustomLocation(
            name: "  Home  ",
            latitudeText: "52.35",
            longitudeText: "4.83"
        )

        XCTAssertNil(message)
        XCTAssertEqual(opener.opened?.name, "Home")
        XCTAssertEqual(opener.opened?.coordinate.latitude, 52.35)
        XCTAssertEqual(opener.opened?.coordinate.longitude, 4.83)
    }
}
