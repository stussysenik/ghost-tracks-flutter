# Ghost Tracks — reference backend

Decoupled backend half of the Flutter client. Implements the same HTTP contract
and the same pure grading/eval math, so client badges and the backend scoreboard
agree from identical inputs.

## Run

```bash
cd backend
pip install -r requirements.txt
uvicorn main:app --reload --port 8000 --host 0.0.0.0
```

Then point the Flutter client at it:

```bash
flutter run --dart-define=GHOST_BACKEND_URL=http://localhost:8000
```

Without `GHOST_BACKEND_URL`, the client uses its own local demo engine — zero
secrets, zero backend, full generate → draw → export loop.

## Endpoints

| Method | Path | Body / query | Result |
| --- | --- | --- | --- |
| GET | `/health` | — | `{status, version}` |
| POST | `/generate` | `{center?, target_distance_km, neighborhood?, count}` | `{ideas[], neighborhood, bbox}` |
| POST | `/describe` | `{description, center?, target_distance_km?, neighborhood?}` | `DescribeResponse` |
| POST | `/area/check` | `{center, target_distance_km?}` | `{ok, bbox, way_count, message}` |
| POST | `/billing/claim` | `{license_key}` | `{licensed, remaining}` |
| GET | `/billing/status` | `?license_key=` | `{licensed, remaining}` |
| POST | `/billing/consume` | `{license_key}` | `{ok, remaining}` |
| POST | `/billing/checkout` | `{license_key, credits}` | `{session_url, session_id}` |

`engine.py` is dependency-free (stdlib only) and unit-testable:

```bash
cd backend && python3 -m unittest test_engine.py
```

Credits are in-memory and seeded at 3 per license key. Checkout is a clearly
marked demo stub — no Stripe secret is held by the app or this service.
