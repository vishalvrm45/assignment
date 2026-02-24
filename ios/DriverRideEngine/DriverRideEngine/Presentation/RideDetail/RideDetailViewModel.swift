import Foundation

@MainActor
final class RideDetailViewModel: ObservableObject {

    @Published var ride: Ride
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var showConflictAlert = false
    @Published var shouldNavigateToActiveRide = false

    private let apiClient = APIClient.shared

    init(ride: Ride) {
        self.ride = ride
    }

    var canAccept: Bool { ride.status == .requested }
    var canCancel: Bool { RideStateMachine.canCancel(from: ride.status) }

    // MARK: - Accept

    func acceptRide() async {
        isLoading = true
        errorMessage = nil

        do {
            let response: RideResponse = try await apiClient.request(
                endpoint: .acceptRide(id: ride.id)
            )
            ride = response.ride
            shouldNavigateToActiveRide = true
        } catch APIError.conflictError {
            showConflictAlert = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Cancel

    func cancelRide() async {
        isLoading = true
        errorMessage = nil

        do {
            let response: RideResponse = try await apiClient.request(
                endpoint: .cancelRide(id: ride.id)
            )
            ride = response.ride
            RidePersistenceManager.shared.clear()
        } catch APIError.conflictError {
            showConflictAlert = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
