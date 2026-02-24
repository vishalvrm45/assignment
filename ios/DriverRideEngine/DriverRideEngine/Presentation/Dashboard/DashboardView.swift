import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var viewModel = DashboardViewModel()
    @State private var selectedRide: Ride? = nil
    @State private var showingActiveRide = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Status bar
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Welcome, \(appState.driverName)")
                            .font(.headline)
                        Text(viewModel.isOnline ? "Online" : "Offline")
                            .font(.caption)
                            .foregroundColor(viewModel.isOnline ? .green : .secondary)
                    }
                    Spacer()
                    Toggle("", isOn: $viewModel.isOnline)
                        .labelsHidden()
                        .tint(.green)
                }
                .padding()
                .background(Color(.systemGroupedBackground))

                // Ride list or empty state
                if viewModel.isLoading {
                    Spacer()
                    ProgressView("Fetching rides...")
                    Spacer()
                } else if let error = viewModel.errorMessage {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.largeTitle)
                            .foregroundColor(.orange)
                        Text(error)
                            .multilineTextAlignment(.center)
                            .foregroundColor(.secondary)
                        Button("Retry") {
                            Task { await viewModel.fetchRideRequests() }
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding()
                    Spacer()
                } else if viewModel.rides.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "car.circle")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("No ride requests")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else {
                    RideListView(rides: viewModel.rides, selectedRide: $selectedRide)
                }

                // Fetch button
                Button(action: {
                    Task { await viewModel.fetchRideRequests() }
                }) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                        Text("Fetch Ride Requests")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(viewModel.isOnline ? Color.blue : Color.gray)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
                .disabled(!viewModel.isOnline || viewModel.isLoading)
            }
            .navigationTitle("Dashboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Sign Out") {
                        appState.logOut()
                    }
                    .foregroundColor(.red)
                }
            }
            .sheet(item: $selectedRide) { ride in
                RideDetailView(ride: ride)
                    .environmentObject(appState)
            }
            // If there's an active restored ride, show it
            .onAppear {
                if let restored = appState.restoredRide, !restored.status.isTerminal {
                    selectedRide = restored
                }
            }
        }
    }
}

#Preview {
    DashboardView()
        .environmentObject(AppState())
}
