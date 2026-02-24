import Foundation

// MARK: - RideState

enum RideState: String, Codable, CaseIterable, Equatable {
    case idle       = "IDLE"
    case requested  = "REQUESTED"
    case accepted   = "ACCEPTED"
    case started    = "STARTED"
    case completed  = "COMPLETED"
    case cancelled  = "CANCELLED"

    var displayName: String {
        switch self {
        case .idle:      return "Idle"
        case .requested: return "Requested"
        case .accepted:  return "Accepted"
        case .started:   return "Started"
        case .completed: return "Completed"
        case .cancelled: return "Cancelled"
        }
    }

    /// Terminal states cannot be transitioned further.
    var isTerminal: Bool {
        self == .completed || self == .cancelled
    }
}

// MARK: - Location

struct Location: Codable, Equatable {
    let lat: Double
    let lng: Double
    let address: String
}

// MARK: - LocationPoint

struct LocationPoint: Codable, Equatable {
    let lat: Double
    let lng: Double
    let timestamp: Date
}

// MARK: - Ride

struct Ride: Codable, Identifiable, Equatable {
    let id: String
    var status: RideState
    var driverId: String?
    let pickup: Location
    let dropoff: Location
    var locations: [LocationPoint]
    let createdAt: Date
    var updatedAt: Date

    // MARK: Memberwise init (needed because we supply a custom Codable init)
    init(id: String,
         status: RideState,
         driverId: String? = nil,
         pickup: Location,
         dropoff: Location,
         locations: [LocationPoint] = [],
         createdAt: Date = Date(),
         updatedAt: Date = Date()) {
        self.id = id
        self.status = status
        self.driverId = driverId
        self.pickup = pickup
        self.dropoff = dropoff
        self.locations = locations
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    // MARK: Codable keys to match backend JSON
    enum CodingKeys: String, CodingKey {
        case id, status, driverId, pickup, dropoff, locations, createdAt, updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id        = try container.decode(String.self, forKey: .id)
        status    = try container.decode(RideState.self, forKey: .status)
        driverId  = try container.decodeIfPresent(String.self, forKey: .driverId)
        pickup    = try container.decode(Location.self, forKey: .pickup)
        dropoff   = try container.decode(Location.self, forKey: .dropoff)

        // Locations may be absent in some responses
        locations = (try? container.decode([LocationPoint].self, forKey: .locations)) ?? []

        // Parse ISO8601 dates
        let formatter = ISO8601DateFormatter()
        let createdStr = try container.decode(String.self, forKey: .createdAt)
        let updatedStr = try container.decode(String.self, forKey: .updatedAt)
        createdAt = formatter.date(from: createdStr) ?? Date()
        updatedAt = formatter.date(from: updatedStr) ?? Date()
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(status, forKey: .status)
        try container.encodeIfPresent(driverId, forKey: .driverId)
        try container.encode(pickup, forKey: .pickup)
        try container.encode(dropoff, forKey: .dropoff)
        try container.encode(locations, forKey: .locations)

        let formatter = ISO8601DateFormatter()
        try container.encode(formatter.string(from: createdAt), forKey: .createdAt)
        try container.encode(formatter.string(from: updatedAt), forKey: .updatedAt)
    }
}
