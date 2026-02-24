import SwiftUI

// MARK: - AppState

/// Root application state. Manages auth and active ride restoration.
@MainActor
final class AppState: ObservableObject {

    @Published var isAuthenticated = false
    @Published var driverName: String = ""
    @Published var driverId: String = ""
    @Published var restoredRide: Ride? = nil
    /// Set by ActiveRideView so we can persist on background (assignment: restore state if app restarted).
    @Published var currentActiveRide: Ride? = nil

    init() {
        // Check for existing token
        if let token = UserDefaults.standard.string(forKey: "auth_token"), !token.isEmpty {
            isAuthenticated = true
            driverName = UserDefaults.standard.string(forKey: "driver_name") ?? ""
            driverId   = UserDefaults.standard.string(forKey: "driver_id") ?? ""
        }

        // Attempt to restore an in-progress ride
        restoredRide = RidePersistenceManager.shared.restore()

        // Listen for 401 / token expiry
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleUnauthorized),
            name: .didReceiveUnauthorized,
            object: nil
        )
    }

    // MARK: - Auth

    func logIn(token: String, driverName: String, driverId: String) {
        UserDefaults.standard.set(token, forKey: "auth_token")
        UserDefaults.standard.set(driverName, forKey: "driver_name")
        UserDefaults.standard.set(driverId, forKey: "driver_id")
        APIClient.shared.storeToken(token)
        self.driverName = driverName
        self.driverId = driverId
        isAuthenticated = true
    }

    func logOut() {
        UserDefaults.standard.removeObject(forKey: "auth_token")
        UserDefaults.standard.removeObject(forKey: "driver_name")
        UserDefaults.standard.removeObject(forKey: "driver_id")
        APIClient.shared.clearToken()
        restoredRide = nil
        currentActiveRide = nil
        isAuthenticated = false
    }

    func clearCurrentActiveRide() {
        currentActiveRide = nil
    }

    @objc private func handleUnauthorized() {
        DispatchQueue.main.async {
            self.logOut()
        }
    }
}
