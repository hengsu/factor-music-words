#!/usr/bin/env python3
"""Tests for factor-music-md.py (stdlib unittest).

Factor/LilyPond are stubbed for the conversion tests so the suite
is fast and hermetic; one integration test runs a real block when
both executables are available.
"""

import importlib.util
import unittest
from pathlib import Path
from unittest import mock

SPEC = importlib.util.spec_from_file_location(
    "factor_music_md", Path(__file__).with_name("factor-music-md.py"))
md = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(md)

SAMPLE = """\
# 題名

本文です。**強調**と `code`。

```factor-music
[ c5 e , ] voice 1array treble-staff 1array <score>
```

あとの文。

```factor
! not music
```
"""


class SplitBlocksTest(unittest.TestCase):
    def test_kinds_and_line_numbers(self):
        blocks = list(md.split_blocks(SAMPLE))
        self.assertEqual([b[0] for b in blocks],
                         ["prose", "music", "prose", "code"])
        music = blocks[1]
        self.assertEqual(music[1], 5)  # opening fence line
        self.assertIn("c5 e", music[2])

    def test_unterminated_fence_still_yields_block(self):
        blocks = list(md.split_blocks("```factor-music\n[ c4 , ]"))
        self.assertEqual(blocks[0][0], "music")
        self.assertEqual(blocks[0][1], 1)


class ProseTest(unittest.TestCase):
    def test_heading_paragraph_inline(self):
        out = md.prose_html("# 見出し\n\n**太字**と`x<y`。")
        self.assertIn("<h1>見出し</h1>", out)
        self.assertIn("<strong>太字</strong>", out)
        self.assertIn("<code>x&lt;y</code>", out)

    def test_list_and_blockquote(self):
        out = md.prose_html("- 一\n- 二\n\n> 引用")
        self.assertIn("<ul><li>一</li><li>二</li></ul>", out)
        self.assertIn("<blockquote><p>引用</p></blockquote>", out)


class ConvertTest(unittest.TestCase):
    def test_music_block_embeds_image_abc_and_dsl(self):
        with mock.patch.object(
                md, "run_factor_block",
                return_value=("\\new Staff { c''8 }",
                              "X:1\nM:9/16\nK:C\nc")), \
             mock.patch.object(md, "render_staff_png",
                               return_value=b"\x89PNGfake"):
            document, errors = md.convert(SAMPLE)
        self.assertEqual(errors, [])
        self.assertIn("data:image/png;base64,", document)
        self.assertIn("M:9/16", document)          # ABC embedded
        self.assertIn("c5 e", document)            # DSL kept
        self.assertIn("<summary>ABC</summary>", document)
        self.assertIn("<title>題名</title>", document)
        self.assertIn("! not music", document)     # plain code kept

    def test_failed_block_reports_line_and_others_continue(self):
        text = ("前文\n\n```factor-music\nbad\n```\n\n"
                "```factor-music\ngood\n```\n\n後文\n")

        def fake_run(code):
            if "bad" in code:
                raise md.BlockError("Factor failed:\nno such word")
            return ("\\new Staff { }", "X:1\nK:C\nc")

        with mock.patch.object(md, "run_factor_block", fake_run), \
             mock.patch.object(md, "render_staff_png",
                               return_value=b"\x89PNGfake"):
            document, errors = md.convert(text)
        self.assertEqual(len(errors), 1)
        self.assertEqual(errors[0][0], 3)  # fence line of bad block
        self.assertIn("3行目", document)
        self.assertIn("data:image/png;base64,", document)
        self.assertIn("後文", document)

    def test_deterministic(self):
        with mock.patch.object(
                md, "run_factor_block",
                return_value=("\\new Staff { }", "X:1\nK:C\nc")), \
             mock.patch.object(md, "render_staff_png",
                               return_value=b"\x89PNGfake"):
            first, _ = md.convert(SAMPLE)
            second, _ = md.convert(SAMPLE)
        self.assertEqual(first, second)


class IntegrationTest(unittest.TestCase):
    def test_real_block_9_16(self):
        try:
            md.factor_bin()
            md.lilypond_bin()
        except md.BlockError:
            self.skipTest("factor/lilypond not available")
        code = ("[ c5 e , g4 s , barline , g4 q. , d5 e , g4 s , ] "
                "voice 1array treble-staff 1array <score> "
                "{ 9 16 } >>time 3/16 pickup")
        lilypond_text, abc_text = md.run_factor_block(code)
        self.assertIn("\\time 9/16", lilypond_text)
        self.assertIn("\\partial 8.", lilypond_text)
        self.assertIn("M:9/16", abc_text)
        png = md.render_staff_png(lilypond_text)
        self.assertTrue(png.startswith(b"\x89PNG"))


if __name__ == "__main__":
    unittest.main()
