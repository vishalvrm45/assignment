import SwiftUI

struct RideDetailView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: RideDetailViewModel
    @State private var navigateToActiveRide = false

    init(ride: Ride) {
        _viewModel = StateObject(wrappedValue: RideDetailViewModel(ride: ride))
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Status
                    StatusBadge(status: viewModel.ride.status)
                        .padding(.top, 8)

                    // Pickup / Dropoff card
                    locationCard

                    // Error message
                    if let error = viewModel.errorMessage {
                        Text(error)
                            .foregroundColor(.red)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }

                    // Action buttons
                    actionButtons
                }
                .padding()
            }
            .navigationTitle("Ride Detail")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Close") { dismiss() }
                }
            }
            .alert("Ride No Longer Available",
                   isPresented: $viewModel.showConflictAlert) {
                Button("OK", role: .cancel) { dismiss() }
            } message: {
                Text("This ride was already accepted by another driver.")
            }
            .sheet(isPresented: $viewModel.shouldNavigateToActiveRide) {
                ActiveRideView(ride: viewModel.ride)
                    .environmentObject(appState)
            }
            .sheet(isPresented: $navigateToActiveRide) {
                ActiveRideView(ride: viewModel.ride)
                    .environmentObject(appState)
            }
            .overlay {
                if viewModel.isLoading {
                    ProgressView()
                        .padding(24)
                        .background(.ultraThinMaterial)
                        .cornerRadius(12)
                }
            }
        }
    }

    // MARK: - Location Card

    private var locationCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Label("Pickup", systemImage: "mappin.circle.fill")
                .font(.caption)
                .foregroundColor(.green)
            Text(viewModel.ride.pickup.address)
                .font(.subheadline)

            Divider()

            Label("Dropoff", systemImage: "mappin.and.ellipse")
                .font(.caption)
                .foregroundColor(.red)
            Text(viewModel.ride.dropoff.address)
                .font(.subheadline)
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

    // MARK: - Action Buttons

    @ViewBuilder
    private var actionButtons: some View {
        if viewModel.canAccept {
            Button(action: {
                Task { await viewModel.acceptRide() }
            }) {
                Label("Accept Ride", systemImage: "checkmark.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            .disabled(viewModel.isLoading)
        }

        // When ride is already accepted or started (e.g. restored), allow continuing to Active Ride
        if viewModel.ride.status == .accepted || viewModel.ride.status == .started {
            Button(action: {
                navigateToActiveRide = true
            }) {
                Label("Continue to Active Ride", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
        }

        if viewModel.canCancel {
            Button(action: {
                Task { await viewModel.cancelRide() }
            }) {
                Label("Cancel Ride", systemImage: "xmark.circle.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red.opacity(0.1))
                    .foregroundColor(.red)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.red, lineWidth: 1)
                    )
            }
            .disabled(viewModel.isLoading)
        }

        if viewModel.ride.status.isTerminal {
            Text(viewModel.ride.status == .cancelled ? "Ride was cancelled." : "Ride completed.")
                .foregroundColor(.secondary)
                .font(.subheadline)
        }
    }
}

#Preview {
    let sampleRide = Ride(
        id: "1",
        status: .requested,
        driverId: nil,
        pickup: Location(lat: 37.77, lng: -122.41, address: "123 Market St, SF"),
        dropoff: Location(lat: 37.78, lng: -122.40, address: "456 Mission St, SF"),
        locations: [],
        createdAt: Date(),
        updatedAt: Date()
    )
    RideDetailView(ride: sampleRide)
        .environmentObject(AppState())
}
