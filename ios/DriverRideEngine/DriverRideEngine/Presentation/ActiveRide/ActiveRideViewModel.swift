import Foundation

@MainActor
final class ActiveRideViewModel: ObservableObject {

    @Published var ride: Ride
    @Published var isLoading = false
    @Published var errorMessage: String? = nil
    @Published var showConflictAlert = false
    @Published var isCompleted = false
    @Published var isCancelled = false

    private let apiClient = APIClient.shared
    private var locationTimer: Timer? = nil

    // Base coordinates for simulated GPS (use pickup location)
    private var baseLatitude: Double
    private var baseLongitude: Double

    init(ride: Ride) {
        self.ride = ride
        self.baseLatitude = ride.pickup.lat
        self.baseLongitude = ride.pickup.lng

        // Persist so restore works if app is killed (assignment: persist current ride state)
        if ride.status == .accepted || ride.status == .started {
            RidePersistenceManager.shared.save(ride)
        }

        // If restored in STARTED state, auto-resume location timer
        if ride.status == .started {
            startLocationTimer()
        }
    }

    deinit {
        // Cannot call main actor-isolated method from deinit
        // Ensure timer is stopped from a main actor-isolated context before deallocation
    }

    var canStart: Bool  { ride.status == .accepted }
    var canCancel: Bool { RideStateMachine.canCancel(from: ride.status) }
    var isStarted: Bool { ride.status == .started }

    // MARK: - Start Ride

    func startRide() async {
        isLoading = true
        errorMessage = nil

        do {
            let response: RideResponse = try await apiClient.request(
                endpoint: .startRide(id: ride.id)
            )
            ride = response.ride
            RidePersistenceManager.shared.save(ride)
            startLocationTimer()
        } catch APIError.conflictError {
            showConflictAlert = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Complete Ride

    func completeRide() async {
        isLoading = true
        errorMessage = nil
        stopLocationTimer()

        do {
            let response: RideResponse = try await apiClient.request(
                endpoint: .completeRide(id: ride.id)
            )
            ride = response.ride
            RidePersistenceManager.shared.clear()
            isCompleted = true
        } catch APIError.conflictError {
            showConflictAlert = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Cancel Ride

    func cancelRide() async {
        isLoading = true
        errorMessage = nil
        stopLocationTimer()

        do {
            let response: RideResponse = try await apiClient.request(
                endpoint: .cancelRide(id: ride.id)
            )
            ride = response.ride
            RidePersistenceManager.shared.clear()
            isCancelled = true
        } catch APIError.conflictError {
            showConflictAlert = true
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }

    // MARK: - Location Timer

    private func startLocationTimer() {
        stopLocationTimer()
        locationTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.sendLocationUpdate()
            }
        }
        RunLoop.main.add(locationTimer!, forMode: .common)
        print("[ActiveRide] Location timer started.")
    }

    private func stopLocationTimer() {
        locationTimer?.invalidate()
        locationTimer = nil
        print("[ActiveRide] Location timer stopped.")
    }

    private func sendLocationUpdate() async {
        // Simulate GPS: add small random delta to base coordinates
        let deltaLat = Double.random(in: -0.001...0.001)
        let deltaLng = Double.random(in: -0.001...0.001)
        baseLatitude += deltaLat
        baseLongitude += deltaLng

        let locationReq = LocationRequest(lat: baseLatitude, lng: baseLongitude)

        do {
            // Use RequestQueue so offline updates are queued and retried
            let _: EmptyLocationResponse = try await apiClient.request(
                endpoint: .postLocation(id: ride.id),
                body: locationReq
            )
        } catch {
            // On failure, enqueue for retry with backoff
            RequestQueue.shared.enqueue(
                endpoint: .postLocation(id: ride.id),
                body: locationReq
            )
            print("[ActiveRide] Location queued for retry: \(error.localizedDescription)")
        }
    }
}

// MARK: - Helpers

private struct EmptyLocationResponse: Decodable {}
