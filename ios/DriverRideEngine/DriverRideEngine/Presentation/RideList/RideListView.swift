import SwiftUI

struct RideListView: View {
    let rides: [Ride]
    @Binding var selectedRide: Ride?

    var body: some View {
        List(rides) { ride in
            RideRowView(ride: ride)
                .contentShape(Rectangle())
                .onTapGesture {
                    selectedRide = ride
                }
        }
        .listStyle(.plain)
    }
}

// MARK: - RideRowView

struct RideRowView: View {
    let ride: Ride

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                StatusBadge(status: ride.status)
                Spacer()
                Text(ride.createdAt, style: .relative)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Pickup
            HStack(spacing: 8) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 10, height: 10)
                Text(ride.pickup.address)
                    .font(.subheadline)
                    .lineLimit(1)
            }

            // Dropoff
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.red)
                    .frame(width: 10, height: 10)
                Text(ride.dropoff.address)
                    .font(.subheadline)
                    .lineLimit(1)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - StatusBadge

struct StatusBadge: View {
    let status: RideState

    var color: Color {
        switch status {
        case .idle:      return .gray
        case .requested: return .orange
        case .accepted:  return .blue
        case .started:   return .green
        case .completed: return .purple
        case .cancelled: return .red
        }
    }

    var body: some View {
        Text(status.displayName)
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .clipShape(Capsule())
    }
}

#Preview {
    RideListView(
        rides: [],
        selectedRide: .constant(nil)
    )
}
