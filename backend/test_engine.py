"""Stdlib unit tests for the pure engine. Run: cd backend && python3 -m unittest test_engine.py"""

import unittest

import engine as e


class GeoTests(unittest.TestCase):
    def test_haversine_one_degree_latitude(self):
        d = e.haversine_meters((0, 0), (0, 1))
        self.assertGreater(d, 110000)
        self.assertLess(d, 112000)

    def test_normalized_to_lnglat_flips_y(self):
        box = (10, 50, 20, 60)
        self.assertEqual(e.normalized_to_lnglat((0, 0), box), (10, 60))
        self.assertEqual(e.normalized_to_lnglat((1, 1), box), (20, 50))

    def test_clamp_bbox_span(self):
        result = e.clamp_bbox_span_km((13, 52, 14, 53), 5)
        self.assertLess(result[3] - result[1], 0.05)
        self.assertEqual(e.bbox_center(result), (13.5, 52.5))

    def test_bbox_of(self):
        self.assertEqual(e.bbox_of([(1, 2), (3, 4), (-1, 0)]), (-1, 0, 3, 4))


class ShapeTests(unittest.TestCase):
    def test_compile_deterministic(self):
        expr = {"kind": "loop", "radius": 0.4, "eccentricity": 0, "points": 16}
        self.assertEqual(e.compile_expr(expr), e.compile_expr(expr))
        self.assertEqual(len(e.compile_expr(expr)), 16)
        self.assertTrue(e.is_closed(e.compile_closed(expr)))

    def test_score_shape_clean_loop(self):
        expr = {"kind": "loop", "radius": 0.45, "eccentricity": 0, "points": 24}
        score = e.score_shape(e.compile_closed(expr))
        self.assertTrue(score["closed"])
        self.assertEqual(score["selfIntersections"], 0)
        self.assertGreater(score["quality"], 0.6)

    def test_mulberry32_deterministic_and_in_range(self):
        a, b = e.make_rng(42), e.make_rng(42)
        self.assertEqual([a() for _ in range(3)], [b() for _ in range(3)])
        r = e.make_rng(7)
        for _ in range(100):
            self.assertGreaterEqual(r(), 0)
            self.assertLess(r(), 1)

    def test_generate_for_sport_ranks_descending(self):
        out = e.generate_for_sport("running", count=3, seed=5)
        self.assertEqual(len(out), 3)
        self.assertGreaterEqual(out[0]["score"], out[1]["score"])
        self.assertGreaterEqual(out[1]["score"], out[2]["score"])


class GradeTests(unittest.TestCase):
    def test_thresholds(self):
        self.assertEqual(e.grade_route(
            is_loop=True, shape_is_closed=True, distance_km=5, target_km=5,
            best_effort=False, repeat_ratio=0.2)["repeat"]["tone"], "good")
        self.assertEqual(e.grade_route(
            is_loop=False, shape_is_closed=False, distance_km=3, target_km=None,
            best_effort=False, repeat_ratio=0.6)["loop"]["tone"], "neutral")
        best_effort = e.grade_route(
            is_loop=True, shape_is_closed=True, distance_km=4.2, target_km=5,
            best_effort=True, repeat_ratio=0.1)["distance"]
        self.assertEqual(best_effort["tone"], "warn")
        self.assertIn("off target", best_effort["label"])


if __name__ == "__main__":
    unittest.main()
