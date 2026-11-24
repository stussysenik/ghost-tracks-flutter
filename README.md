# 👻 Ghost Tracks (Flutter)

Discover hidden shapes in city streets. Pick a neighborhood, describe a shape ("a fox"), or draw on the map. Ghost Tracks proposes a recognizable figure, snaps it onto real OpenStreetMap streets with measured precision, and draws the **ghost line**. Export GPX, follow the line, post the art.

**Summon in any city on Earth — no API keys, no account.** Shapes are generated and graded on-device, snapped to real streets via OSRM, and places are resolved via Nominatim. The Flutter client is fully decoupled from the backend: with `GHOST_BACKEND_URL` unset it runs the same pure engine locally; set it to switch to the included FastAPI service without touching UI or state code.

## Features

- **Summon Anywhere** — Nominatim place search, bbox clamped to a runnable 5 km window, snapped to OSM streets with sport-matched foot/bike profiles.
- **Generate / Describe / Draw** — seeded, sport-aware shape generation; text ideation; freehand stroke with a live S/A/B/C grade.
- **Honest Contract Badges** — loop closure, distance match (best-effort reported truthfully), and repeat ratio from the same grading math the backend uses.
- **Live Run Tracking** — GPS breadcrumb with distance, elapsed, and current/average pace; finite-state machine forbids impossible states.
- **Local-First Library** — `shared_preferences`, anonymous device id, no mandatory sign-in, server-sync-ready.
- **GPX Export Gate** — one export consumes exactly one credit, decided server-side; local demo seeds a balance so the loop runs with zero secrets.
- **Token-only Design** — `ghost-light` / `ghost-dark` palettes; neon `$ghostLine` as the hero; metrics hidden in the generator.

## Architecture

```
lib/
  domain/     pure immutable types (geo, shape DSL, route, neighborhood, errors)
  logic/      pure math (compile, eval, fit, draw, generate, grading, run stats)
  services/   I/O adapters behind abstract seams (HTTP, OSRM, Nominatim, GPX, storage, location)
  state/      pure reducers + thin ChangeNotifier controllers
  theme/      token scales and palettes
  ui/         screens and dumb presentational components
app.dart      composition root — one service container, one controller set, three tabs
backend/      reference FastAPI service with the mirrored pure engine
```

Dependency rule: `ui → state → services → logic → domain`. Inner layers never import outer ones. `domain` and `logic` have zero I/O.

```mermaid
flowchart LR
  UI[ui: Discover / Library / Run] --> State[state: reducers + controllers]
  State --> Seam{services/contracts.dart}
  Seam -->|GHOST_BACKEND_URL set| Remote[RemoteBackend HTTP]
  Seam -->|unset| Local[LocalDemoBackend + pure engine]
  Remote --> FastAPI[backend/ FastAPI]
  Local --> OSRM[OSRM routing]
  Local --> Nominatim[Nominatim places]
  State --> Store[(shared_preferences)]
```

## Run

All commands run from `/Users/s3nik/Desktop/ghost-tracks-flutter` (the repo root).

| Command | Surfaces |
| --- | --- |
| `./dev web` | Chrome only — http://localhost:8080 |
| `./dev ios` | iOS simulator only |
| `./dev all` (or bare `./dev`) | both at once; Ctrl+C stops both |
| `./verify.sh` | analyzer + Flutter tests + backend tests + parity |

Arguments after the surface name pass straight through to `flutter run`, for
example `./dev web --dart-define=GHOST_BACKEND_URL=http://localhost:8000`.

One-time setup:

```bash
flutter pub get
flutter emulators --launch apple_ios_simulator   # skip when an iOS simulator is already booted
```

`./dev ios` and `./dev all` need that simulator; `./dev web` needs no setup.
The equivalent raw Flutter commands are:

```bash
flutter run -d chrome --web-port 8080
flutter run -d ios
```

The `-d` flag matters: with more than one device attached, bare `flutter run`
will not pick one for you. `flutter devices` lists exact device ids.

Reference backend — optional, for the decoupled HTTP path:

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn main:app --reload --port 8000            # GET /health -> {"status":"ok"}
```

In a second terminal, from the repo root:

```bash
./dev web --dart-define=GHOST_BACKEND_URL=http://localhost:8000
./dev ios --dart-define=GHOST_BACKEND_URL=http://localhost:8000
```

`localhost` works for Chrome and the iOS simulator. For the Android emulator use
`http://10.0.2.2:8000`; for a physical device use the Mac's LAN IP. With
`GHOST_BACKEND_URL` unset the client uses its own local engine, so the backend
is never required to run the app.

OSM tiles and OSRM/Nominatim need network; offline falls back to fitted geometry
and seeded neighborhoods.

## Verify

```bash
./verify.sh
```

- `dart analyze lib test tool` — zero issues
- `flutter test` — 52 unit tests (pure engine + state machines + parity)
- `cd backend && python3 -m unittest test_engine.py` — 9 engine tests
- `dart run tool/parity.dart` — values must equal `backend/engine.py`

## Specs

- `DESIGN.md` — token and interaction contract
- `DOCS.md` — developer board and task ledger
- `JOURNAL.md` — append-only decision record
- `backend/README.md` — HTTP contract and backend setup
