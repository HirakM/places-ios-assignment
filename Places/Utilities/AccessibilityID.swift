import Foundation

enum AccessibilityID {
    enum PlacesList {
        static let loading = "places.loading"
        static let retry = "places.retry"
        static let list = "places.list"
        static let customLocation = "places.customLocation"

        static func row(_ name: String) -> String {
            "places.row.\(name)"
        }
    }

    enum CustomLocation {
        static let name = "custom.name"
        static let latitude = "custom.latitude"
        static let longitude = "custom.longitude"
        static let validation = "custom.validation"
        static let open = "custom.open"
    }
}
