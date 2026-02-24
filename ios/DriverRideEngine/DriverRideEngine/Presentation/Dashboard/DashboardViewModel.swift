import Foundation

@MainActor
final class DashboardViewModel: ObservableObject {

    @Published var isOnline = false
    @Published var rides: [Ride] = []
    @Published var isLoading = false
    @Published var errorMessage: String? = nil

    private let apiClient = APIClient.shared

    func fetchRideRequests() async {
        isLoading = true
        errorMessage = nil

        do {
            let response: RidesListResponse = try await apiClient.request(
                endpoint: .rides(status: nil)
            )
            rides = response.rides
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
