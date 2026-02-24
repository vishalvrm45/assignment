import Foundation

// MARK: - Endpoints

/// Centralised definition of all API endpoints.
enum Endpoint {
    static let baseURL = URL(string: "http://localhost:3000")!

    case login
    case rides(status: String?)
    case acceptRide(id: String)
    case startRide(id: String)
    case completeRide(id: String)
    case cancelRide(id: String)
    case postLocation(id: String)

    // MARK: - URL

    var url: URL {
        switch self {
        case .login:
            return Endpoint.baseURL.appendingPathComponent("login")
        case .rides(let status):
            var components = URLComponents(url: Endpoint.baseURL.appendingPathComponent("rides"),
                                           resolvingAgainstBaseURL: false)!
            if let status = status {
                components.queryItems = [URLQueryItem(name: "status", value: status)]
            }
            return components.url!
        case .acceptRide(let id):
            return Endpoint.baseURL.appendingPathComponent("rides/\(id)/accept")
        case .startRide(let id):
            return Endpoint.baseURL.appendingPathComponent("rides/\(id)/start")
        case .completeRide(let id):
            return Endpoint.baseURL.appendingPathComponent("rides/\(id)/complete")
        case .cancelRide(let id):
            return Endpoint.baseURL.appendingPathComponent("rides/\(id)/cancel")
        case .postLocation(let id):
            return Endpoint.baseURL.appendingPathComponent("rides/\(id)/location")
        }
    }

    // MARK: - HTTP Method

    var httpMethod: String {
        switch self {
        case .login, .acceptRide, .startRide, .completeRide, .cancelRide, .postLocation:
            return "POST"
        case .rides:
            return "GET"
        }
    }
}
