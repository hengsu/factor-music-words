#!/usr/bin/env python3
"""Tests for tools/correspondence.py, the correspondence-table data.

Run by ./run-tests.sh (unittest discovery over tools/) and directly:
    python3 -m unittest discover -s tools -p 'test_correspondence.py'
"""

import importlib.util
import os
import re
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def load_module():
    path = os.path.join(ROOT, "tools", "correspondence.py")
    spec = importlib.util.spec_from_file_location("correspondence", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


corr = load_module()


class CorrespondenceDataTest(unittest.TestCase):
    def test_every_row_expands_to_all_columns(self):
        for row in corr.ROWS:
            cells = corr.expand(row)
            self.assertEqual(set(cells), {key for key, _ in corr.COLUMNS})

    def test_statuses_valid_and_notes_present_where_needed(self):
        for row in corr.ROWS:
            for key, (status, note) in corr.expand(row).items():
                self.assertIn(status, corr.STATUSES)
                # A bare status is fine for exact/dropped; anything
                # partial must say what happens.
                if status in ("transformed", "lossy", "throws"):
                    self.assertTrue(
                        note, f"{row[1]} / {key}: {status} without a note")

    def test_no_duplicate_features(self):
        features = [row[1] for row in corr.ROWS]
        self.assertEqual(len(features), len(set(features)))

    def test_no_unknown_columns_in_data(self):
        known = {key for key, _ in corr.COLUMNS}
        for _section, feature, cells in corr.ROWS:
            self.assertLessEqual(set(cells), known, feature)

    def test_every_known_mark_kind_is_covered(self):
        model = open(os.path.join(
            ROOT, "music/notation/model/model.factor")).read()
        match = re.search(r"CONSTANT: known-mark-kinds\s+\{(.*?)\}",
                          model, re.S)
        self.assertIsNotNone(match)
        kinds = re.findall(r'"([^"]+)"', match.group(1))
        self.assertGreater(len(kinds), 40)
        haystack = corr.render() + repr(corr.ROWS)
        for kind in kinds:
            # Span kinds are covered by their base name (slur-*).
            base = re.sub(r"-(start|end)$", "", kind)
            self.assertIn(base, haystack, f"mark kind {kind} not in table")

    def test_required_features_present(self):
        text = " ".join(row[1] for row in corr.ROWS).lower()
        for needle in ("ratio", "spelling", "duration", "tuplet",
                       "grace", "tie", "slur", "dynamics", "hairpin",
                       "tempo", "ritardando", "ornament", "lyric",
                       "transpos", "grouping", "cue", "rehearsal",
                       "notehead", "accidental", "breath", "string",
                       "swing", "humanize", "repeat", "jump", "key",
                       "meter", "clef", "quarter-tone", "tuning"):
            self.assertIn(needle, text)

    def test_render_is_deterministic(self):
        self.assertEqual(corr.render(), corr.render())

    def test_checked_in_table_matches_generator(self):
        path = os.path.join(ROOT, "CORRESPONDENCE.md")
        with open(path) as f:
            self.assertEqual(f.read(), corr.render(),
                             "regenerate: python3 tools/correspondence.py"
                             " > CORRESPONDENCE.md")


if __name__ == "__main__":
    unittest.main()
