#!/usr/bin/env python3
"""Embed Factor notation DSL blocks in Markdown as engraved music.

Method C of the Markdown-music design: the source block is Factor
notation DSL (the canonical model), and generation embeds a
LilyPond-rendered staff image, a playable audio rendering, and the
ABC text projection, with the original DSL kept in a collapsible
<details> element.  A second fence, ``factor-music-analysis``,
embeds tuning-analysis numbers and a verdict sentence computed
from the score the block leaves, so prose can quote figures that
are regenerated with the document instead of copied by hand.

Audio format: MP3 in an <audio controls> element.  iPad Safari
plays MP3 (and AAC) natively in <audio>, but it does not play
MIDI files at all, and uncompressed WAV would make the
self-contained HTML tens of megabytes for a short excerpt; MP3
at 64 kbit/s mono keeps a one-minute excerpt under half a
megabyte after base64.  The synthesis itself is exact-ratio and performed:
events come from the MIDI performance layer
(score>performance-events), so dynamics, ornaments,
fermata/breath timing, swing and string technique
(pizzicato/arco/con sordino timbre and velocity) are
audible; each frequency is reference * ratio / ratio(A4)
under the score's tonic and tuning table (the same anchor the
MIDI projection uses).  Two renderers: when FluidSynth and a
soundfont (MS Basic by default) are available, the events are
written as MIDI -- nearest note plus pitch bend, so the exact
ratios survive -- rendered to WAV by FluidSynth and encoded to
MP3 with ffmpeg, with an attribution line in the document;
otherwise (or with --audio-engine synth) a decaying harmonic
tone is synthesized in WAV by the standard library and encoded
to MP3 with ffmpeg when available; without ffmpeg the WAV is
embedded as-is (still playable in Safari, just larger).
FLUIDSYNTH_BIN / FACTOR_MUSIC_SOUNDFONT override the binary and
soundfont paths, FACTOR_MUSIC_AUDIO_ENGINE or --audio-engine
selects auto (default) / fluidsynth / synth, and a fence may
override per block with ``audio-engine=synth``.  Fence options:
``factor-music tempo=60`` sets quarter-note beats per minute
(default 72), ``audio=off`` suppresses the player and
``staff=off`` suppresses the staff image and ABC (audio only).
``bars=FROM-TO`` excerpts bar containers FROM..TO-1 (0-based,
TO exclusive; the pickup bar is 0) from every voice, carrying
the key/time/clef state in force at FROM into the first excerpt
bar; standing dynamics and technique marks before FROM are not
carried.  ``tuning=septimal`` re-resolves every ratio under
that table (score-retune) and labels the player, with its
analysis row; ``anchor=BAR:PITCH`` (with ``tuning=``) instead
re-anchors the table at PITCH (a pitch word such as ``c4``)
from excerpt bar BAR (score-retune/anchored).
``compare=triadic,fifth-chain,septimal,meantone`` renders the
staff once and embeds one labelled player plus one analysis
row per table, all from a single Factor run, so the same
excerpt can be heard under each table; ``anchored=septimal@2:c4``
adds one more player/row for that table re-anchored at the
pitch from excerpt bar 2.  For composition revision, consecutive
blocks with ``variant=GROUP/LABEL`` (optionally ``date=YYYY-MM-DD``
and ``note="..."``) render as one comparison: labelled takes with
one-click switching in the browser, all takes shown when printed,
and an event-level diff summary against the first take.  Prose may
reference the nearest preceding score with ``[[bar:N]]`` (1-based
bar-container number) or a take with ``[[variant:GROUP/LABEL]]``;
these link to the figure/take anchor -- the staff is one PNG, so
no highlight inside the image is possible.  Optional frontmatter
(``title``/``date``/``revised``/``note`` and ``history:`` list
items) is shown as a revision-history header.
``factor-music-analysis
tunings=triadic,septimal`` restricts the tables compared
(default all four) and also accepts ``bars=``.  A third
fence, ``factor-music-check``, runs the harmony /
just-intonation check (music.notation.harmony) on the
score its block leaves and embeds the findings table,
the per-table tuning summary, the Roman-numeral
progression and cadences (music.notation.roman) and a
verdict sentence.

Usage:
    python3 tools/factor-music-md.py INPUT.md [-o OUTPUT.html]
                                     [--title TITLE] [--keep-going]

A fenced block whose info string is ``factor-music`` contains Factor
code that must leave exactly one score (music.notation.model score)
on the stack.  Output printed while the block runs (for
example an example file's verification verdicts when it is
loaded with run-file) is discarded; only the projections after
the block are read.  The code runs with these
vocabularies already imported:

    arrays io kernel make music.notation music.notation.abc
    music.notation.lilypond music.notation.model
    music.notation.pitches sequences

so a block is typically just voice/staff/score construction, e.g.

    [ c5 e , g4 s , barline , g4 q. , ] voice 1array treble-staff
    1array <score> { 9 16 } >>time 3/16 pickup

Other Markdown is rendered by a small stdlib subset renderer
(headings, paragraphs, lists, blockquotes, rules, other fenced code,
inline code/bold/italic/links).  The output is one self-contained
HTML file: staff images are base64 PNGs (LilyPond -dcrop at
250 dpi), no external assets, readable on iPad Safari.

Errors: a failing block does not stop the document.  Its place in
the HTML shows the error with the block's line number in the source
Markdown, the remaining blocks still render, a summary goes to
stderr, and the exit status is 1 if any block failed (0 otherwise).
--keep-going is accepted for symmetry and is the only behaviour.

Determinism: no timestamps or random names are embedded; the same
input and tool versions produce the same HTML bytes.

Environment: FACTOR_BIN / LILYPOND_BIN override the executables.
Defaults prefer ~/workspace/tools/factor/factor and
~/workspace/tools/lilypond/lilypond-2.24.4/bin/lilypond when present
(a bare `factor` on PATH is usually GNU coreutils), else PATH.
Only the Python standard library is used.
"""

import argparse
import base64
import io
import html
import math
import os
import re
import shlex
import shutil
import subprocess
import struct
import sys
import tempfile
import wave
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

FACTOR_PRELUDE = """\
USING: accessors arrays assocs hashtables io kernel make
       math math.parser
       music.notation music.notation.abc
       music.notation.analysis music.notation.lilypond
       music.notation.accompaniment music.notation.develop
       music.notation.form-plan music.notation.forms
       music.notation.harmony
       music.notation.midi music.notation.modulation
       music.notation.orchestrate
       music.notation.ratio-distribution
       music.notation.reharmonize music.notation.roman
       music.notation.similarity
       music.notation.model
       music.notation.pitches music.notation.tuning parser
       sequences vocabs words ;
IN: markdown-music-block

:: md-events. ( score -- )
    score score>performance-events [
        dup 4 swap nth :> program
        first4 :> velocity :> freq :> beats :> onset
        onset >float number>string " " append
        freq >float number>string append " " append
        beats >float number>string append " " append
        velocity number>string append " " append
        program number>string append print ] each ;

:: (md-analysis-row.) ( label analysis -- )
    label write "\t" write
    analysis sonorities>> length number>string write "\t" write
    analysis exact-triads>> number>string write "/" write
    analysis triads>> number>string write "\t" write
    analysis exact-sevenths>> number>string write "/" write
    analysis sevenths>> number>string write "\t" write
    analysis mean-deviation>> >float number>string write "\t" write
    analysis max-deviation>> >float number>string print ;

:: md-analysis. ( score names -- )
    names [| name |
        name score name analyze-tuning (md-analysis-row.)
    ] each ;

! Harmony check output: one TSV line per finding
! (kind, severity, bar, beat, voices, message), then the
! tuning marker and one analysis row per table, then
! the roman marker, the bar-level progression line and
! one TSV line per cadence (kind, bar, message). A score
! without a tonic gets an empty progression line.
:: md-check. ( score -- )
    score harmony-check [| finding |
        finding kind>> write "\t" write
        finding severity>> write "\t" write
        finding bar>> number>string write "\t" write
        finding beat>> >float number>string write "\t" write
        finding voices>> [ number>string ] map "," join
        write "\t" write
        finding message>> print
    ] each
    "<<<factor-music-tuning>>>" print
    score harmony-tuning-summary [| analysis |
        analysis name>> analysis (md-analysis-row.)
    ] each
    "<<<factor-music-roman>>>" print
    score tonic>> pitch? [
        score roman-analysis :> chords
        chords roman>progression print
        chords roman-cadences [| cadence |
            cadence kind>> write "\t" write
            cadence bar>> number>string write "\t" write
            cadence message>> print
        ] each
    ] [ "" print ] if ;

! One compared table: its analysis row, the events marker,
! then the performance events of the score retuned to it, so
! the player and the numbers describe the same ratios.
:: md-tuning. ( score name -- )
    name score name analyze-tuning (md-analysis-row.)
    "<<<factor-music-events>>>" print
    score name score-retune md-events. ;

:: md-tuning-anchored. ( score name label bar anchor -- )
    bar anchor 2array 1array >hashtable :> anchors
    label score name anchors analyze-tuning/anchored
    (md-analysis-row.)
    "<<<factor-music-events>>>" print
    score name anchors score-retune/anchored md-events. ;

! Excerpt support for bars=FROM-TO: slice every voice's bar
! containers, carrying the key/time/clef state in force at
! FROM into the first excerpt bar (a bar attribute the excerpt
! bar already carries wins).  Jump markers are not carried:
! they would restart a repeat plan inside the excerpt.
:: (md-attribute-state) ( bars from -- assoc )
    H{ } clone :> state
    0 from bars subseq [ attributes>> dup [
        [| key value |
            { "key" "time" "clef" } key member? [
                value key state set-at
            ] when
        ] assoc-each
    ] [ drop ] if ] each state ;

:: (md-slice-voice) ( voice from to -- voice' )
    from to voice bars>> subseq [ clone ] map >array :> bars
    from 0 > bars empty? not and [
        voice bars>> from (md-attribute-state) :> state
        state assoc-empty? not [
            bars first :> first-bar
            first-bar attributes>> [ clone ]
            [ H{ } clone ] if* :> attrs
            state [| key value |
                key attrs at [ value key attrs set-at ] unless
            ] assoc-each
            attrs first-bar attributes<<
        ] when
    ] when
    voice clone bars >>bars ;

DEFER: (md-slice-item)

:: (md-slice-item) ( item from to -- item' )
    item staff-group? [
        item clone
        item staves>> [ from to (md-slice-item) ] map >array
        >>staves
    ] [
        item clone
        item voices>> [ from to (md-slice-voice) ] map >array
        >>voices
    ] if ;

:: md-bar-count. ( score -- )
    score score-voices [ bars>> length ] map
    0 [ max ] reduce number>string print ;

:: md-excerpt ( score from to -- score' )
    score score-voices first bars>> length :> count
    from 0 >= to from > and to count <= and
    [ "bars= range out of bounds" throw ] unless
    score clone :> result
    from 0 > [ f result partial<< ] when
    score staves>> [ from to (md-slice-item) ] map >array
    result staves<< result ;
"""

START_MARKER = "<<<factor-music-start>>>"
ABC_MARKER = "<<<factor-music-abc>>>"
EVENTS_MARKER = "<<<factor-music-events>>>"
TUNING_MARKER = "<<<factor-music-tuning>>>"
ROMAN_MARKER = "<<<factor-music-roman>>>"
BARS_MARKER = "<<<factor-music-bars>>>"
DEFAULT_TEMPO = 72.0
DEFAULT_TUNINGS = ("triadic", "fifth-chain", "septimal", "meantone")

LILYPOND_TEMPLATE = """\
\\version "2.24.4"
\\paper { indent = 0\\mm line-width = 170\\mm %s }
\\score {
%s
\\layout { }
}
"""

SCRIPT = """\
<script>
document.querySelectorAll(".factor-music-variants").forEach(
  function (group) {
    var buttons = group.querySelectorAll("button[data-target]");
    buttons.forEach(function (button) {
      button.addEventListener("click", function () {
        buttons.forEach(function (b) {
          b.setAttribute("aria-selected",
            b === button ? "true" : "false");
        });
        group.querySelectorAll(".factor-music-variant-panel")
          .forEach(function (panel) {
            panel.classList.toggle("active",
              panel.id === button.dataset.target);
            panel.querySelectorAll("audio").forEach(
              function (audio) {
                if (!panel.classList.contains("active")) {
                  audio.pause();
                }
              });
          });
      });
    });
  });
</script>
"""

CSS = """\
body { font-family: -apple-system, "Hiragino Mincho ProN", serif;
       line-height: 1.8; max-width: 44em; margin: 2em auto;
       padding: 0 1em; color: #1a1a1a; }
h1, h2, h3 { font-family: -apple-system, "Hiragino Sans", sans-serif;
             line-height: 1.4; }
figure.factor-music { margin: 1.2em 0; text-align: center; }
figure.factor-music img { max-width: 100%; height: auto; }
figure.factor-music details { text-align: left; margin-top: 0.4em;
  font-size: 0.82em; }
figure.factor-music summary { cursor: pointer; color: #555;
  font-family: -apple-system, "Hiragino Sans", sans-serif; }
pre { background: #f6f6f4; padding: 0.8em 1em; overflow-x: auto;
      line-height: 1.5; font-size: 0.85em; }
code { font-family: ui-monospace, Menlo, monospace; }
.factor-music-error { border: 1px solid #c0392b; color: #c0392b;
  padding: 0.8em 1em; margin: 1.2em 0; white-space: pre-wrap;
  font-size: 0.85em; }
figure.factor-music audio { display: block; margin: 0.6em auto 0;
  max-width: 100%; }
.factor-music-players p { margin: 0.5em 0; }
.factor-music-players span { font-family: -apple-system,
  "Hiragino Sans", sans-serif; font-size: 0.9em; color: #444; }
.factor-music-players audio { margin-top: 0.2em; }
table.factor-music-analysis { border-collapse: collapse;
  margin: 1em auto; font-size: 0.9em; }
table.factor-music-analysis th, table.factor-music-analysis td {
  border: 1px solid #ccc; padding: 0.25em 0.7em; text-align: right; }
table.factor-music-analysis th:first-child,
table.factor-music-analysis td:first-child { text-align: left; }
table.factor-music-check td { text-align: left; }
blockquote { border-left: 3px solid #ccc; margin-left: 0;
             padding-left: 1em; color: #444; }
figure.factor-music .factor-music-meta { font-size: 0.85em;
  color: #555; font-family: -apple-system, "Hiragino Sans",
  sans-serif; }
.factor-music-variants { margin: 1.2em 0; }
.factor-music-variant-buttons { text-align: center; }
.factor-music-variant-buttons button { font: inherit;
  font-size: 0.9em; margin: 0 0.25em; padding: 0.25em 0.9em;
  border: 1px solid #999; border-radius: 1em; background: #fff;
  cursor: pointer; }
.factor-music-variant-buttons button[aria-selected="true"] {
  background: #1a1a1a; color: #fff; }
.factor-music-variant-panel { display: none; }
.factor-music-variant-panel.active { display: block; }
.factor-music-variant-panel h4 { text-align: center;
  font-family: -apple-system, "Hiragino Sans", sans-serif;
  margin: 0.6em 0 0; }
.factor-music-diff { text-align: center; font-size: 0.88em;
  color: #444; font-family: -apple-system, "Hiragino Sans",
  sans-serif; }
.revision-history { border: 1px solid #ccc; padding: 0.6em 1em;
  font-size: 0.9em; color: #444; }
.revision-history p { margin: 0.2em 0; }
a.bar-ref { text-decoration: none; border-bottom: 1px dotted #888;
  color: inherit; }
@media print { body { max-width: none; margin: 0; }
               details { display: none; }
               .factor-music-variant-buttons { display: none; }
               .factor-music-variant-panel { display: block; } }
"""


class BlockError(Exception):
    """One factor-music block failed; carries a readable message."""


def find_tool(env_name, known_path, path_name):
    override = os.environ.get(env_name)
    if override:
        return override
    known = Path(known_path).expanduser()
    if known.is_file() and os.access(known, os.X_OK):
        return str(known)
    found = shutil.which(path_name)
    if found:
        return found
    raise BlockError(
        f"{path_name} executable not found (set {env_name})")


def factor_bin():
    return find_tool("FACTOR_BIN", "~/workspace/tools/factor/factor",
                     "factor")


def lilypond_bin():
    return find_tool(
        "LILYPOND_BIN",
        "~/workspace/tools/lilypond/lilypond-2.24.4/bin/lilypond",
        "lilypond")


def _run_factor(program):
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "block.factor"
        src.write_text(program, encoding="utf-8")
        proc = subprocess.run(
            [factor_bin(), f"-roots={REPO_ROOT}", str(src)],
            capture_output=True, text=True, timeout=300, cwd=REPO_ROOT)
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()
        raise BlockError(f"Factor failed:\n{detail[-2000:]}")
    return proc.stdout


# --- fence options -----------------------------------------------------
# tempo/audio/staff are presentation; bars/tuning/anchor/compare/
# anchored select the excerpt and the table(s) it is heard under.
# Options are validated here, before any Factor code is generated
# from them, so a fence can only name a known table, a bar range
# and a pitch word.

PITCH_WORD_RE = re.compile(r"^[a-g](?:is|es)?[0-9]$")


def _parse_bars(value):
    match = re.fullmatch(r"(\d+)-(\d+)", value or "")
    if not match or int(match.group(2)) <= int(match.group(1)):
        raise BlockError(f"bars= must be FROM-TO with TO > FROM, "
                         f"got {value!r}")
    return int(match.group(1)), int(match.group(2))


def _parse_anchor(value):
    match = re.fullmatch(r"(\d+):([a-z0-9]+)", value or "")
    if not match or not PITCH_WORD_RE.match(match.group(2)):
        raise BlockError(f"anchor must be BAR:PITCH (e.g. 2:c4), "
                         f"got {value!r}")
    return int(match.group(1)), match.group(2)


def _check_tuning(name):
    if name not in DEFAULT_TUNINGS:
        raise BlockError(
            f"unknown tuning {name!r} "
            f"(known: {', '.join(DEFAULT_TUNINGS)})")
    return name


def music_options(options):
    """Fence options -> validated dict for a factor-music block."""
    options = options or {}
    compare = None
    if "compare" in options:
        compare = [_check_tuning(name) for name in
                   options["compare"].split(",") if name]
        if not compare or len(set(compare)) != len(compare):
            raise BlockError("compare= must list distinct tunings")
    tuning = options.get("tuning")
    if tuning is not None:
        _check_tuning(tuning)
        if compare:
            raise BlockError("tuning= and compare= cannot combine")
    anchor = None
    if "anchor" in options:
        if not tuning:
            raise BlockError("anchor= needs tuning=")
        anchor = _parse_anchor(options["anchor"])
    anchored = None
    if "anchored" in options:
        if not compare:
            raise BlockError("anchored= needs compare=")
        name, sep, rest = options["anchored"].partition("@")
        if not sep:
            raise BlockError("anchored= must be NAME@BAR:PITCH, "
                             f"got {options['anchored']!r}")
        _check_tuning(name)
        if name not in compare:
            raise BlockError(f"anchored= table {name!r} is not in "
                             "compare=")
        bar, pitch = _parse_anchor(rest)
        anchored = (name, bar, pitch)
    variant = None
    if "variant" in options:
        group, sep, label = options["variant"].partition("/")
        if not sep or not group or not label or "/" in label:
            raise BlockError(
                "variant= must be GROUP/LABEL, got "
                f"{options['variant']!r}")
        variant = (group, label)
    audio_engine = options.get("audio-engine")
    if audio_engine is not None and audio_engine not in \
            ("auto", "fluidsynth", "synth"):
        raise BlockError(
            "audio-engine= must be auto, fluidsynth or synth, "
            f"got {audio_engine!r}")
    return {
        "audio_engine": audio_engine,
        "variant": variant,
        "date": options.get("date"),
        "note": options.get("note"),
        "tempo": float(options.get("tempo", DEFAULT_TEMPO)),
        "audio": options.get("audio", "on") != "off",
        "staff": options.get("staff", "on") != "off",
        "bars": (_parse_bars(options["bars"])
                 if "bars" in options else None),
        "tuning": tuning, "anchor": anchor,
        "compare": compare, "anchored": anchored}


def _excerpt_factor(opts):
    if not opts["bars"]:
        return ""
    start, end = opts["bars"]
    return f"{start} {end} md-excerpt\n"


def _tuning_specs(opts):
    """[(label, factor_call)] per player, or [] for a plain block.

    The call consumes a dup of the (excerpted) score and prints
    the analysis row, the events marker and the events.
    """
    specs = []
    if opts["compare"]:
        for name in opts["compare"]:
            specs.append((name, f'dup "{name}" md-tuning.\n'))
        if opts["anchored"]:
            name, bar, pitch = opts["anchored"]
            label = f"{name}（{pitch} に再錨定）"
            specs.append((label,
                          f'dup "{name}" "{label}" {bar} {pitch} '
                          "md-tuning-anchored.\n"))
    elif opts["tuning"]:
        name = opts["tuning"]
        if opts["anchor"]:
            bar, pitch = opts["anchor"]
            label = f"{name}（{pitch} に再錨定）"
            specs.append((label,
                          f'dup "{name}" "{label}" {bar} {pitch} '
                          "md-tuning-anchored.\n"))
        else:
            specs.append((name, f'dup "{name}" md-tuning.\n'))
    return specs


def _parse_events(lines):
    events = []
    for line in lines:
        if line.strip():
            fields = line.split()
            onset, freq, beats = fields[:3]
            velocity = int(fields[3]) if len(fields) > 3 else 80
            program = int(fields[4]) if len(fields) > 4 else 0
            events.append((float(onset), float(freq), float(beats),
                           velocity, program))
    return events


def _parse_analysis_row(line):
    name, sonorities, triads, sevenths, mean, worst = \
        line.split("\t")
    return {"name": name, "sonorities": int(sonorities),
            "triads": triads, "sevenths": sevenths,
            "mean": float(mean), "max": float(worst)}


def run_factor_block(code, options=None):
    """Evaluate one DSL block.

    Return (lilypond_text, abc_text, entries): the staff/ABC
    projections of the (possibly excerpted) score -- empty
    strings when staff=off -- and one entry per player, each
    {"name": label or None, "analysis": row or None, "events":
    [(onset_beats, frequency_hz, beats, velocity, program)]}
    from the MIDI performance layer (dynamics, ornaments,
    fermata/breath timing, swing and string-technique program
    applied), frequencies at the exact ratios of the entry's
    tuning table anchored so A4 sounds at the score reference
    (default 440 Hz).  A plain block has one unnamed entry; a
    tuning=/compare= block has one entry per table, with the
    analysis row computed from the same retuned excerpt.
    Output the block itself prints (an example file's verdicts)
    precedes the start marker and is discarded.
    """
    opts = music_options(options)
    specs = _tuning_specs(opts)
    program = [FACTOR_PRELUDE, code.rstrip() + "\n",
               'dup score? [ "block must leave a score" throw ] '
               "unless\n",
               _excerpt_factor(opts),
               f'"{START_MARKER}" print\n',
               f'"{BARS_MARKER}" print\n',
               "dup md-bar-count.\n"]
    if opts["staff"]:
        program += ["dup >lilypond print\n",
                    f'"{ABC_MARKER}" print\n',
                    "dup >abc print\n"]
    if specs:
        for _label, call in specs:
            program += [f'"{TUNING_MARKER}" print\n', call]
    else:
        program += [f'"{EVENTS_MARKER}" print\n', "dup md-events.\n"]
    program.append("drop\n")
    out = _run_factor("".join(program))
    _discarded, sep, rest = out.rpartition(START_MARKER + "\n")
    if not sep:
        raise BlockError("Factor output missing markers")
    lilypond_lines, abc_lines = [], []
    entries = []
    section = "lilypond" if opts["staff"] else None
    bar_count = 0
    for line in rest.splitlines():
        if line == BARS_MARKER:
            section = "bars"
        elif section == "bars" and line.strip().isdigit():
            bar_count = int(line.strip())
            section = "lilypond" if opts["staff"] else None
        elif line == ABC_MARKER:
            section = "abc"
        elif line == TUNING_MARKER:
            entries.append({"name": None, "analysis": None,
                            "events": []})
            section = "analysis"
        elif line == EVENTS_MARKER:
            if not entries:
                entries.append({"name": None, "analysis": None,
                                "events": []})
            section = "events"
        elif section == "lilypond":
            lilypond_lines.append(line)
        elif section == "abc":
            abc_lines.append(line)
        elif section == "analysis" and "\t" in line:
            row = _parse_analysis_row(line)
            entries[-1]["name"] = row["name"]
            entries[-1]["analysis"] = row
        elif section == "events":
            entries[-1]["events"].extend(_parse_events([line]))
    for entry in entries:
        entry["bars"] = bar_count
    if len(entries) != max(len(specs), 1):
        raise BlockError("Factor output incomplete "
                         f"({len(entries)} player(s))")
    return ("\n".join(lilypond_lines).strip(),
            "\n".join(abc_lines).strip(), entries)


def run_analysis_block(code, tunings=DEFAULT_TUNINGS, options=None):
    """Evaluate a score block; return one dict per tuning table."""
    for name in tunings:
        _check_tuning(name)
    opts = music_options(options)
    names = " ".join(f'"{name}"' for name in tunings)
    program = (FACTOR_PRELUDE + code.rstrip() + "\n"
               'dup score? [ "block must leave a score" throw ] '
               "unless\n"
               + _excerpt_factor(opts)
               + f'"{START_MARKER}" print\n'
               + f"{{ {names} }} md-analysis.\n")
    out = _run_factor(program)
    _discarded, sep, rest = out.rpartition(START_MARKER + "\n")
    rows = [_parse_analysis_row(line)
            for line in rest.splitlines() if "\t" in line]
    if not sep or len(rows) != len(tunings):
        raise BlockError("analysis output incomplete")
    return rows


def run_check_block(code, options=None):
    """Evaluate a score block; return (findings, rows, roman).

    findings is a list of dicts {kind, severity, bar, beat,
    voices, message} from music.notation.harmony-check;
    tuning rows are the per-table analysis rows (empty when
    the score has no tonic); roman is {progression, cadences}
    from music.notation.roman, cadences a list of dicts
    {kind, bar, message}.
    """
    opts = music_options(options)
    program = (FACTOR_PRELUDE + code.rstrip() + "\n"
               'dup score? [ "block must leave a score" throw ] '
               "unless\n"
               + _excerpt_factor(opts)
               + f'"{START_MARKER}" print\n'
               + "md-check.\n")
    out = _run_factor(program)
    _discarded, sep, rest = out.rpartition(START_MARKER + "\n")
    if not sep:
        raise BlockError("check output incomplete")
    findings, rows = [], []
    roman = {"progression": "", "cadences": []}
    section = "findings"
    for line in rest.splitlines():
        if line == TUNING_MARKER:
            section = "tunings"
        elif line == ROMAN_MARKER:
            section = "roman"
        elif section == "roman" and not roman["progression"] \
                and "\t" not in line:
            roman["progression"] = line
        elif section == "roman" and "\t" in line:
            kind, bar, message = line.split("\t", 2)
            roman["cadences"].append({
                "kind": kind, "bar": int(bar),
                "message": message})
        elif "\t" in line and section == "findings":
            kind, severity, bar, beat, voices, message = \
                line.split("\t", 5)
            findings.append({
                "kind": kind, "severity": severity,
                "bar": int(bar), "beat": float(beat),
                "voices": voices, "message": message})
        elif "\t" in line and section == "tunings":
            rows.append(_parse_analysis_row(line))
    return findings, rows, roman


# --- audio synthesis ---------------------------------------------------
# Decaying harmonic tone per sounding event, mono 22050 Hz.
# Deterministic: fixed sample rate, envelope and partial gains.

SAMPLE_RATE = 22050
PARTIALS = ((1, 1.0), (2, 0.45), (3, 0.18), (4, 0.07))


def synthesize_wav(events, tempo=DEFAULT_TEMPO):
    """Sounding events -> WAV bytes (16-bit mono)."""
    seconds_per_beat = 60.0 / tempo
    total_beats = max((e[0] + e[2] for e in events),
                      default=0.0)
    frames = int((total_beats * seconds_per_beat + 0.4)
                 * SAMPLE_RATE) + 1
    mix = [0.0] * frames
    for event in events:
        onset, freq, beats = event[:3]
        velocity = event[3] if len(event) > 3 else 80
        program = event[4] if len(event) > 4 else 0
        gain = min(velocity, 112) / 80.0
        # String-technique timbres (MIDI programs from the
        # performance layer): pizzicato decays fast with few
        # partials, arco strings attack slowly and sustain,
        # con sordino is darker and softer.
        if program == 45:
            partials, decay, attack_s = PARTIALS[:2], 7.0, 0.004
        elif program == 49:
            partials, decay, attack_s = PARTIALS[:3], 1.2, 0.03
            gain *= 0.8
        elif program == 48:
            partials, decay, attack_s = PARTIALS, 1.2, 0.03
        else:
            partials, decay, attack_s = PARTIALS, 2.2, 0.008
        start = int(onset * seconds_per_beat * SAMPLE_RATE)
        length = max(int(beats * seconds_per_beat * SAMPLE_RATE), 1)
        release = int(0.35 * SAMPLE_RATE)
        for i in range(length + release):
            index = start + i
            if index >= frames:
                break
            t = i / SAMPLE_RATE
            if i < length:
                attack = min(1.0, i / (attack_s * SAMPLE_RATE))
                envelope = attack * (0.35 + 0.65
                                     * math.exp(-decay * t))
            else:
                envelope = 0.35 * math.exp(
                    -decay * length / SAMPLE_RATE) * math.exp(
                    -9.0 * (i - length) / SAMPLE_RATE)
            value = 0.0
            for harmonic, partial_gain in partials:
                value += partial_gain * math.sin(
                    2.0 * math.pi * freq * harmonic * t)
            mix[index] += gain * envelope * value
    peak = max((abs(v) for v in mix), default=0.0) or 1.0
    scale = 0.82 * 32767 / peak
    pcm = b"".join(struct.pack("<h", int(max(-32767, min(32767,
                                                         v * scale))))
                   for v in mix)
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(pcm)
    return buffer.getvalue()


# --- FluidSynth rendering ----------------------------------------------
# The performance events become a format-0 MIDI file (nearest
# note + pitch bend at the exact ratio, program per channel,
# channels allocated by program+bend like the MIDI projection),
# FluidSynth renders it with a soundfont (MS Basic, MIT), and
# ffmpeg encodes MP3.  Only the MP3 is embedded, so the
# soundfont's tens of megabytes never reach the HTML.  Sample
# tuning is recording-dependent: the bend is exact relative to
# the sample's own pitch, unlike the stdlib synth whose
# frequency is exact outright.

AUDIO_ENGINES = ("auto", "fluidsynth", "synth")
_audio_engine_override = None
_fluidsynth_used = []  # soundfont basenames actually rendered


def fluidsynth_bin():
    override = os.environ.get("FLUIDSYNTH_BIN")
    if override:
        return override if Path(override).is_file() else None
    known = Path("~/workspace/tools/fluidsynth/bin/fluidsynth") \
        .expanduser()
    if known.is_file() and os.access(known, os.X_OK):
        return str(known)
    return shutil.which("fluidsynth")


def soundfont_path():
    for env_name in ("FACTOR_MUSIC_SOUNDFONT", "SOUNDFONT_PATH"):
        override = os.environ.get(env_name)
        if override:
            return override if Path(override).is_file() else None
    candidates = [
        "~/workspace/tools/soundfonts/MS-Basic.sf3",
        "~/workspace/tools/soundfonts/MuseScore_General.sf3",
        "~/workspace/tools/fluidsynth/MS-Basic.sf3",
        "/usr/share/sounds/sf3/MS-Basic.sf3",
        "/usr/share/sounds/sf2/FluidR3_GM.sf2",
        "/usr/share/sounds/sf2/default-GM.sf2",
    ]
    for candidate in candidates:
        path = Path(candidate).expanduser()
        if path.is_file():
            return str(path)
    return None


def _vlq(value):
    chunks = [value & 0x7F]
    value >>= 7
    while value:
        chunks.append(0x80 | (value & 0x7F))
        value >>= 7
    return bytes(reversed(chunks))


def events_to_midi(events, tempo=DEFAULT_TEMPO):
    """Performance events -> format-0 MIDI bytes (960 ppq).

    Each note is the nearest MIDI note plus a pitch bend for
    the exact frequency (bend range the default +-2 semitones;
    deviation from the nearest note is at most 50 cents).
    Channels are allocated by (program, bend) while notes
    overlap, drum channel 9 excluded; a channel is stolen from
    the earliest-ending note only when all 15 are busy.
    """
    ppq = 960
    messages = []  # (tick, order, bytes); note-off order 0
    micros = int(60_000_000 / tempo)
    messages.append((0, 0, b"\xff\x51\x03"
                     + micros.to_bytes(3, "big")))
    channels = [{"program": None, "bend": None, "free": -1.0,
                 "active": []} for _ in range(16)]
    pool = [c for c in range(16) if c != 9]
    for event in sorted(events, key=lambda e: (e[0], e[1])):
        onset, freq, beats = event[:3]
        velocity = event[3] if len(event) > 3 else 80
        program = event[4] if len(event) > 4 else 0
        note = int(round(69 + 12 * math.log2(freq / 440.0)))
        note = max(0, min(127, note))
        cents = 1200 * math.log2(
            freq / (440.0 * 2 ** ((note - 69) / 12)))
        bend = int(round(8192 + cents / 200 * 8192))
        bend = max(0, min(16383, bend))
        end = onset + max(beats, 0.05)
        chosen = None
        for channel in pool:
            state = channels[channel]
            if state["free"] <= onset and \
                    state["program"] == program and \
                    state["bend"] == bend:
                chosen = channel
                break
        if chosen is None:
            for channel in pool:
                if channels[channel]["free"] <= onset:
                    chosen = channel
                    break
        if chosen is None:
            chosen = min(pool, key=lambda c: channels[c]["free"])
            for active_note, _end in channels[chosen]["active"]:
                messages.append((
                    int(round(onset * ppq)), 0,
                    bytes([0x80 | chosen, active_note, 0])))
            channels[chosen]["active"] = []
        state = channels[chosen]
        tick = int(round(onset * ppq))
        if state["program"] != program:
            messages.append((tick, 1,
                             bytes([0xC0 | chosen, program])))
            state["program"] = program
        if state["bend"] != bend:
            messages.append((tick, 1, bytes(
                [0xE0 | chosen, bend & 0x7F, bend >> 7])))
            state["bend"] = bend
        messages.append((tick, 2, bytes(
            [0x90 | chosen, note,
             max(1, min(127, int(velocity)))])))
        messages.append((int(round(end * ppq)), 0,
                         bytes([0x80 | chosen, note, 0])))
        state["active"] = [(n, e) for n, e in state["active"]
                           if e > onset]
        state["active"].append((note, end))
        state["free"] = max(state["free"], end)
    total = max((e[0] + e[2] for e in events), default=0.0)
    messages.append((int(round((total + 2) * ppq)), 3,
                     b"\xff\x2f\x00"))
    track = bytearray()
    last = 0
    for tick, _order, data in sorted(messages):
        track += _vlq(max(tick - last, 0)) + data
        last = max(last, tick)
    header = (b"MThd" + struct.pack(">IHHH", 6, 0, 1, ppq))
    return header + b"MTrk" + struct.pack(">I", len(track)) \
        + bytes(track)


def _trim_normalize_wav(wav_bytes, max_seconds):
    """Trim FluidSynth's tail and peak-normalize to 0.89.

    FluidSynth renders past the MIDI end until voices fall
    silent and its absolute level is low; the embedded player
    should match the stdlib synth's loudness and length
    (score length plus a short decay tail).
    """
    with wave.open(io.BytesIO(wav_bytes), "rb") as wav:
        channels, width = wav.getnchannels(), wav.getsampwidth()
        rate, frames = wav.getframerate(), wav.getnframes()
        raw = wav.readframes(frames)
    if width != 2:
        return wav_bytes
    keep = min(frames, int(max_seconds * rate))
    raw = raw[:keep * channels * width]
    samples = struct.unpack(f"<{len(raw) // 2}h", raw)
    peak = max((abs(v) for v in samples), default=0)
    if peak:
        scale = 0.89 * 32767 / peak
        samples = tuple(int(max(-32767, min(32767, v * scale)))
                        for v in samples)
    buffer = io.BytesIO()
    with wave.open(buffer, "wb") as wav:
        wav.setnchannels(channels)
        wav.setsampwidth(width)
        wav.setframerate(rate)
        wav.writeframes(struct.pack(f"<{len(samples)}h", *samples))
    return buffer.getvalue()


def render_fluidsynth_wav(events, tempo=DEFAULT_TEMPO):
    """Events -> WAV bytes via FluidSynth; BlockError if absent."""
    binary, soundfont = fluidsynth_bin(), soundfont_path()
    if not binary or not soundfont:
        raise BlockError(
            "fluidsynth engine unavailable "
            f"(binary={binary}, soundfont={soundfont})")
    with tempfile.TemporaryDirectory() as tmp:
        midi = Path(tmp) / "events.mid"
        wav = Path(tmp) / "events.wav"
        midi.write_bytes(events_to_midi(events, tempo))
        proc = subprocess.run(
            [binary, "-ni", "-g", "0.9", "-r", "44100",
             "-F", str(wav), soundfont, str(midi)],
            capture_output=True, text=True, timeout=300)
        if proc.returncode != 0 or not wav.is_file() \
                or wav.stat().st_size < 1000:
            detail = (proc.stderr or proc.stdout).strip()
            raise BlockError(f"FluidSynth failed:\n{detail[-1000:]}")
        _fluidsynth_used.append(Path(soundfont).name)
        total = max((e[0] + e[2] for e in events), default=0.0)
        return _trim_normalize_wav(
            wav.read_bytes(), total * 60.0 / tempo + 1.5)


def _encode_mp3(wav_bytes, bitrate="64k"):
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        return None
    proc = subprocess.run(
        [ffmpeg, "-v", "error", "-f", "wav", "-i", "pipe:0",
         "-codec:a", "libmp3lame", "-b:a", bitrate, "-f", "mp3",
         "pipe:1"],
        input=wav_bytes, capture_output=True, timeout=300)
    if proc.returncode != 0 or not proc.stdout:
        return None
    return proc.stdout


def encode_audio(events, tempo=DEFAULT_TEMPO, engine=None):
    """Events -> (bytes, mime).

    engine: auto (FluidSynth when binary+soundfont+ffmpeg are
    present, else the stdlib synth), fluidsynth (error when
    unavailable), or synth.  Default from --audio-engine /
    FACTOR_MUSIC_AUDIO_ENGINE / auto.
    """
    engine = engine or _audio_engine_override or \
        os.environ.get("FACTOR_MUSIC_AUDIO_ENGINE") or "auto"
    if engine not in AUDIO_ENGINES:
        raise BlockError(f"unknown audio engine {engine!r}")
    if engine == "fluidsynth" or (
            engine == "auto" and fluidsynth_bin()
            and soundfont_path() and shutil.which("ffmpeg")):
        try:
            wav_bytes = render_fluidsynth_wav(events, tempo)
        except BlockError:
            if engine == "fluidsynth":
                raise
        else:
            mp3 = _encode_mp3(wav_bytes, "96k")
            if mp3:
                return mp3, "audio/mpeg"
            if engine == "fluidsynth":
                return wav_bytes, "audio/wav"
    wav_bytes = synthesize_wav(events, tempo)
    mp3 = _encode_mp3(wav_bytes)
    if mp3:
        return mp3, "audio/mpeg"
    return wav_bytes, "audio/wav"


def _hoist_paper(lilypond_text):
    """(paper contents, rest): lift a top-level \\paper block.

    A score with a paper slot makes >lilypond emit
    \\paper { ... } before the music; inside the template's
    \\score that is an error, so the contents move into the
    template's own \\paper (after the defaults, so a score's
    indent for instrument names wins).
    """
    match = re.search(r"\\paper\s*\{", lilypond_text)
    if not match:
        return "", lilypond_text
    depth = 0
    for index in range(match.end() - 1, len(lilypond_text)):
        if lilypond_text[index] == "{":
            depth += 1
        elif lilypond_text[index] == "}":
            depth -= 1
            if depth == 0:
                contents = lilypond_text[match.end():index]
                rest = (lilypond_text[:match.start()]
                        + lilypond_text[index + 1:])
                return contents.strip(), rest.strip()
    return "", lilypond_text


def render_staff_png(lilypond_text):
    """LilyPond text -> cropped PNG bytes."""
    paper, music = _hoist_paper(lilypond_text)
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "staff.ly"
        src.write_text(LILYPOND_TEMPLATE % (paper, music),
                       encoding="utf-8")
        proc = subprocess.run(
            [lilypond_bin(), "-fpng", "-dcrop", "-dresolution=250",
             "-o", str(Path(tmp) / "staff"), str(src)],
            capture_output=True, text=True, timeout=300, cwd=tmp)
        cropped = Path(tmp) / "staff.cropped.png"
        if proc.returncode != 0 or not cropped.is_file():
            detail = (proc.stderr or proc.stdout).strip()
            raise BlockError(f"LilyPond failed:\n{detail[-2000:]}")
        return cropped.read_bytes()


def parse_options(info):
    """Fence info string -> (kind, options dict)."""
    try:
        parts = shlex.split(info)
    except ValueError:
        parts = info.split()
    if not parts:
        return "code", {}
    options = {}
    for part in parts[1:]:
        if "=" in part:
            key, value = part.split("=", 1)
            options[key] = value
    return parts[0], options


def _analysis_table_html(rows):
    """Analysis table + mechanical verdict for tuning rows."""
    body = "".join(
        f"<tr><td>{html.escape(row['name'])}</td>"
        f"<td>{row['sonorities']}</td><td>{row['triads']}</td>"
        f"<td>{row['sevenths']}</td>"
        f"<td>{row['mean']:.2f}</td><td>{row['max']:.2f}</td></tr>"
        for row in rows)
    best_mean = min(rows, key=lambda row: row["mean"])
    best_triads = max(
        rows, key=lambda row: int(row["triads"].split("/")[0]))
    verdict = (
        f"判定：平均偏差が最小なのは {best_mean['name']} "
        f"（{best_mean['mean']:.2f} セント）、完全な三和音が"
        f"最も多いのは {best_triads['name']} "
        f"（{best_triads['triads']}）である。")
    return (
        '<table class="factor-music-analysis">\n'
        "<tr><th>調律表</th><th>同時音</th><th>三和音 完全/全体</th>"
        "<th>七の和音 完全/全体</th><th>平均偏差（セント）</th>"
        "<th>最大偏差（セント）</th></tr>\n"
        + body + "\n</table>\n"
        f"<figcaption>{html.escape(verdict)}</figcaption>\n")


def _player_html(entry, tempo, engine=None):
    data, mime = encode_audio(entry["events"], tempo, engine)
    audio_b64 = base64.b64encode(data).decode("ascii")
    audio = (f'<audio controls preload="metadata" '
             f'src="data:{mime};base64,{audio_b64}"></audio>')
    if entry["name"]:
        return (f"<p><span>{html.escape(entry['name'])}</span>\n"
                f"{audio}</p>\n")
    return audio + "\n"



def slugify(text):
    slug = re.sub(r"[^0-9A-Za-z_-]+", "-", text).strip("-")
    return slug or "x"


def variant_anchor(group, label, lineno):
    return (f"fm-variant-{slugify(group)}-{slugify(label)}"
            f"-{lineno}")


def variant_diff(base_events, events):
    """Event-level diff summary of one take against the first.

    Events are (onset, frequency, beats, ...) from the
    performance layer, sorted by onset then frequency.  Counts
    positions whose pitch changed and positions whose onset or
    length changed; this is a revision aid, not a notation
    diff (spelling and marks are not compared).
    """
    def key(event):
        return (round(event[0], 6), round(event[1], 3))
    base = sorted(base_events, key=key)
    other = sorted(events, key=key)
    pitch = rhythm = 0
    for old, new in zip(base, other):
        if abs(old[1] - new[1]) > 0.01:
            pitch += 1
        if abs(old[0] - new[0]) > 1e-6 or \
                abs(old[2] - new[2]) > 1e-6:
            rhythm += 1
    total = max((e[0] + e[2] for e in other), default=0.0)
    return {"events": len(other), "base_events": len(base),
            "pitch_changed": pitch, "rhythm_changed": rhythm,
            "added": max(len(other) - len(base), 0),
            "removed": max(len(base) - len(other), 0),
            "beats": total}


def _diff_html(diff):
    return (
        '<p class="factor-music-diff">最初の案との差：'
        f"音 {diff['base_events']}→{diff['events']}件"
        f"（追加{diff['added']}・削除{diff['removed']}）、"
        f"音高の変化{diff['pitch_changed']}件、"
        f"リズムの変化{diff['rhythm_changed']}件、"
        f"全長{diff['beats']:g}拍</p>\n")


def _meta_html(opts):
    bits = []
    if opts.get("date"):
        bits.append(html.escape(opts["date"]))
    if opts.get("note"):
        bits.append(html.escape(opts["note"]))
    if not bits:
        return ""
    return ('<figcaption class="factor-music-meta">'
            + " — ".join(bits) + "</figcaption>\n")


def _bar_anchors(anchor, entries):
    count = entries[0].get("bars", 0) if entries else 0
    return "".join(
        f'<span id="{anchor}-bar-{n}"></span>'
        for n in range(1, count + 1))


def _figure_parts(code, opts, lilypond_text, abc_text, entries,
                  lineno, anchor):
    parts = []
    if opts["staff"]:
        png = render_staff_png(lilypond_text)
        b64 = base64.b64encode(png).decode("ascii")
        parts.append(
            f'<img alt="楽譜（{lineno}行目のブロック）" '
            f'src="data:image/png;base64,{b64}">\n')
    parts.append(_meta_html(opts))
    rows = [entry["analysis"] for entry in entries
            if entry["analysis"]]
    if rows:
        parts.append(_analysis_table_html(rows))
    if opts["audio"]:
        players = "".join(
            _player_html(entry, opts["tempo"], opts["audio_engine"])
            for entry in entries if entry["events"])
        if players:
            if any(entry["name"] for entry in entries):
                players = ('<div class="factor-music-players">\n'
                           + players + "</div>\n")
            parts.append(players)
    if opts["staff"]:
        parts.append(
            "<details><summary>ABC</summary>\n"
            f"<pre><code>{html.escape(abc_text)}</code></pre>"
            "</details>\n")
    parts.append(
        "<details><summary>Factor DSL（原本）</summary>\n"
        f"<pre><code>{html.escape(code.rstrip())}</code></pre>"
        "</details>\n")
    parts.append(_bar_anchors(anchor, entries))
    return "".join(parts)


def block_html(code, lineno, options=None, anchor=None):
    """HTML for one factor-music block; raises BlockError."""
    opts = music_options(options)
    anchor = anchor or f"fm-{lineno}"
    lilypond_text, abc_text, entries = \
        run_factor_block(code, options)
    return (f'<figure class="factor-music" id="{anchor}">\n'
            + _figure_parts(code, opts, lilypond_text, abc_text,
                            entries, lineno, anchor)
            + "</figure>")


def variant_group_html(items):
    """HTML + errors for consecutive variant=GROUP/LABEL blocks.

    items is [(lineno, code, options)]; labels switch panels in
    the browser (inline script, no external assets) and every
    take prints.  A failing take shows its error in its panel
    and does not stop the others.
    """
    group = music_options(items[0][2])["variant"][0]
    rendered = []
    errors = []
    base_events = None
    for lineno, code, options in items:
        opts = music_options(options)
        _group, label = opts["variant"]
        anchor = variant_anchor(group, label, lineno)
        try:
            lilypond_text, abc_text, entries = \
                run_factor_block(code, options)
            events = entries[0]["events"] if entries else []
            if base_events is None:
                base_events = events
                diff = ""
            else:
                diff = _diff_html(variant_diff(base_events,
                                               events))
            inner = (diff + _figure_parts(
                code, opts, lilypond_text, abc_text, entries,
                lineno, anchor))
        except BlockError as exc:
            errors.append((lineno, str(exc)))
            inner = ('<div class="factor-music-error">'
                     f"factor-music ブロック（{lineno}行目）の"
                     f"生成に失敗しました。\n"
                     f"{html.escape(str(exc))}</div>")
        rendered.append((label, anchor, inner))
    buttons = "".join(
        f'<button type="button" data-target="{anchor}" '
        f'aria-selected="{"true" if i == 0 else "false"}">'
        f"{html.escape(label)}</button>"
        for i, (label, anchor, _inner) in enumerate(rendered))
    panels = "".join(
        f'<section class="factor-music-variant-panel'
        f'{" active" if i == 0 else ""}" id="{anchor}">\n'
        f"<h4>{html.escape(label)}</h4>\n"
        f'<figure class="factor-music">\n{inner}</figure>\n'
        "</section>\n"
        for i, (label, anchor, inner) in enumerate(rendered))
    return ('<div class="factor-music-variants">\n'
            '<div class="factor-music-variant-buttons">'
            + buttons + "</div>\n" + panels + "</div>"), errors


CHECK_KIND_LABELS = {
    "parallel-fifth": "平行五度",
    "parallel-octave": "平行八度",
    "direct-fifth": "直接五度",
    "direct-octave": "直接八度",
    "voice-crossing": "声部交差",
    "voice-overlap": "声部重なり",
    "spacing-gap": "声部間隔",
    "unresolved-leading-tone": "導音未解決",
    "unresolved-seventh": "七度未解決",
    "augmented-melodic": "増音程旋律",
    "comma-placement": "コンマ配置",
}
CHECK_SEVERITY_LABELS = {
    "error": "誤り", "warning": "注意", "info": "情報"}


def _roman_table_html(roman):
    """Bar-level Roman progression table plus cadences."""
    if not roman or not roman.get("progression"):
        return ""
    bars = roman["progression"].split(" | ")
    body = "".join(
        f"<tr><td>{index + 1}</td>"
        f"<td>{html.escape(label)}</td></tr>"
        for index, label in enumerate(bars))
    table = (
        '<table class="factor-music-analysis '
        'factor-music-roman">\n'
        "<tr><th>小節</th><th>ローマ数字</th></tr>\n"
        + body + "\n</table>\n")
    if roman.get("cadences"):
        items = "、".join(
            f"第{c['bar']}小節 {html.escape(c['message'])}"
            for c in roman["cadences"])
        table += f"<p>終止：{items}。</p>\n"
    return table


def _check_table_html(findings, rows, roman=None):
    """Findings table + tuning summary + verdict sentence."""
    if findings:
        body = "".join(
            "<tr>"
            f"<td>{html.escape(CHECK_KIND_LABELS.get(f['kind'], f['kind']))}</td>"
            f"<td>{html.escape(CHECK_SEVERITY_LABELS.get(f['severity'], f['severity']))}</td>"
            f"<td>{f['bar']}</td><td>{f['beat']:g}</td>"
            f"<td>{html.escape(f['voices'])}</td>"
            f"<td>{html.escape(f['message'])}</td></tr>"
            for f in findings)
        table = (
            '<table class="factor-music-analysis '
            'factor-music-check">\n'
            "<tr><th>種別</th><th>程度</th><th>小節</th>"
            "<th>拍</th><th>声部</th><th>内容</th></tr>\n"
            + body + "\n</table>\n")
    else:
        table = "<p>指摘はありません。</p>\n"
    counts = {severity: sum(
        1 for f in findings if f["severity"] == severity)
        for severity in ("error", "warning", "info")}
    verdict = (
        f"判定：誤り{counts['error']}件、"
        f"注意{counts['warning']}件、情報{counts['info']}件。")
    if rows:
        best = min(rows, key=lambda row: row["mean"])
        verdict += (
            f"平均偏差が最小なのは {best['name']} "
            f"（{best['mean']:.2f} セント）である。")
        table += _analysis_table_html(rows)
    table += _roman_table_html(roman)
    return table + f"<figcaption>{html.escape(verdict)}</figcaption>\n"


def check_html(code, lineno, options=None):
    """HTML findings table + verdict for a factor-music-check block."""
    findings, rows, roman = run_check_block(code, options)
    return (
        '<figure class="factor-music">\n'
        + _check_table_html(findings, rows, roman)
        + "<details><summary>Factor DSL（原本）</summary>\n"
        f"<pre><code>{html.escape(code.rstrip())}</code></pre>"
        "</details>\n</figure>")


def analysis_html(code, lineno, options=None):
    """HTML table + verdict for one factor-music-analysis block."""
    options = options or {}
    tunings = tuple(options.get(
        "tunings", ",".join(DEFAULT_TUNINGS)).split(","))
    rows = run_analysis_block(code, tunings, options)
    return (
        '<figure class="factor-music">\n'
        + _analysis_table_html(rows)
        + "<details><summary>Factor DSL（原本）</summary>\n"
        f"<pre><code>{html.escape(code.rstrip())}</code></pre>"
        "</details>\n</figure>")


# --- minimal Markdown subset -------------------------------------------

FENCE_RE = re.compile(r"^```(.*?)\s*$")
HEADING_RE = re.compile(r"^(#{1,6})\s+(.*)$")
UL_RE = re.compile(r"^[-*]\s+(.*)$")
OL_RE = re.compile(r"^\d+[.)]\s+(.*)$")


def inline(text, refs=None):
    text = html.escape(text)
    if refs:
        def bar_ref(match):
            anchor = refs.get("last_anchor")
            number = match.group(1)
            if not anchor:
                return match.group(0)
            return (f'<a class="bar-ref" '
                    f'href="#{anchor}-bar-{number}">'
                    f"第{number}小節</a>")

        def variant_ref(match):
            key = match.group(1)
            anchor = refs.get("variants", {}).get(key)
            label = key.partition("/")[2] or key
            if not anchor:
                return match.group(0)
            return (f'<a class="bar-ref" href="#{anchor}">'
                    f"{html.escape(label)}案</a>")

        text = re.sub(r"\[\[bar:(\d+)\]\]", bar_ref, text)
        text = re.sub(r"\[\[variant:([^\]]+)\]\]",
                      variant_ref, text)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"(?<!\*)\*([^*]+)\*(?!\*)", r"<em>\1</em>", text)
    text = re.sub(r"\[([^\]]+)\]\(([^)\s]+)\)",
                  r'<a href="\2">\1</a>', text)
    return text


def split_blocks(markdown):
    """Yield (kind, lineno, text): 'music', 'code', or 'prose' chunks.

    lineno is the 1-based line of the opening fence for fenced
    blocks, and of the first line for prose.
    """
    lines = markdown.splitlines()
    i = 0
    prose = []
    prose_start = 1

    def flush():
        nonlocal prose
        if any(line.strip() for line in prose):
            yield ("prose", prose_start, "\n".join(prose), {})
        prose = []

    while i < len(lines):
        match = FENCE_RE.match(lines[i])
        if match:
            yield from flush()
            info, options = parse_options(match.group(1))
            start = i + 1
            body = []
            i += 1
            while i < len(lines) and not FENCE_RE.match(lines[i]):
                body.append(lines[i])
                i += 1
            i += 1  # closing fence (or EOF: unterminated, still used)
            kind = {"factor-music": "music",
                    "factor-music-analysis": "analysis",
                    "factor-music-check": "check"}.get(
                        info, "code")
            yield (kind, start, "\n".join(body), options)
        else:
            if not prose:
                prose_start = i + 1
            prose.append(lines[i])
            i += 1
    yield from flush()


def prose_html(text, refs=None):
    def inline_ref(t):
        return inline(t, refs)

    out = []
    paragraph = []
    list_items = []
    list_tag = None

    def flush_paragraph():
        if paragraph:
            out.append("<p>" + inline_ref(" ".join(paragraph)) + "</p>")
            paragraph.clear()

    def flush_list():
        nonlocal list_tag
        if list_items:
            items = "".join(f"<li>{inline_ref(item)}</li>"
                            for item in list_items)
            out.append(f"<{list_tag}>{items}</{list_tag}>")
            list_items.clear()
            list_tag = None

    for line in text.splitlines():
        stripped = line.strip()
        heading = HEADING_RE.match(stripped)
        ul = UL_RE.match(stripped)
        ol = OL_RE.match(stripped)
        if not stripped:
            flush_paragraph()
            flush_list()
        elif heading:
            flush_paragraph()
            flush_list()
            level = len(heading.group(1))
            out.append(f"<h{level}>{inline_ref(heading.group(2))}"
                       f"</h{level}>")
        elif stripped in ("---", "***", "___"):
            flush_paragraph()
            flush_list()
            out.append("<hr>")
        elif stripped.startswith(">"):
            flush_paragraph()
            flush_list()
            out.append("<blockquote><p>"
                       + inline_ref(stripped.lstrip("> ")) + "</p>"
                       "</blockquote>")
        elif ul or ol:
            flush_paragraph()
            tag = "ul" if ul else "ol"
            if list_tag not in (None, tag):
                flush_list()
            list_tag = tag
            list_items.append((ul or ol).group(1))
        else:
            flush_list()
            paragraph.append(stripped)
    flush_paragraph()
    flush_list()
    return "\n".join(out)


def parse_frontmatter(markdown):
    """(metadata, rest): optional --- header at document start.

    Keys title/date/revised/note/author are plain values;
    ``history:`` introduces ``- DATE: note`` list items shown
    as the revision history.  Unknown keys are kept out of the
    output.  No header -> ({}, markdown).
    """
    if not markdown.startswith("---\n"):
        return {}, markdown
    end = markdown.find("\n---\n", 4)
    if end < 0:
        return {}, markdown
    meta = {"history": []}
    in_history = False
    for line in markdown[4:end].splitlines():
        stripped = line.strip()
        if stripped == "history:":
            in_history = True
        elif in_history and stripped.startswith("- "):
            meta["history"].append(stripped[2:])
        elif ":" in line and not line.startswith((" ", "\t")):
            key, value = line.split(":", 1)
            in_history = False
            if key.strip() in ("title", "date", "revised",
                               "note", "author"):
                meta[key.strip()] = value.strip()
    return meta, markdown[end + 5:]


def frontmatter_html(meta):
    if not meta or not any(meta.get(key) for key in
                           ("date", "revised", "note", "author",
                            "history")):
        return ""
    bits = []
    for key, label in (("author", "作者"), ("date", "作成"),
                       ("revised", "改訂"), ("note", "メモ")):
        if meta.get(key):
            bits.append(f"<p>{label}："
                        f"{html.escape(meta[key])}</p>")
    if meta.get("history"):
        items = "".join(f"<li>{html.escape(item)}</li>"
                        for item in meta["history"])
        bits.append(f"<p>改訂履歴</p><ul>{items}</ul>")
    return ('<section class="revision-history">\n'
            + "\n".join(bits) + "\n</section>")


def convert(markdown, title="", audio_engine=None):
    """Markdown -> (html_document, errors).

    errors is a list of (lineno, message) for failed music blocks;
    the document is still produced, with the error shown in place.
    Consecutive variant=GROUP/LABEL blocks render as one
    comparison; [[bar:N]] in prose links to the nearest
    preceding score's bar anchor and [[variant:GROUP/LABEL]]
    to that take.
    """
    global _audio_engine_override
    _audio_engine_override = audio_engine
    _fluidsynth_used.clear()
    meta, markdown = parse_frontmatter(markdown)
    blocks = list(split_blocks(markdown))
    refs = {"last_anchor": None, "variants": {}}
    for kind, lineno, _text, options in blocks:
        if kind == "music":
            try:
                variant = music_options(options)["variant"]
            except BlockError:
                variant = None
            if variant:
                group, label = variant
                refs["variants"][f"{group}/{label}"] = \
                    variant_anchor(group, label, lineno)
    body = []
    errors = []
    header = frontmatter_html(meta)
    if header:
        body.append(header)
    has_variants = False
    index = 0
    while index < len(blocks):
        kind, lineno, text, options = blocks[index]
        if kind == "music":
            try:
                variant = music_options(options)["variant"]
            except BlockError:
                variant = None
            if variant:
                group = variant[0]
                items = []
                while index < len(blocks):
                    k2, l2, t2, o2 = blocks[index]
                    if k2 != "music":
                        break
                    try:
                        v2 = music_options(o2)["variant"]
                    except BlockError:
                        break
                    if not v2 or v2[0] != group:
                        break
                    items.append((l2, t2, o2))
                    index += 1
                has_variants = True
                rendered, group_errors = variant_group_html(items)
                body.append(rendered)
                errors.extend(group_errors)
                first = items[0]
                refs["last_anchor"] = variant_anchor(
                    group,
                    music_options(first[2])["variant"][1],
                    first[0])
                continue
            try:
                body.append(block_html(text, lineno, options))
                refs["last_anchor"] = f"fm-{lineno}"
            except BlockError as exc:
                errors.append((lineno, str(exc)))
                body.append(
                    '<div class="factor-music-error">'
                    f"factor-music ブロック（{lineno}行目）の"
                    f"生成に失敗しました。\n{html.escape(str(exc))}"
                    "</div>")
        elif kind == "analysis":
            try:
                body.append(analysis_html(text, lineno, options))
            except BlockError as exc:
                errors.append((lineno, str(exc)))
                body.append(
                    '<div class="factor-music-error">'
                    f"factor-music ブロック（{lineno}行目）の"
                    f"生成に失敗しました。\n{html.escape(str(exc))}"
                    "</div>")
        elif kind == "check":
            try:
                body.append(check_html(text, lineno, options))
            except BlockError as exc:
                errors.append((lineno, str(exc)))
                body.append(
                    '<div class="factor-music-error">'
                    f"factor-music ブロック（{lineno}行目）の"
                    f"生成に失敗しました。\n{html.escape(str(exc))}"
                    "</div>")
        elif kind == "code":
            body.append("<pre><code>" + html.escape(text)
                        + "</code></pre>")
        else:
            body.append(prose_html(text, refs))
        index += 1
    if not title:
        title = meta.get("title", "")
    if not title:
        match = re.search(r"^#\s+(.*)$", markdown, re.MULTILINE)
        title = match.group(1).strip() if match else "factor-music"
    if _fluidsynth_used:
        names = ", ".join(sorted(set(_fluidsynth_used)))
        body.append(
            '<footer class="factor-music-meta"><p>'
            "音声レンダリング: FluidSynth + "
            f"{html.escape(names)} サウンドフォント"
            "（MS Basic / MuseScore General、MIT ライセンス）"
            "</p></footer>")
    document = (
        "<!DOCTYPE html>\n"
        '<html lang="ja">\n<head>\n<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, '
        'initial-scale=1">\n'
        f"<title>{html.escape(title)}</title>\n"
        f"<style>\n{CSS}</style>\n</head>\n<body>\n"
        + "\n".join(body)
        + (SCRIPT if has_variants else "")
        + "\n</body>\n</html>\n")
    return document, errors


def main(argv=None):
    parser = argparse.ArgumentParser(
        description="Markdown with factor-music blocks -> "
                    "self-contained HTML (staff image + ABC + DSL)")
    parser.add_argument("input", help="input Markdown file")
    parser.add_argument("-o", "--output",
                        help="output HTML (default: INPUT.html)")
    parser.add_argument("--title", default="",
                        help="document title (default: first heading)")
    parser.add_argument("--audio-engine", choices=AUDIO_ENGINES,
                        default=None,
                        help="auto (default): FluidSynth + "
                             "soundfont when available, else "
                             "the stdlib synth")
    parser.add_argument("--keep-going", action="store_true",
                        help="accepted; failing blocks never stop "
                             "the document")
    args = parser.parse_args(argv)

    source = Path(args.input)
    markdown = source.read_text(encoding="utf-8")
    document, errors = convert(markdown, title=args.title,
                               audio_engine=args.audio_engine)
    output = Path(args.output) if args.output else \
        source.with_suffix(".html")
    output.write_text(document, encoding="utf-8")
    for lineno, message in errors:
        print(f"{source}:{lineno}: factor-music block failed: "
              f"{message.splitlines()[0] if message else ''}",
              file=sys.stderr)
    print(f"wrote {output} "
          f"({len(errors)} failed block(s))", file=sys.stderr)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
