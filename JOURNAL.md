# Journal — append-only

## 2026-11-24 — ghost-tracks-flutter

- Recreated the full Ghost Tracks product in Flutter from the source repo `stussysenik/ghost-tracks-expo-js` (Expo/React Native 1.0.0).
- Frontend is decoupled from backend: `services/contracts.dart` defines the seam; `RemoteBackend` speaks the HTTP contract, `LocalDemoBackend` runs the same pure engine client-side when `GHOST_BACKEND_URL` is unset.
- Ported the pure engine verbatim (shape DSL compiler, eval scoring, sport-aware seeded generation, bbox fitting, freehand draw seam, grading contract, run stats) so client badges and backend scoreboard agree.
- Added a reference FastAPI backend under `backend/` implementing the same endpoints and grading math.
- Kept the design contract: token-only surfaces, neon `$ghostLine`, metrics hidden in the generator, honest badges, local-first library, server-decided credits.
- Ledger lives in `DOCS.md`; decisions recorded there and in `DESIGN.md`.

## 2026-11-24 — parity and toolchain corrections

- Dart `>>>` is a 64-bit unsigned shift, not JavaScript's 32-bit `>>>`. The mulberry32 port diverged on 2 of 3 draws until every shift was written as `(x & 0xffffffff) >> n`. `tool/parity.dart` now pins the exact sequence shared with `backend/engine.py`.
- Machine `fastapi 0.128` is installed with incompatible `starlette 1.6` (`Router.__init__ unexpected on_startup`). Pinned `starlette<1` in `backend/requirements.txt`; verified endpoints in a clean venv with fastapi 0.129.2 / starlette 0.52.1.
- `flutter create . --platforms=ios,android --project-name ghost_tracks --org com.stussysenik` was required before `flutter run` could target the simulator; the generated `test/widget_test.dart` was removed because it tests the default counter app.
- Verification: 52 Flutter unit tests, 9 backend engine tests, `dart analyze` clean, live backend endpoint probes, and Dart/Python value parity all green via `./verify.sh`.
- Visual verification on iPhone 16 / iOS 18.6 simulator: Discover, summoned ghost line + honest badges, Library after Save, and Run readback all captured from the real surface into `docs/mocks/2026-11-24-ghost-tracks-flutter/`. Summon → Save → Library and tab navigation were driven with FlowDeck.

## 2026-11-25 — run commands and first commit

- README run section corrected to commands that work on this machine: `flutter pub get`, `flutter emulators --launch apple_ios_simulator`, `flutter run -d ios`; bare `flutter run` cannot select a device when several are attached.
- Backend run path pinned to a local venv (`python3 -m venv .venv`, `pip install -r requirements.txt`, `uvicorn main:app --reload --port 8000`) because the machine's global starlette 1.6 breaks fastapi 0.128; verified with a fresh `backend/.venv` and a live `/health` probe.
- `.gitignore` now excludes `.venv/` and `__pycache__/`; README notes `10.0.2.2` for Android emulator and the LAN IP for a physical device.
- First commit of the fresh repository, after `./verify.sh` exit 0.

## 2026-11-25 — surface commands

- Added root `./dev` with three surfaces: `./dev web` (Chrome, port 8080), `./dev ios` (iOS simulator), `./dev all` (both, one Ctrl+C tears down both children). Extra args pass through to `flutter run`, so `--dart-define=GHOST_BACKEND_URL=...` works on any surface.
- A root `Makefile` cannot own colon-named targets (`dev:web` → `*** multiple target patterns`), so the root manifest is an executable script with subcommands; README's run table lists all three plus `./verify.sh`.
- `bash -n dev` clean and `./dev bogus` exits 2 with usage; no app was launched in this change.
2026-11-27 — desktop sync: local work pushed to remote; tip verified against remote ref
