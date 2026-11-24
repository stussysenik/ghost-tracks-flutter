# Ghost Tracks — developer board

## Active mutable

- **Product**: discover hidden shapes in city streets; summon a "ghost line" snapped to real OSM streets; export GPX; follow it; post the art.
- **Shape**: Flutter client, fully decoupled from the backend over an HTTP contract. With `GHOST_BACKEND_URL` unset the client runs the identical local engine (demo mode, zero secrets).
- **Stack**: Flutter 3.41 / Dart 3.11, `flutter_map` (OSM tiles, keyless), `http`, `shared_preferences`, `geolocator`, `share_plus`.
- **Layers**: `domain` (pure types) → `logic` (pure math) → `services` (I/O adapters) → `state` (reducers + controllers) → `ui` (screens) → `app`.
- **Design contract**: see `DESIGN.md`. Tokens only; metrics hidden in the generator (Law 2); HIG interaction law.
- **Backend**: reference FastAPI service in `backend/` implements the same HTTP contract and the same grading math.

## Architecture / data flow

```mermaid
flowchart LR
  UI[ui: Discover / Library / Run] --> State[state: reducers + controllers]
  State --> Svc{services seam}
  Svc -->|GHOST_BACKEND_URL set| Remote[RemoteBackend  HTTP]
  Svc -->|unset| Local[LocalDemo engine + OSM/Nominatim]
  Remote --> FastAPI[backend/ FastAPI]
  Local --> OSRM[OSRM routing]
  Local --> Nominatim[Nominatim places]
  State --> Logic[logic: compile/eval/fit/grade/stats]
  Logic --> Domain[domain: immutable types]
  State --> Store[(shared_preferences: library, deviceId, licenseKey)]
```

## Tasks (append-only)

- [x] Scaffold Flutter project + toolchain verification
- [x] Port domain models (geo, shape DSL, route, neighborhood, errors)
- [x] Port pure logic (geo math, compile, eval, fit, draw, generate, grading, run stats)
- [x] Unit tests for pure logic + state machines
- [x] Service seam (HTTP client + local demo, OSRM, Nominatim, GPX, storage, credits)
- [x] State machines + controllers (generation, drawing, run, location, credits)
- [x] Theme tokens (ghost-light / ghost-dark)
- [x] UI: Discover, Library, Run + components + drawing overlay
- [x] Reference FastAPI backend with mirrored engine
- [x] Docs (README, DESIGN, journal, board) + `verify.sh`
- [x] `flutter analyze` + `flutter test` green
- [x] 2026-11-25 — README run commands made exact (`-d`, venv, emulator ids) and each path executed
- [x] 2026-11-25 — root `./dev` manifest: `web`, `ios`, `all`; README run table synced

## Review

- `dart analyze lib test tool` → 0 issues; `flutter test` → 52 pass; backend `unittest` → 9 pass; live endpoint probes → green.
- Client/backend parity pinned by `tool/parity.dart` and a unit test; both emit RNG `[0.601103752, 0.448290559, 0.852465793]` for seed 42.
- Visual proof from iPhone 16 / iOS 18.6 simulator (FlowDeck captures):
  - `docs/mocks/2026-11-24-ghost-tracks-flutter/discover-empty.png` — map + dock + neon summon button
  - `docs/mocks/2026-11-24-ghost-tracks-flutter/discover-ghost-line.png` — summoned line, grades, route dock, 3 credits
  - `docs/mocks/2026-11-24-ghost-tracks-flutter/library.png` — saved route after Save
  - `docs/mocks/2026-11-24-ghost-tracks-flutter/run.png` — live run readback + Start run
- Interactions verified on-device: Summon → grades → Save → Library row; tab navigation; Run screen renders.
- README run path verified on this machine: `flutter emulators --launch apple_ios_simulator`, `flutter devices`, `flutter run -d ios`, and the backend venv → `uvicorn main:app --port 8199` → `/health` probe.
