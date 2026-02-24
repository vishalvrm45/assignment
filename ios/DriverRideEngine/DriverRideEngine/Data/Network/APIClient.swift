import Foundation

// MARK: - API Errors

enum APIError: Error, LocalizedError {
    case invalidURL
    case noData
    case decodingError(Error)
    case authError          // 401 — token invalid/expired
    case conflictError      // 409 — invalid state transition
    case serverError(Int)   // 5xx
    case networkError(Error)
    case unknown(Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL:          return "Invalid URL"
        case .noData:              return "No data received"
        case .decodingError(let e): return "Decoding error: \(e.localizedDescription)"
        case .authError:           return "Authentication failed. Please log in again."
        case .conflictError:       return "Ride no longer available"
        case .serverError(let c):  return "Server error (\(c))"
        case .networkError(let e): return e.localizedDescription
        case .unknown(let c):      return "Unexpected status code: \(c)"
        }
    }
}

// MARK: - APIClient

/// URLSession-based async/await networking layer.
/// Automatically injects JWT from UserDefaults on every authenticated request.
final class APIClient {

    static let shared = APIClient()

    private let session: URLSession

    init(session: URLSession = .shared) {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        self.session = URLSession(configuration: config)
    }

    // MARK: - Token Management

    private var token: String? {
        get { UserDefaults.standard.string(forKey: "auth_token") }
        set { UserDefaults.standard.set(newValue, forKey: "auth_token") }
    }

    func storeToken(_ token: String) {
        self.token = token
    }

    func clearToken() {
        token = nil
        // Notify observers to show login screen
        NotificationCenter.default.post(name: .didReceiveUnauthorized, object: nil)
    }

    // MARK: - Generic Request

    @discardableResult
    func request<T: Decodable>(
        endpoint: Endpoint,
        body: Encodable? = nil,
        authenticated: Bool = true
    ) async throws -> T {
        var urlRequest = URLRequest(url: endpoint.url)
        urlRequest.httpMethod = endpoint.httpMethod
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Inject JWT
        if authenticated, let token = token {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        // Encode body
        if let body = body {
            urlRequest.httpBody = try JSONEncoder().encode(body)
        }

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            throw APIError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.noData
        }

        switch httpResponse.statusCode {
        case 200...299:
            break
        case 401:
            clearToken()
            throw APIError.authError
        case 409:
            throw APIError.conflictError
        case 500...599:
            throw APIError.serverError(httpResponse.statusCode)
        default:
            throw APIError.unknown(httpResponse.statusCode)
        }

        do {
            let decoder = JSONDecoder()
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.decodingError(error)
        }
    }
}

// MARK: - Notification Names

extension Notification.Name {
    static let didReceiveUnauthorized = Notification.Name("didReceiveUnauthorized")
}

// MARK: - Request/Response Types

struct LoginRequest: Encodable {
    let username: String
    let password: String
}

struct LoginResponse: Decodable {
    let token: String
    let driver: DriverInfo

    struct DriverInfo: Decodable {
        let id: String
        let name: String
        let username: String
    }
}

struct RidesListResponse: Decodable {
    let rides: [Ride]
}

struct RideResponse: Decodable {
    let ride: Ride
}

struct LocationRequest: Encodable {
    let lat: Double
    let lng: Double
}
