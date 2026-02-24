import SwiftUI

struct ActiveRideView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ActiveRideViewModel

    init(ride: Ride) {
        _viewModel = StateObject(wrappedValue: ActiveRideViewModel(ride: ride))
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    // Status badge
                    StatusBadge(status: viewModel.ride.status)
                        .padding(.top, 8)

                    // Map placeholder (real app would embed MapKit here)
                    mapPlaceholder

                    // Ride info
                    rideInfoCard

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
            .navigationTitle("Active Ride")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !viewModel.isStarted {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Close") { dismiss() }
                    }
                }
                if viewModel.isStarted {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button(action: {
                            Task { await viewModel.completeRide() }
                        }) {
                            Label("Complete Ride", systemImage: "checkmark.seal.fill")
                        }
                        .disabled(viewModel.isLoading)
                        .fontWeight(.semibold)
                    }
                }
            }
            .alert("Conflict", isPresented: $viewModel.showConflictAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("This action is no longer valid. The ride state may have changed.")
            }
            .onAppear {
                appState.currentActiveRide = viewModel.ride
            }
            .onDisappear {
                appState.clearCurrentActiveRide()
            }
            .onChange(of: viewModel.ride) { _ in
                appState.currentActiveRide = viewModel.ride
            }
            .onChange(of: viewModel.isCompleted) { completed in
                if completed {
                    appState.clearCurrentActiveRide()
                    dismiss()
                }
            }
            .onChange(of: viewModel.isCancelled) { cancelled in
                if cancelled {
                    appState.clearCurrentActiveRide()
                    dismiss()
                }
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

    // MARK: - Map Placeholder

    private var mapPlaceholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.blue.opacity(0.08))
                .frame(height: 200)
            VStack(spacing: 8) {
                Image(systemName: "map.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.blue.opacity(0.4))
                Text("Live map view")
                    .font(.caption)
                    .foregroundColor(.secondary)
                if viewModel.isStarted {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                        Text("Sending location updates every 5s")
                            .font(.caption2)
                            .foregroundColor(.green)
                    }
                }
            }
        }
    }

    // MARK: - Ride Info Card

    private var rideInfoCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Circle().fill(Color.green).frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Pickup").font(.caption).foregroundColor(.green)
                    Text(viewModel.ride.pickup.address).font(.subheadline)
                }
            }
            Divider()
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2).fill(Color.red).frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dropoff").font(.caption).foregroundColor(.red)
                    Text(viewModel.ride.dropoff.address).font(.subheadline)
                }
            }
            if !viewModel.ride.locations.isEmpty {
                Divider()
                Text("Location updates: \(viewModel.ride.locations.count)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }

    // MARK: - Action Buttons

    @ViewBuilder
    private var actionButtons: some View {
        if viewModel.canStart {
            Button(action: {
                Task { await viewModel.startRide() }
            }) {
                Label("Start Ride", systemImage: "play.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            .disabled(viewModel.isLoading)
        }

        if viewModel.isStarted {
            Button(action: {
                Task { await viewModel.completeRide() }
            }) {
                Label("Complete Ride", systemImage: "checkmark.seal.fill")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(12)
            }
            .disabled(viewModel.isLoading)
        }

        if viewModel.canCancel {
            Button(action: {
                Task { await viewModel.cancelRide() }
            }) {
                Label("Cancel Ride", systemImage: "xmark.circle")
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
    }
}

#Preview {
    let ride = Ride(
        id: "preview-1",
        status: .accepted,
        driverId: "driver-001",
        pickup: Location(lat: 37.77, lng: -122.41, address: "123 Market St, SF"),
        dropoff: Location(lat: 37.78, lng: -122.40, address: "456 Mission St, SF"),
        locations: [],
        createdAt: Date(),
        updatedAt: Date()
    )
    ActiveRideView(ride: ride)
        .environmentObject(AppState())
}
