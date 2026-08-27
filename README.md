# Places

SwiftUI app that lists locations and opens the modified Wikipedia Places tab for the one you choose.

Wikipedia changes: https://github.com/HirakM/wikipedia-ios-assignment

## Features

- Loads locations from the remote JSON endpoint
- Shows them in a list
- Opens Wikipedia when a row is tapped
- Supports entering a custom name + coordinates
- Uses Swift Concurrency (`async`/`await`, `actor`) and accessibility labels/identifiers

> Note: the assignment text shows `assignmentios`; the published file is at  
> `https://raw.githubusercontent.com/abnamrocoesd/assignment-ios/main/locations.json`

## Architecture

```text
Views            SwiftUI screens (list, row, custom form)
ViewModels       UI state + use-cases (`PlacesListViewModel`)
Services         Networking + Wikipedia opening (protocol-based)
Models           Domain (`PlaceLocation`, `Coordinate`) + DTO (`LocationDTO`)
Utilities        Validation, deep links, accessibility IDs
```

Dependencies point inward:

- Views talk only to the view model
- The view model depends on `LocationsFetching` and `WikipediaOpening`
- Services depend on small protocols (`HTTPClient`, `URLOpening`) so they stay testable and reusable

No singleton UI state. New data sources or openers can be swapped without changing the screens.

## Opening Wikipedia

```text
wikipedia://places?lat=<latitude>&long=<longitude>&name=<optional>
```

## Run

1. Install the modified Wikipedia app on the simulator
2. Open `Places.xcodeproj` and run the **Places** scheme on the same simulator

```sh
xcodebuild test \
  -project Places.xcodeproj \
  -scheme Places \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

Regenerate the project after adding files:

```sh
python3 generate_xcodeproj.py
```

## Tests

Unit tests cover the pieces that can break independently:

| Area | What is verified |
|------|------------------|
| `LocationDTO` | JSON decoding, unnamed locations, malformed payloads |
| `CoordinateValidator` | Range checks, decimal/comma parsing, form validation errors |
| `WikipediaPlacesDeepLink` | URL shape, optional name, encoding |
| `LocationsService` | Success mapping + HTTP / non-HTTP failures via a stub `HTTPClient` |
| `WikipediaOpener` | Opens URL, rejects bad coordinates, handles unavailable app |
| `PlacesListViewModel` | Load success/failure, open place, custom-location validation path |
