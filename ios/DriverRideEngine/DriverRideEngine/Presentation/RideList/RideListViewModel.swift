import Foundation

@MainActor
final class RideListViewModel: ObservableObject {
    // Currently just a pass-through — list is managed by DashboardViewModel.
    // Kept here for future filtering/sorting logic.
    @Published var searchText = ""

    func filtered(_ rides: [Ride]) -> [Ride] {
        guard !searchText.isEmpty else { return rides }
        return rides.filter {
            $0.pickup.address.localizedCaseInsensitiveContains(searchText) ||
            $0.dropoff.address.localizedCaseInsensitiveContains(searchText)
        }
    }
}
