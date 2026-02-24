import Foundation

// MARK: - RideStateMachine

/// Pure value-type state machine for driver ride transitions.
/// All logic is static and throws on invalid transitions.
struct RideStateMachine {

    // MARK: - Errors

    enum TransitionError: Error, LocalizedError, Equatable {
        case invalidTransition(from: RideState, to: RideState)
        case cancelNotAllowed

        var errorDescription: String? {
            switch self {
            case .invalidTransition(let from, let to):
                return "Cannot transition from \(from.displayName) to \(to.displayName)"
            case .cancelNotAllowed:
                return "Ride cannot be cancelled after it has started"
            }
        }
    }

    // MARK: - Valid Transitions

    /// Defines all allowable forward transitions.
    static let validTransitions: [RideState: Set<RideState>] = [
        .idle:      [.requested],
        .requested: [.accepted, .cancelled],
        .accepted:  [.started, .cancelled],
        .started:   [.completed],
        .completed: [],
        .cancelled: [],
    ]

    // MARK: - Transition

    /// Validates and returns the next state.
    /// - Parameters:
    ///   - current: The current `RideState`.
    ///   - next: The desired target `RideState`.
    /// - Throws: `TransitionError.cancelNotAllowed` if attempting to cancel from STARTED+,
    ///           `TransitionError.invalidTransition` for all other invalid transitions.
    /// - Returns: The `next` state if the transition is valid.
    @discardableResult
    static func transition(from current: RideState, to next: RideState) throws -> RideState {
        // Special case: cancelling from a non-cancellable state
        if next == .cancelled && (current == .started || current == .completed) {
            throw TransitionError.cancelNotAllowed
        }

        guard let allowed = validTransitions[current], allowed.contains(next) else {
            throw TransitionError.invalidTransition(from: current, to: next)
        }

        return next
    }

    // MARK: - Query Helpers

    /// Returns true if the given state can accept a cancel action.
    static func canCancel(from state: RideState) -> Bool {
        return state == .requested || state == .accepted
    }

    /// Returns all valid next states from the current state.
    static func availableTransitions(from state: RideState) -> Set<RideState> {
        return validTransitions[state] ?? []
    }
}
