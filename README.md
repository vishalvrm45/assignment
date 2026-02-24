# Driver Ride State Engine

A complete assignment submission: native iOS app (Swift/SwiftUI) implementing a driver ride state engine, plus a Node.js REST API.

**Prerequisites:** Node.js (v18+), Xcode (iOS 16+ simulator).

---

## Quick Start

### Backend (Node.js)

```bash
cd backend
cp .env.example .env          # required for JWT (login will fail without it)
npm install
npm start                    # server on http://localhost:3000
npm test                     # run all 27 API tests
```

### iOS App (Swift / SwiftUI)

```bash
open ios/DriverRideEngine/DriverRideEngine.xcodeproj
```

1. Select an iPhone simulator (iOS 16+)
2. Press **Cmd+R** to build & run
3. Press **Cmd+U** to run the 10 unit tests

> **Important:** The iOS app connects to `http://localhost:3000`. Start the backend before running the simulator.

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────┐
│                  iOS App (SwiftUI)                   │
│                                                     │
│  ┌──────────┐   ┌────────────┐   ┌───────────────┐  │
│  │  Login   │   │ Dashboard  │   │  ActiveRide   │  │
│  │  View    │──▶│ View       │──▶│  View         │  │
│  └──────────┘   └────────────┘   └───────────────┘  │
│       │               │                 │            │
│  ┌────▼──────────────▼─────────────────▼──────────┐ │
│  │            ViewModels (@MainActor)              │ │
│  └─────────────────────┬───────────────────────────┘ │
│                        │                             │
│  ┌─────────────────────▼───────────────────────────┐ │
│  │              Domain Layer                        │ │
│  │  RideStateMachine (pure, throws on invalid)      │ │
│  │  Ride / RideState models (Codable)               │ │
│  └─────────────────────┬───────────────────────────┘ │
│                        │                             │
│  ┌─────────────────────▼───────────────────────────┐ │
│  │              Data Layer                          │ │
│  │  APIClient (URLSession + JWT injection)          │ │
│  │  RequestQueue (offline queue + backoff retry)    │ │
│  │  RidePersistenceManager (UserDefaults JSON)      │ │
│  └─────────────────────┬───────────────────────────┘ │
└────────────────────────┼────────────────────────────┘
                         │ HTTP/JSON
┌────────────────────────▼────────────────────────────┐
│                  Node.js API (Express)                │
│                                                     │
│  POST /login          → JWT issued                   │
│  GET  /rides          → list (filter by status)      │
│  POST /rides/:id/accept    → REQUESTED → ACCEPTED    │
│  POST /rides/:id/start     → ACCEPTED  → STARTED     │
│  POST /rides/:id/complete  → STARTED   → COMPLETED   │
│  POST /rides/:id/cancel    → REQ|ACC   → CANCELLED   │
│  POST /rides/:id/location  → append GPS point        │
│                                                     │
│  Per-ride Mutex (async-mutex) prevents double-accept │
│  In-memory Map store + seed data on startup          │
└─────────────────────────────────────────────────────┘
```

---

## State Machine

```
           ┌─────────────────────────────────────┐
           │                                     │
  ┌────────▼────────┐    accept    ┌─────────────┴──────┐
  │    REQUESTED    │─────────────▶│     ACCEPTED       │
  └─────────────────┘              └────────────────────┘
           │                               │ start
           │ cancel                        ▼
           │                      ┌────────────────────┐
           │                      │      STARTED       │
           │                      └────────────────────┘
           │                               │ complete
           │                               ▼
           │                      ┌────────────────────┐
           └──────────────────────▶     COMPLETED      │
                (or cancel from   └────────────────────┘
                 ACCEPTED)
                    │
                    ▼
           ┌────────────────────┐
           │     CANCELLED      │
           └────────────────────┘
```

Invalid transitions throw `RideStateMachine.TransitionError` on iOS and return `HTTP 409` from the API.

---

## Project Structure

```
assignment/
├── README.md
├── backend/
│   ├── src/
│   │   ├── index.js              # Express app entry point
│   │   ├── seed.js               # Loads mock rides on startup
│   │   ├── routes/
│   │   │   ├── auth.js           # POST /login
│   │   │   └── rides.js          # All ride endpoints
│   │   ├── middleware/
│   │   │   └── auth.js           # JWT verification
│   │   └── store/
│   │       └── rideStore.js      # In-memory Map + per-ride Mutex
│   ├── tests/
│   │   ├── auth.test.js          # 9 auth tests
│   │   └── rides.test.js         # 18 ride tests
│   ├── package.json
│   └── .env.example
└── ios/
    └── DriverRideEngine/
        ├── DriverRideEngine.xcodeproj
        └── DriverRideEngine/
            ├── App/
            │   ├── DriverRideEngineApp.swift   # @main, ScenePhase persistence
            │   └── AppState.swift              # Auth state, ride restoration
            ├── Domain/
            │   ├── Models/Ride.swift           # Ride, RideState, Location
            │   └── StateMachine/
            │       └── RideStateMachine.swift  # Pure transition logic
            ├── Data/
            │   ├── Network/
            │   │   ├── APIClient.swift         # URLSession, JWT, error mapping
            │   │   ├── Endpoints.swift         # All endpoint definitions
            │   │   └── RequestQueue.swift      # Offline queue + backoff
            │   └── Persistence/
            │       └── RidePersistenceManager.swift
            ├── Presentation/
            │   ├── Login/
            │   ├── Dashboard/
            │   ├── RideList/
            │   ├── RideDetail/
            │   └── ActiveRide/
            └── Tests/
                └── RideStateMachineTests.swift  # 10 XCTest unit tests
```

---

## API Reference

### Authentication

| Method | Path     | Body                        | Response             |
|--------|----------|-----------------------------|----------------------|
| POST   | /login   | `{username, password}`      | `{token, driver}`    |

**Mock credentials:**
- `driver1` / `pass123`
- `driver2` / `pass456`

### Rides (require `Authorization: Bearer <token>`)

| Method | Path                    | Description                         |
|--------|-------------------------|-------------------------------------|
| GET    | /rides?status=REQUESTED | List rides, optional status filter  |
| POST   | /rides/:id/accept       | Accept a ride (mutex-protected)     |
| POST   | /rides/:id/start        | Start the ride                      |
| POST   | /rides/:id/complete     | Complete the ride                   |
| POST   | /rides/:id/cancel       | Cancel (REQUESTED or ACCEPTED only) |
| POST   | /rides/:id/location     | Append GPS point (STARTED only). Body: `{ lat, lng }` |

**Error codes:**
- `400` — missing/invalid request body
- `401` — missing or invalid JWT
- `404` — ride not found
- `409` — invalid state transition (or double-accept race)

---

## Key Features

### Concurrency Control (Backend)
Each ride has its own `async-mutex` Mutex instance. The `/accept` handler acquires the per-ride lock before checking status, preventing two drivers from simultaneously accepting the same ride. The second driver receives `409 { error: "Ride already accepted" }`.

### Offline Queue + Retry (iOS)
`RequestQueue` uses `NWPathMonitor` to watch connectivity. When the device goes offline during an active ride, location updates are enqueued instead of dropped. On reconnect, they are flushed sequentially with exponential backoff: 1s → 2s → 4s (max 3 retries).

### Ride Persistence & Recovery (iOS)
When the app moves to background (`ScenePhase.background`), the active ride is JSON-encoded to `UserDefaults`. On next launch, `RidePersistenceManager.restore()` loads the ride if it was in a non-terminal state. If the ride was `STARTED`, the location timer resumes automatically.

### State Machine (iOS)
`RideStateMachine` is a pure value-type `struct` with static methods. Calling `transition(from:to:)` either returns the new state or throws a typed error (`invalidTransition` or `cancelNotAllowed`). ViewModels catch these errors and surface alerts rather than allowing silent failures.

---

## Verification Checklist

```
☐ cd backend && npm test             # 27 tests pass
☐ Open Xcode → Cmd+U                 # 10 unit tests pass
☐ Full flow: Login → Accept → Start → Complete
☐ Offline test: disable WiFi in simulator → location queued → re-enable → flush
☐ 409 test: open two simulator instances, have both accept same ride
```

## Assignment Requirements Checklist (SD01 Native + Backend)

| Requirement | Status | Where |
|-------------|--------|--------|
| **Part A — Native (iOS)** | | |
| Ride states: IDLE → REQUESTED → ACCEPTED → STARTED → COMPLETED; CANCELLED before STARTED | ✅ | `RideStateMachine.swift`, backend `VALID_TRANSITIONS` |
| Invalid transitions rejected | ✅ | iOS throws; API returns 409 |
| Login (mock/simple) | ✅ | `LoginView` + POST /login |
| Dashboard with Online/Offline toggle | ✅ | `DashboardView` + `DashboardViewModel.isOnline` |
| Fetch Ride Requests | ✅ | GET /rides, "Fetch Ride Requests" button |
| Ride Detail (Accept, Start, Complete, Cancel before start) | ✅ | `RideDetailView`, `ActiveRideView` |
| Active Ride screen + simulated location updates | ✅ | `ActiveRideView`, 5s timer in `ActiveRideViewModel` |
| Location every 5s when STARTED, POST /rides/:id/location | ✅ | `ActiveRideViewModel.startLocationTimer()`, `Endpoints.postLocation` |
| Retry on failure + backoff | ✅ | `RequestQueue` (exponential backoff, max 3 retries) |
| Persist ride state locally; restore on restart | ✅ | `RidePersistenceManager`, `AppState.currentActiveRide` + background save |
| Error handling: timeouts, 401, 409, offline queueing | ✅ | `APIClient` (401→authError, 409→conflictError), `RequestQueue` |
| MVVM / Clean separation (UI, domain, networking, persistence) | ✅ | Presentation/ Domain/ Data/ in iOS; README Trade-offs |
| Min 6 unit tests for state transitions | ✅ | `RideStateMachineTests` (10 tests) |
| **Part B — Node.js API** | | |
| POST /login, GET /rides?status=..., POST accept/start/complete/cancel/location | ✅ | `auth.js`, `rides.js` |
| 409 when ride already accepted (concurrency) | ✅ | Per-ride mutex in `rides.js` accept handler |
| **Deliverables** | | |
| README: setup, architecture, assumptions, tradeoffs, production notes | ✅ | This README |
| Simple architecture/data flow diagram | ✅ | ASCII diagrams in README (Architecture Overview + State Machine) |

---

## Assumptions

1. **In-memory store** — rides reset on server restart; no database required for this assignment.
2. **Mock authentication** — hardcoded `driver1`/`driver2`; no real password hashing.
3. **Simulated GPS** — the iOS app generates coordinates by adding a small random delta to the pickup location every 5 seconds; no real `CLLocationManager` integration.
4. **Single driver per ride** — the server does not enforce that only the assigned driver can start/complete; any authenticated driver can perform transitions (reasonable simplification for a demo).
5. **No push notifications** — ride updates are pull-based (fetch button on dashboard).

---

## Trade-offs & Design Decisions

| Decision | Choice | Alternative | Reason |
|----------|--------|-------------|--------|
| iOS Architecture | MVVM | Clean Architecture / VIPER | MVVM maps directly to SwiftUI's `@Published`/`ObservableObject`; lower boilerplate for 2-day scope |
| Persistence | UserDefaults | CoreData / SwiftData | Sufficient for a single `Ride` object; no migration complexity |
| Concurrency control | `async-mutex` per ride | DB transactions / Redis | Simpler in-process solution; correct for single-server in-memory store |
| Offline queue | `NWPathMonitor` + OperationQueue | CoreData sync engine | Lightweight; only needs to buffer location updates |
| JWT storage | UserDefaults | Keychain | Simpler for demo; Keychain preferred in production |
| Location updates | 5s timer + random delta | `CLLocationManager` | No real GPS needed; avoids permission dialogs in simulator |

---

## Production Improvements

1. **Database** — Replace in-memory store with PostgreSQL/MySQL for persistence and multi-server support.
2. **Redis** — Use Redis for ride state and mutex (distributed lock via `SET NX EX`).
3. **Real GPS** — Integrate `CLLocationManager` with background location mode enabled.
4. **Push Notifications** — Notify drivers of new ride requests via APNs instead of manual polling.
5. **WebSockets** — Real-time ride status updates so the passenger app stays in sync.
6. **Keychain** — Store JWT in iOS Keychain instead of UserDefaults.
7. **Refresh Tokens** — 24h JWT expiry is too short for real use; implement refresh token rotation.
8. **Rate Limiting** — Add express-rate-limit to prevent brute-force on `/login`.
9. **Input Validation** — Add `zod` or `joi` schema validation on all API inputs.
10. **Observability** — Add structured logging (Winston/Pino) and metrics (Prometheus/Datadog).
