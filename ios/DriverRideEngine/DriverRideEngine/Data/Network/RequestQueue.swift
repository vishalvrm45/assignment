import Foundation
import Network

// MARK: - QueuedRequest

private struct QueuedRequest {
    let endpoint: Endpoint
    let body: Encodable
    let retryCount: Int
    let maxRetries: Int = 3

    var canRetry: Bool { retryCount < maxRetries }

    func withIncrementedRetry() -> QueuedRequest {
        QueuedRequest(endpoint: endpoint, body: body, retryCount: retryCount + 1)
    }

    /// Exponential backoff: 1s, 2s, 4s, 8s...
    var backoffDelay: TimeInterval {
        return pow(2.0, Double(retryCount))
    }
}

// MARK: - RequestQueue

/// Serial offline request queue with exponential backoff.
/// Stores failed location updates and flushes when network is restored.
final class RequestQueue {

    static let shared = RequestQueue()

    private var queue: [QueuedRequest] = []
    private let serialQueue = DispatchQueue(label: "com.driverride.requestqueue")
    private let monitor = NWPathMonitor()
    private var isOnline = true
    private var isFlushing = false

    init() {
        startMonitoring()
    }

    // MARK: - Network Monitoring

    private func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self = self else { return }
            let wasOffline = !self.isOnline
            self.isOnline = (path.status == .satisfied)

            if self.isOnline && wasOffline {
                print("[RequestQueue] Network restored. Flushing \(self.queue.count) queued request(s).")
                self.flushQueue()
            }
        }
        monitor.start(queue: DispatchQueue(label: "com.driverride.networkmonitor"))
    }

    // MARK: - Enqueue

    /// Enqueues a failed request for retry.
    func enqueue(endpoint: Endpoint, body: Encodable) {
        serialQueue.async { [weak self] in
            guard let self = self else { return }
            let request = QueuedRequest(endpoint: endpoint, body: body, retryCount: 0)
            self.queue.append(request)
            print("[RequestQueue] Enqueued request. Queue size: \(self.queue.count)")
        }
    }

    // MARK: - Flush

    /// Attempts to send all queued requests sequentially.
    func flushQueue() {
        serialQueue.async { [weak self] in
            guard let self = self, !self.isFlushing, !self.queue.isEmpty else { return }
            self.isFlushing = true
            self.processNext()
        }
    }

    private func processNext() {
        guard !queue.isEmpty else {
            isFlushing = false
            return
        }

        let request = queue.removeFirst()

        Task {
            do {
                let _: EmptyResponse = try await APIClient.shared.request(
                    endpoint: request.endpoint,
                    body: request.body
                )
                print("[RequestQueue] Request succeeded. Remaining: \(self.queue.count)")
            } catch {
                print("[RequestQueue] Request failed: \(error.localizedDescription)")
                if request.canRetry {
                    let delay = request.backoffDelay
                    print("[RequestQueue] Retrying in \(delay)s (attempt \(request.retryCount + 1)/\(request.maxRetries))")
                    try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    self.serialQueue.async {
                        self.queue.insert(request.withIncrementedRetry(), at: 0)
                    }
                } else {
                    print("[RequestQueue] Max retries exceeded. Dropping request.")
                }
            }

            self.serialQueue.async {
                self.processNext()
            }
        }
    }
}

// MARK: - EmptyResponse

/// Used for endpoints that return minimal or empty bodies.
private struct EmptyResponse: Decodable {}
