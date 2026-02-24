import SwiftUI

@main
struct DriverRideEngineApp: App {

    @StateObject private var appState = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
        }
        .onChange(of: scenePhase) { phase in
            if phase == .background {
                // Persist current ride so we can restore if app is restarted (assignment requirement)
                let rideToSave = appState.currentActiveRide ?? appState.restoredRide
                if let ride = rideToSave {
                    RidePersistenceManager.shared.save(ride)
                }
            }
        }
    }
}

// MARK: - RootView

struct RootView: View {
    @EnvironmentObject var appState: AppState

    var body: some View {
        if appState.isAuthenticated {
            DashboardView()
        } else {
            LoginView()
        }
    }
}
