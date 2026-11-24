# DESIGN.md — Interface & Token Contract

The falsifiable claim: **every pixel the surface paints resolves from a named
token in `lib/theme/tokens.dart`** — never a literal invented at render time.
Apple HIG is the interaction law; the token map is the visual seam.

## Token seam

| token | dark | light | role |
| --- | --- | --- | --- |
| `ink` | `#0B0B0F` | `#F4F4F6` | map canvas background |
| `surface` | `#15151C` | `#FFFFFF` | panels, docks, sheets |
| `surfaceAlt` | `#23232C` | `#EDEDF2` | inactive chips, inputs, badges |
| `line` | `#E8FF59` | `#E8FF59` | the ghost line — neon accent, unchanged |
| `muted` | `#6B6B78` | `#6B6B78` | secondary text |
| `text` | `#F4F4F6` | `#0B0B0F` | primary text |
| `danger` | `#FF6B6B` | `#D12B3A` | errors |
| `warn` | `#FFB020` | `#B26A00` | best-effort / threshold states |

Spacing comes from `GhostSpace` (4/8/12/16/24), radii from `GhostRadius`
(4/8/12/24), type from `GhostFont` (11/12/14/20/28). A new token is a decision,
not a convenience.

## Three laws

1. **Token-only surfaces.** No raw color, padding, or radius in `lib/ui`.
   Components consume `ghostPalette(context)` and `GhostSpace`/`GhostRadius`.
2. **No metrics in the generator.** Distance, duration, and pace never appear
   in Discover or Library. They surface only during an active run on the Run
   screen, computed by `logic/run_stats.dart`. Grading badges are the one
   honest exception — they render measured truth.
3. **User control.** Every data-affecting action (save, export, start run) is
   explicit and opt-in. Run tracking starts only after a deliberate gesture.

## Surface map

- **Discover** — full-bleed OSM map. Bottom dock (`surface`, top radius 24):
  - `ModeSwitcher` — Generate / Describe / Draw; active pill is neon `line`.
  - Generate: `SportPicker` → keyless `PlaceSearch` → `NeighborhoodPicker` →
    neon **Summon a ghost route**. Generation is sport-aware and snaps to streets.
  - Describe: prompt field → submit. Draw: map stroke with live S/A/B/C badge;
    Undo / Clear / Commit; commit fits the stroke into the map bbox.
  - Busy: neon spinner + "Tracing streets…".
  - Result: `Grades` (loop / distance / repeat) and `RouteActionBar`
    (regenerate / save / export / re-fit) with a discrete `CreditIndicator`.
    Zero balance slides in `BuyCreditsPrompt`; one export costs one credit.
- **Library** — saved routes newest-first, name + emoji; export and delete.
- **Run** — live breadcrumb over the map with distance, elapsed, current and
  average pace; Start / Pause / Resume / Stop / Done drive `runReducer`.

Neutral voice: chrome strings are nouns, values, or ≤2-word commands. The
ghost line is the hero; nothing competes with it.

## Honest grading

`logic/grading.dart` is the single source of truth. The reference backend
mirrors it in `backend/engine.py`. `dart run tool/parity.dart` pins the shared
RNG and scoring values so a client badge can never contradict the scoreboard.
