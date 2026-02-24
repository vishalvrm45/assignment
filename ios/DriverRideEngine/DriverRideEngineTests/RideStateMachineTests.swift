import XCTest
@testable import DriverRideEngine

final class RideStateMachineTests: XCTestCase {

    // MARK: - Valid Transitions

    /// Test 1: idle → requested
    func testIdleToRequested() throws {
        let result = try RideStateMachine.transition(from: .idle, to: .requested)
        XCTAssertEqual(result, .requested)
    }

    /// Test 2: requested → accepted
    func testRequestedToAccepted() throws {
        let result = try RideStateMachine.transition(from: .requested, to: .accepted)
        XCTAssertEqual(result, .accepted)
    }

    /// Test 3: accepted → started
    func testAcceptedToStarted() throws {
        let result = try RideStateMachine.transition(from: .accepted, to: .started)
        XCTAssertEqual(result, .started)
    }

    /// Test 4: started → completed
    func testStartedToCompleted() throws {
        let result = try RideStateMachine.transition(from: .started, to: .completed)
        XCTAssertEqual(result, .completed)
    }

    /// Test 5: cancel from requested (allowed)
    func testCancelFromRequested() throws {
        let result = try RideStateMachine.transition(from: .requested, to: .cancelled)
        XCTAssertEqual(result, .cancelled)
    }

    /// Test 6: cancel from accepted (allowed)
    func testCancelFromAccepted() throws {
        let result = try RideStateMachine.transition(from: .accepted, to: .cancelled)
        XCTAssertEqual(result, .cancelled)
    }

    // MARK: - Invalid Transitions

    /// Test 7: cancel from started — must throw cancelNotAllowed
    func testCancelFromStarted() {
        XCTAssertThrowsError(
            try RideStateMachine.transition(from: .started, to: .cancelled)
        ) { error in
            guard let transitionError = error as? RideStateMachine.TransitionError else {
                XCTFail("Expected RideStateMachine.TransitionError, got \(error)")
                return
            }
            if case .cancelNotAllowed = transitionError {
                // Expected
            } else {
                XCTFail("Expected .cancelNotAllowed, got \(transitionError)")
            }
        }
    }

    /// Test 8: idle → completed (invalid, skips states)
    func testInvalidTransitionIdleToCompleted() {
        XCTAssertThrowsError(
            try RideStateMachine.transition(from: .idle, to: .completed)
        ) { error in
            guard let transitionError = error as? RideStateMachine.TransitionError else {
                XCTFail("Expected RideStateMachine.TransitionError, got \(error)")
                return
            }
            if case .invalidTransition(let from, let to) = transitionError {
                XCTAssertEqual(from, .idle)
                XCTAssertEqual(to, .completed)
            } else {
                XCTFail("Expected .invalidTransition, got \(transitionError)")
            }
        }
    }

    // MARK: - Additional Edge Cases

    /// completed state is terminal — no further transitions
    func testCompletedIsTerminal() {
        XCTAssertThrowsError(
            try RideStateMachine.transition(from: .completed, to: .started)
        )
    }

    /// cancelled state is terminal
    func testCancelledIsTerminal() {
        XCTAssertThrowsError(
            try RideStateMachine.transition(from: .cancelled, to: .requested)
        )
    }

    /// canCancel helper is correct
    func testCanCancelHelper() {
        XCTAssertTrue(RideStateMachine.canCancel(from: .requested))
        XCTAssertTrue(RideStateMachine.canCancel(from: .accepted))
        XCTAssertFalse(RideStateMachine.canCancel(from: .started))
        XCTAssertFalse(RideStateMachine.canCancel(from: .completed))
        XCTAssertFalse(RideStateMachine.canCancel(from: .cancelled))
    }

    /// availableTransitions helper
    func testAvailableTransitions() {
        let fromAccepted = RideStateMachine.availableTransitions(from: .accepted)
        XCTAssertEqual(fromAccepted, [.started, .cancelled])

        let fromCompleted = RideStateMachine.availableTransitions(from: .completed)
        XCTAssertTrue(fromCompleted.isEmpty)
    }
}
