import Foundation

@MainActor
final class LoginViewModel: ObservableObject {

    @Published var username = ""
    @Published var password = ""
    @Published var isLoading = false
    @Published var errorMessage: String? = nil

    private let apiClient = APIClient.shared

    var canLogin: Bool {
        !username.trimmingCharacters(in: .whitespaces).isEmpty &&
        !password.isEmpty
    }

    func login(appState: AppState) async {
        guard canLogin else { return }
        isLoading = true
        errorMessage = nil

        do {
            let response: LoginResponse = try await apiClient.request(
                endpoint: .login,
                body: LoginRequest(username: username, password: password),
                authenticated: false
            )
            appState.logIn(
                token: response.token,
                driverName: response.driver.name,
                driverId: response.driver.id
            )
        } catch {
            errorMessage = error.localizedDescription
        }

        isLoading = false
    }
}
