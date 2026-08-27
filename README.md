# Places

iOS app that shows a list of locations and opens Wikipedia Places for the one you pick.

Wikipedia changes live here: https://github.com/HirakM/wikipedia-ios-assignment

## What it does

- Loads locations from https://raw.githubusercontent.com/abnamrocoesd/assignment-ios/main/locations.json
- Shows them in a list
- Opens Wikipedia when you tap a row
- Lets you enter custom coordinates as well

Uses SwiftUI, async/await, and VoiceOver-friendly labels.

## Opening Wikipedia

```
wikipedia://places?lat=<latitude>&long=<longitude>&name=<optional>
```

## Run

1. Build and run the modified Wikipedia app first
2. Open `Places.xcodeproj` and run the Places scheme on the same simulator

```sh
xcodebuild test \
  -project Places.xcodeproj \
  -scheme Places \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

To regenerate the Xcode project:

```sh
python3 generate_xcodeproj.py
```
