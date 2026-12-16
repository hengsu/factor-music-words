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
                              "X:1\nM:9/16\nK:C\nc",
                              [{"name": None, "analysis": None,
                                "events": [(0.0, 261.63, 1.0)]}])), \
             mock.patch.object(md, "encode_audio",
                               return_value=(b"MP3fake",
                                             "audio/mpeg")), \
             mock.patch.object(md, "render_staff_png",
                               return_value=b"\x89PNGfake"):
            document, errors = md.convert(SAMPLE)
        self.assertEqual(errors, [])
        self.assertIn("data:image/png;base64,", document)
        self.assertIn("data:audio/mpeg;base64,", document)
        self.assertIn("<audio controls", document)
        self.assertIn("M:9/16", document)          # ABC embedded
        self.assertIn("c5 e", document)            # DSL kept
        self.assertIn("<summary>ABC</summary>", document)
        self.assertIn("<title>題名</title>", document)
        self.assertIn("! not music", document)     # plain code kept

    def test_failed_block_reports_line_and_others_continue(self):
        text = ("前文\n\n```factor-music\nbad\n```\n\n"
                "```factor-music\ngood\n```\n\n後文\n")

        def fake_run(code, options=None):
            if "bad" in code:
                raise md.BlockError("Factor failed:\nno such word")
            return ("\\new Staff { }", "X:1\nK:C\nc",
                    [{"name": None, "analysis": None,
                      "events": [(0.0, 261.63, 1.0)]}])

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
                return_value=("\\new Staff { }", "X:1\nK:C\nc",
                              [{"name": None, "analysis": None,
                                "events": [(0.0, 261.63, 1.0)]}])), \
             mock.patch.object(md, "encode_audio",
                               return_value=(b"MP3fake",
                                             "audio/mpeg")), \
             mock.patch.object(md, "render_staff_png",
                               return_value=b"\x89PNGfake"):
            first, _ = md.convert(SAMPLE)
            second, _ = md.convert(SAMPLE)
        self.assertEqual(first, second)


class OptionsAndAudioTest(unittest.TestCase):
    def test_fence_options(self):
        blocks = list(md.split_blocks(
            "```factor-music tempo=50 audio=off\nx\n```\n\n"
            "```factor-music-analysis tunings=triadic,septimal\n"
            "y\n```"))
        self.assertEqual(blocks[0][0], "music")
        self.assertEqual(blocks[0][3],
                         {"tempo": "50", "audio": "off"})
        self.assertEqual(blocks[1][0], "analysis")
        self.assertEqual(blocks[1][3]["tunings"],
                         "triadic,septimal")

    def test_audio_off_suppresses_player(self):
        with mock.patch.object(
                md, "run_factor_block",
                return_value=("\\new Staff { }", "X:1\nK:C\nc",
                              [{"name": None, "analysis": None,
                                "events": [(0.0, 261.63, 1.0)]}])), \
             mock.patch.object(md, "render_staff_png",
                               return_value=b"\x89PNGfake"):
            document, errors = md.convert(
                "```factor-music audio=off\nx\n```")
        self.assertEqual(errors, [])
        self.assertNotIn("<audio", document)

    def test_synthesize_wav_header_and_length(self):
        wav = md.synthesize_wav([(0.0, 440.0, 1.0)], tempo=60)
        self.assertTrue(wav.startswith(b"RIFF"))
        self.assertIn(b"WAVE", wav[:16])
        # 1 s note + 0.4 s tail at 22050 Hz, 16-bit mono.
        self.assertGreater(len(wav), 22050 * 2)

    def test_analysis_block_table_and_verdict(self):
        rows = [
            {"name": "triadic", "sonorities": 87,
             "triads": "36/57", "sevenths": "1/27",
             "mean": 3.04, "max": 34.98},
            {"name": "septimal", "sonorities": 87,
             "triads": "36/57", "sevenths": "1/27",
             "mean": 2.91, "max": 34.98}]
        with mock.patch.object(md, "run_analysis_block",
                               return_value=rows):
            document, errors = md.convert(
                "```factor-music-analysis\nx\n```")
        self.assertEqual(errors, [])
        self.assertIn("36/57", document)
        self.assertIn("平均偏差が最小なのは septimal", document)


class HoistPaperTest(unittest.TestCase):
    def test_paper_block_moves_out_of_score(self):
        paper, music = md._hoist_paper(
            '\\header { title = "x" }\n'
            "\\paper { indent = 32\\mm }\n"
            "\\new Staff { c'4 }")
        self.assertEqual(paper, "indent = 32\\mm")
        self.assertNotIn("\\paper", music)
        self.assertIn("\\new Staff", music)

    def test_no_paper_block(self):
        paper, music = md._hoist_paper("\\new Staff { c'4 }")
        self.assertEqual(paper, "")
        self.assertEqual(music, "\\new Staff { c'4 }")


class CompareOptionsTest(unittest.TestCase):
    def test_compare_block_labels_players_and_table(self):
        rows = [
            {"name": name, "sonorities": 1, "triads": "0/0",
             "sevenths": "1/1", "mean": mean, "max": 0.0}
            for name, mean in (("triadic", 0.0),
                               ("fifth-chain", 8.13))]
        entries = [{"name": row["name"], "analysis": row,
                    "events": [(0.0, 264.0, 4.0)]}
                   for row in rows]
        with mock.patch.object(
                md, "run_factor_block",
                return_value=("", "", entries)), \
             mock.patch.object(md, "encode_audio",
                               return_value=(b"MP3fake",
                                             "audio/mpeg")):
            document, errors = md.convert(
                "```factor-music staff=off "
                "compare=triadic,fifth-chain\nx\n```")
        self.assertEqual(errors, [])
        self.assertEqual(document.count("<audio controls"), 2)
        self.assertIn("<span>triadic</span>", document)
        self.assertIn("<span>fifth-chain</span>", document)
        self.assertIn("平均偏差が最小なのは triadic", document)
        self.assertNotIn("<img", document)  # staff=off

    def test_invalid_options_are_block_errors(self):
        for options in ({"compare": "triadic,nope"},
                        {"compare": "triadic,triadic"},
                        {"tuning": "nope"},
                        {"tuning": "triadic",
                         "compare": "septimal"},
                        {"anchor": "0:c4"},
                        {"tuning": "septimal", "anchor": "c4"},
                        {"tuning": "septimal",
                         "anchor": "0:xyz9"},
                        {"compare": "triadic",
                         "anchored": "septimal@0:c4"},
                        {"bars": "3-3"}, {"bars": "x-y"}):
            with self.assertRaises(md.BlockError, msg=str(options)):
                md.music_options(options)

    def test_music_options_parses_excerpt_and_anchor(self):
        opts = md.music_options(
            {"bars": "8-17", "compare": "septimal,meantone",
             "anchored": "septimal@2:c4", "tempo": "96"})
        self.assertEqual(opts["bars"], (8, 17))
        self.assertEqual(opts["anchored"], ("septimal", 2, "c4"))
        self.assertEqual(opts["tempo"], 96.0)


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
        lilypond_text, abc_text, entries = \
            md.run_factor_block(code)
        events = entries[0]["events"]
        self.assertTrue(events)
        # First event c5 at exact ratio 2 over C4: A4 anchor
        # 5/3, so 440 * 2 / (5/3) = 528 Hz.
        self.assertAlmostEqual(events[0][1], 528.0, places=6)
        audio, mime = md.encode_audio(events, tempo=60)
        self.assertIn(mime, ("audio/mpeg", "audio/wav"))
        self.assertTrue(audio)
        self.assertIn("\\time 9/16", lilypond_text)
        self.assertIn("\\partial 8.", lilypond_text)
        self.assertIn("M:9/16", abc_text)
        png = md.render_staff_png(lilypond_text)
        self.assertTrue(png.startswith(b"\x89PNG"))

    def test_real_compare_excerpt_and_anchor(self):
        try:
            md.factor_bin()
        except md.BlockError:
            self.skipTest("factor not available")
        # C-E-G-Bb whole-note chord, then a second bar the
        # excerpt must drop.  Under a C tonic the Bb is the
        # harmonic seventh 7/4 in triadic/septimal and 9/5 in
        # fifth-chain, so Bb/C frequency ratios prove the
        # retuned ratios reach the performance events.
        code = ("[ [ c4 , e4 , g4 , bes4 , ] cmn-raw chord w , "
                "barline , d4 w , ] voice 1array treble-staff "
                "1array <score> c4 >>tonic { 4 4 } >>time")
        _ly, _abc, entries = md.run_factor_block(
            code, {"bars": "0-1", "staff": "off",
                   "compare": "triadic,fifth-chain,septimal",
                   "anchored": "septimal@0:c4"})
        self.assertEqual(
            [entry["name"] for entry in entries],
            ["triadic", "fifth-chain", "septimal",
             "septimal（c4 に再錨定）"])
        ratios = []
        for entry in entries:
            freqs = sorted(event[1] for event in entry["events"])
            self.assertEqual(len(freqs), 4)  # second bar dropped
            ratios.append(freqs[-1] / freqs[0])
        self.assertAlmostEqual(ratios[0], 7 / 4, places=9)
        self.assertAlmostEqual(ratios[1], 9 / 5, places=9)
        self.assertAlmostEqual(ratios[2], 7 / 4, places=9)
        self.assertEqual(entries[0]["analysis"]["sevenths"], "1/1")
        self.assertEqual(entries[1]["analysis"]["sevenths"], "0/1")

    def test_real_anchored_dominant_seventh(self):
        try:
            md.factor_bin()
        except md.BlockError:
            self.skipTest("factor not available")
        # The same C7 spelling under an F tonic: home-anchored
        # septimal leaves Bb a septimal comma high (16/9 over
        # C), re-anchoring at c4 closes it as 7/4 (4:5:6:7).
        code = ("[ [ c4 , e4 , g4 , bes4 , ] cmn-raw chord w , ] "
                "voice 1array treble-staff 1array <score> "
                "f4 >>tonic { 4 4 } >>time")
        _ly, _abc, entries = md.run_factor_block(
            code, {"staff": "off", "compare": "septimal",
                   "anchored": "septimal@0:c4"})
        home, anchored = entries
        for entry, expected in ((home, 16 / 9), (anchored, 7 / 4)):
            freqs = sorted(event[1] for event in entry["events"])
            self.assertAlmostEqual(freqs[-1] / freqs[0], expected,
                                   places=9)
        self.assertEqual(home["analysis"]["sevenths"], "0/1")
        self.assertEqual(anchored["analysis"]["sevenths"], "1/1")


class VariantNotebookTest(unittest.TestCase):
    def fake(self, events_by_code):
        def run(code, options=None):
            events = events_by_code[code.strip()]
            return ("\\new Staff { }", "X:1\nK:C\nc",
                    [{"name": None, "analysis": None,
                      "events": events, "bars": 2}])
        return run

    def convert_variants(self):
        text = ("---\ntitle: ノート\ndate: 2026-12-15\n"
                "history:\n- 2026-12-15: 初稿\n---\n"
                "# ノート\n\n"
                "```factor-music variant=motive/original "
                "date=2026-12-15 note=\"最初の案\"\nA\n```\n"
                "```factor-music variant=motive/inversion\n"
                "B\n```\n\n"
                "[[bar:2]]と[[variant:motive/inversion]]を見る。\n")
        events = {"A": [(0.0, 261.63, 1.0), (1.0, 329.63, 1.0)],
                  "B": [(0.0, 261.63, 1.0), (1.0, 392.0, 0.5),
                        (1.5, 440.0, 0.5)]}
        with mock.patch.object(md, "run_factor_block",
                               self.fake(events)), \
             mock.patch.object(md, "encode_audio",
                               return_value=(b"MP3fake",
                                             "audio/mpeg")), \
             mock.patch.object(md, "render_staff_png",
                               return_value=b"\x89PNGfake"):
            return md.convert(text)

    def test_variant_group_switching_and_diff(self):
        document, errors = self.convert_variants()
        self.assertEqual(errors, [])
        self.assertEqual(document.count("<audio controls"), 2)
        self.assertIn('data-target="fm-variant-motive-original-',
                      document)
        self.assertIn(">original</button>", document)
        self.assertIn(">inversion</button>", document)
        self.assertIn("最初の案との差", document)
        self.assertIn("音 2→3件", document)
        self.assertIn("音高の変化1件", document)
        self.assertIn("<script>", document)
        self.assertIn("最初の案", document)  # note metadata

    def test_frontmatter_and_references(self):
        document, errors = self.convert_variants()
        self.assertEqual(errors, [])
        self.assertIn("<title>ノート</title>", document)
        self.assertIn("改訂履歴", document)
        self.assertIn("2026-12-15: 初稿", document)
        self.assertIn('-bar-2">第2小節</a>', document)
        self.assertIn('>inversion案</a>', document)

    def test_variant_diff_counts(self):
        base = [(0.0, 261.63, 1.0), (1.0, 329.63, 1.0)]
        other = [(0.0, 261.63, 0.5), (0.5, 392.0, 0.5)]
        diff = md.variant_diff(base, other)
        self.assertEqual(diff["pitch_changed"], 1)
        self.assertEqual(diff["rhythm_changed"], 2)
        self.assertEqual(diff["events"], 2)

    def test_invalid_variant_is_block_error(self):
        with self.assertRaises(md.BlockError):
            md.music_options({"variant": "noslash"})

    def test_check_block_table_and_verdict(self):
        findings = [{
            "kind": "parallel-fifth", "severity": "error",
            "bar": 1, "beat": 2.0, "voices": "0,3",
            "message": "parallel fifth: G4 C3 -> A4 D3"}]
        rows = [{"name": "triadic", "sonorities": 2,
                 "triads": "1/2", "sevenths": "0/0",
                 "mean": 1.5, "max": 21.51}]
        roman = {"progression": "I | V | I",
                 "cadences": [{"kind": "perfect", "bar": 3,
                               "message": "完全終止：V → I"}]}
        with mock.patch.object(
                md, "run_check_block",
                return_value=(findings, rows, roman)):
            document, errors = md.convert(
                "```factor-music-check\nx\n```")
        self.assertEqual(errors, [])
        self.assertIn("平行五度", document)
        self.assertIn("判定：誤り1件、注意0件、情報0件",
                      document)
        self.assertIn("平均偏差が最小なのは triadic", document)
        self.assertIn("ローマ数字", document)
        self.assertIn("完全終止：V → I", document)

    def test_quoted_note_option(self):
        blocks = list(md.split_blocks(
            '```factor-music variant=g/a note="two words"\nx\n```'))
        self.assertEqual(blocks[0][3]["note"], "two words")


if __name__ == "__main__":
    unittest.main()


class AudioEngineTest(unittest.TestCase):
    EVENTS = [(0.0, 440.0, 1.0, 90, 0),
              (0.0, 440.0 * 81 / 80, 1.0, 90, 0),
              (1.0, 261.63, 1.0, 80, 48)]

    def test_events_to_midi_bend_and_program(self):
        midi = md.events_to_midi(self.EVENTS, tempo=60)
        self.assertTrue(midi.startswith(b"MThd"))
        # A4 bend center, comma-sharp A bend above center, and a
        # program change to 48 are all present.
        self.assertIn(bytes([0xE0, 0x00, 0x40]), midi)
        self.assertTrue(any(
            midi[i] & 0xF0 == 0xE0 and midi[i + 2] > 0x40
            for i in range(len(midi) - 2)))
        self.assertIn(bytes([0xC0, 48]), midi)

    def test_auto_falls_back_without_fluidsynth(self):
        with mock.patch.object(md, "fluidsynth_bin",
                               return_value=None), \
             mock.patch.object(md, "soundfont_path",
                               return_value=None):
            audio, mime = md.encode_audio(self.EVENTS, 60, "auto")
        self.assertIn(mime, ("audio/mpeg", "audio/wav"))
        self.assertTrue(audio)

    def test_explicit_fluidsynth_missing_is_error(self):
        with mock.patch.object(md, "fluidsynth_bin",
                               return_value=None), \
             mock.patch.object(md, "soundfont_path",
                               return_value=None):
            with self.assertRaises(md.BlockError):
                md.encode_audio(self.EVENTS, 60, "fluidsynth")

    def test_auto_uses_fluidsynth_when_available(self):
        # Hermetic: auto also requires ffmpeg, which CI lacks, so
        # mock its detection and the MP3 encode itself rather than
        # depending on tools installed on the test machine.
        wav = md.synthesize_wav(self.EVENTS, 60)
        with mock.patch.object(md, "fluidsynth_bin",
                               return_value="/bin/fluidsynth"), \
             mock.patch.object(md, "soundfont_path",
                               return_value="/sf/MS-Basic.sf3"), \
             mock.patch.object(md.shutil, "which",
                               return_value="/bin/ffmpeg"), \
             mock.patch.object(md, "_encode_mp3",
                               return_value=b"MP3fake"), \
             mock.patch.object(md, "render_fluidsynth_wav",
                               return_value=wav) as render:
            audio, mime = md.encode_audio(self.EVENTS, 60, "auto")
        render.assert_called_once()
        self.assertEqual(mime, "audio/mpeg")
        self.assertEqual(audio, b"MP3fake")

    def test_fence_audio_engine_option(self):
        opts = md.music_options({"audio-engine": "synth"})
        self.assertEqual(opts["audio_engine"], "synth")
        with self.assertRaises(md.BlockError):
            md.music_options({"audio-engine": "bogus"})

    def test_attribution_footer_when_fluidsynth_used(self):
        entry = {"name": None, "analysis": None,
                 "events": [(0.0, 440.0, 1.0)], "bars": 1}
        def fake_encode(events, tempo, engine=None):
            md._fluidsynth_used.append("MuseScore_General.sf3")
            return b"MP3fake", "audio/mpeg"
        with mock.patch.object(
                md, "run_factor_block",
                return_value=("\\new Staff { c''8 }", "X:1",
                              [entry])), \
             mock.patch.object(md, "encode_audio",
                               side_effect=fake_encode), \
             mock.patch.object(md, "render_staff_png",
                               return_value=b"\x89PNGfake"):
            document, errors = md.convert(SAMPLE)
        self.assertEqual(errors, [])
        self.assertIn("FluidSynth", document)
        self.assertIn("MIT", document)
