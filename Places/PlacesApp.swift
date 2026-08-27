import SwiftUI

@main
struct PlacesApp: App {
    var body: some Scene {
        WindowGroup {
            PlacesListView(viewModel: PlacesListViewModel())
        }
    }
}
