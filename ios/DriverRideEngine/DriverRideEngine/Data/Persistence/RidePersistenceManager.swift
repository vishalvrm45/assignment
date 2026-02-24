import Foundation

// MARK: - RidePersistenceManager

/// Persists the active ride to UserDefaults as JSON.
/// Restores it on app launch to resume interrupted sessions.
final class RidePersistenceManager {

    static let shared = RidePersistenceManager()

    private let key = "active_ride"
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    // MARK: - Save

    /// Persist a ride. Should be called when the app moves to background
    /// or whenever the ride state changes.
    func save(_ ride: Ride) {
        do {
            let data = try encoder.encode(ride)
            UserDefaults.standard.set(data, forKey: key)
        } catch {
            print("[Persistence] Failed to save ride: \(error)")
        }
    }

    // MARK: - Restore

    /// Restores the last persisted ride, if it was in a non-terminal state.
    /// Returns nil if there is no saved ride or if it was in a terminal state.
    func restore() -> Ride? {
        guard let data = UserDefaults.standard.data(forKey: key) else {
            return nil
        }
        do {
            let ride = try decoder.decode(Ride.self, from: data)
            // Only restore rides that are still actionable
            if ride.status.isTerminal {
                clear()
                return nil
            }
            return ride
        } catch {
            print("[Persistence] Failed to restore ride: \(error)")
            clear()
            return nil
        }
    }

    // MARK: - Clear

    /// Removes the persisted ride. Call when ride reaches a terminal state.
    func clear() {
        UserDefaults.standard.removeObject(forKey: key)
    }
}
