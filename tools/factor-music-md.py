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
MIDI projection uses), rendered as a decaying harmonic tone in
WAV by the standard library and encoded to MP3 with ffmpeg when
available; without ffmpeg the WAV is embedded as-is (still
playable in Safari, just larger).  Fence options:
``factor-music tempo=60`` sets quarter-note beats per minute
(default 72), ``audio=off`` suppresses the player;
``factor-music-analysis tunings=triadic,septimal`` restricts the
tables compared (default all four).

Usage:
    python3 tools/factor-music-md.py INPUT.md [-o OUTPUT.html]
                                     [--title TITLE] [--keep-going]

A fenced block whose info string is ``factor-music`` contains Factor
code that must leave exactly one score (music.notation.model score)
on the stack and must not print.  The code runs with these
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
import shutil
import subprocess
import struct
import sys
import tempfile
import wave
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

FACTOR_PRELUDE = """\
USING: accessors arrays io kernel make math music.notation
       music.notation.abc music.notation.analysis
       music.notation.lilypond music.notation.midi
       music.notation.model music.notation.pitches
       music.notation.tuning parser sequences vocabs words ;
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

:: md-analysis. ( score names -- )
    names [| name | score name analyze-tuning :> a
        name write "\t" write
        a sonorities>> length number>string write "\t" write
        a exact-triads>> number>string write "/" write
        a triads>> number>string write "\t" write
        a exact-sevenths>> number>string write "/" write
        a sevenths>> number>string write "\t" write
        a mean-deviation>> >float number>string write "\t" write
        a max-deviation>> >float number>string print ] each ;
"""

ABC_MARKER = "<<<factor-music-abc>>>"
EVENTS_MARKER = "<<<factor-music-events>>>"
DEFAULT_TEMPO = 72.0
DEFAULT_TUNINGS = ("triadic", "fifth-chain", "septimal", "meantone")

LILYPOND_TEMPLATE = """\
\\version "2.24.4"
\\paper { indent = 0\\mm line-width = 170\\mm }
\\score {
%s
\\layout { }
}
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
table.factor-music-analysis { border-collapse: collapse;
  margin: 1em auto; font-size: 0.9em; }
table.factor-music-analysis th, table.factor-music-analysis td {
  border: 1px solid #ccc; padding: 0.25em 0.7em; text-align: right; }
table.factor-music-analysis th:first-child,
table.factor-music-analysis td:first-child { text-align: left; }
blockquote { border-left: 3px solid #ccc; margin-left: 0;
             padding-left: 1em; color: #444; }
@media print { body { max-width: none; margin: 0; }
               details { display: none; } }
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


def run_factor_block(code):
    """Evaluate one DSL block.

    Return (lilypond_text, abc_text, events) where events is a
    list of (onset_beats, frequency_hz, beats, velocity, program)
    from the MIDI performance layer (dynamics, ornaments,
    fermata/breath timing, swing and string-technique program
    applied), frequencies at the score's exact ratios anchored
    so A4 sounds at the score reference (default 440 Hz).
    """
    program = (FACTOR_PRELUDE + code.rstrip() + "\n"
               'dup score? [ "block must leave a score" throw ] unless\n'
               "dup >lilypond print\n"
               f'"{ABC_MARKER}" print\n'
               "dup >abc print\n"
               f'"{EVENTS_MARKER}" print\n'
               "md-events.\n")
    out = _run_factor(program)
    head, sep, rest = out.partition(ABC_MARKER + "\n")
    abc, sep2, events_text = rest.partition(EVENTS_MARKER + "\n")
    if not sep or not sep2:
        raise BlockError("Factor output missing markers "
                         "(block must not print)")
    events = []
    for line in events_text.splitlines():
        if line.strip():
            fields = line.split()
            onset, freq, beats = fields[:3]
            velocity = int(fields[3]) if len(fields) > 3 else 80
            program = int(fields[4]) if len(fields) > 4 else 0
            events.append((float(onset), float(freq), float(beats),
                           velocity, program))
    return head.strip(), abc.strip(), events


def run_analysis_block(code, tunings=DEFAULT_TUNINGS):
    """Evaluate a score block; return one dict per tuning table."""
    names = " ".join(f'"{name}"' for name in tunings)
    program = (FACTOR_PRELUDE + code.rstrip() + "\n"
               'dup score? [ "block must leave a score" throw ] unless\n'
               f"{{ {names} }} md-analysis.\n")
    rows = []
    for line in _run_factor(program).splitlines():
        # A block may load an example file that prints its own
        # verdicts; only TSV rows for requested tables count.
        if "\t" not in line or \
                line.split("\t")[0] not in tunings:
            continue
        name, sonorities, triads, sevenths, mean, worst = \
            line.split("\t")
        rows.append({
            "name": name, "sonorities": int(sonorities),
            "triads": triads, "sevenths": sevenths,
            "mean": float(mean), "max": float(worst)})
    if len(rows) != len(tunings):
        raise BlockError("analysis output incomplete "
                         "(block must not print)")
    return rows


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


def encode_audio(events, tempo=DEFAULT_TEMPO):
    """Events -> (bytes, mime).  MP3 via ffmpeg, else WAV."""
    wav_bytes = synthesize_wav(events, tempo)
    ffmpeg = shutil.which("ffmpeg")
    if not ffmpeg:
        return wav_bytes, "audio/wav"
    proc = subprocess.run(
        [ffmpeg, "-v", "error", "-f", "wav", "-i", "pipe:0",
         "-codec:a", "libmp3lame", "-b:a", "64k", "-f", "mp3",
         "pipe:1"],
        input=wav_bytes, capture_output=True, timeout=300)
    if proc.returncode != 0 or not proc.stdout:
        return wav_bytes, "audio/wav"
    return proc.stdout, "audio/mpeg"


def render_staff_png(lilypond_text):
    """LilyPond text -> cropped PNG bytes."""
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "staff.ly"
        src.write_text(LILYPOND_TEMPLATE % lilypond_text,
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
    parts = info.split()
    if not parts:
        return "code", {}
    options = {}
    for part in parts[1:]:
        if "=" in part:
            key, value = part.split("=", 1)
            options[key] = value
    return parts[0], options


def block_html(code, lineno, options=None):
    """HTML for one factor-music block; raises BlockError."""
    options = options or {}
    lilypond_text, abc_text, events = run_factor_block(code)
    png = render_staff_png(lilypond_text)
    b64 = base64.b64encode(png).decode("ascii")
    audio = ""
    if options.get("audio", "on") != "off" and events:
        tempo = float(options.get("tempo", DEFAULT_TEMPO))
        data, mime = encode_audio(events, tempo)
        audio_b64 = base64.b64encode(data).decode("ascii")
        audio = (f'<audio controls preload="metadata" '
                 f'src="data:{mime};base64,{audio_b64}"></audio>\n')
    return (
        '<figure class="factor-music">\n'
        f'<img alt="楽譜（{lineno}行目のブロック）" '
        f'src="data:image/png;base64,{b64}">\n'
        + audio +
        "<details><summary>ABC</summary>\n"
        f"<pre><code>{html.escape(abc_text)}</code></pre></details>\n"
        "<details><summary>Factor DSL（原本）</summary>\n"
        f"<pre><code>{html.escape(code.rstrip())}</code></pre>"
        "</details>\n</figure>")


def analysis_html(code, lineno, options=None):
    """HTML table + verdict for one factor-music-analysis block."""
    options = options or {}
    tunings = tuple(options.get(
        "tunings", ",".join(DEFAULT_TUNINGS)).split(","))
    rows = run_analysis_block(code, tunings)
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
        '<figure class="factor-music">\n'
        '<table class="factor-music-analysis">\n'
        "<tr><th>調律表</th><th>同時音</th><th>三和音 完全/全体</th>"
        "<th>七の和音 完全/全体</th><th>平均偏差（セント）</th>"
        "<th>最大偏差（セント）</th></tr>\n"
        + body + "\n</table>\n"
        f"<figcaption>{html.escape(verdict)}</figcaption>\n"
        "<details><summary>Factor DSL（原本）</summary>\n"
        f"<pre><code>{html.escape(code.rstrip())}</code></pre>"
        "</details>\n</figure>")


# --- minimal Markdown subset -------------------------------------------

FENCE_RE = re.compile(r"^```(.*?)\s*$")
HEADING_RE = re.compile(r"^(#{1,6})\s+(.*)$")
UL_RE = re.compile(r"^[-*]\s+(.*)$")
OL_RE = re.compile(r"^\d+[.)]\s+(.*)$")


def inline(text):
    text = html.escape(text)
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
                    "factor-music-analysis": "analysis"}.get(
                        info, "code")
            yield (kind, start, "\n".join(body), options)
        else:
            if not prose:
                prose_start = i + 1
            prose.append(lines[i])
            i += 1
    yield from flush()


def prose_html(text):
    out = []
    paragraph = []
    list_items = []
    list_tag = None

    def flush_paragraph():
        if paragraph:
            out.append("<p>" + inline(" ".join(paragraph)) + "</p>")
            paragraph.clear()

    def flush_list():
        nonlocal list_tag
        if list_items:
            items = "".join(f"<li>{inline(item)}</li>"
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
            out.append(f"<h{level}>{inline(heading.group(2))}"
                       f"</h{level}>")
        elif stripped in ("---", "***", "___"):
            flush_paragraph()
            flush_list()
            out.append("<hr>")
        elif stripped.startswith(">"):
            flush_paragraph()
            flush_list()
            out.append("<blockquote><p>"
                       + inline(stripped.lstrip("> ")) + "</p>"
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


def convert(markdown, title=""):
    """Markdown -> (html_document, errors).

    errors is a list of (lineno, message) for failed music blocks;
    the document is still produced, with the error shown in place.
    """
    body = []
    errors = []
    for kind, lineno, text, options in split_blocks(markdown):
        if kind in ("music", "analysis"):
            try:
                render = block_html if kind == "music" \
                    else analysis_html
                body.append(render(text, lineno, options))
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
            body.append(prose_html(text))
    if not title:
        match = re.search(r"^#\s+(.*)$", markdown, re.MULTILINE)
        title = match.group(1).strip() if match else "factor-music"
    document = (
        "<!DOCTYPE html>\n"
        '<html lang="ja">\n<head>\n<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width, '
        'initial-scale=1">\n'
        f"<title>{html.escape(title)}</title>\n"
        f"<style>\n{CSS}</style>\n</head>\n<body>\n"
        + "\n".join(body)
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
    parser.add_argument("--keep-going", action="store_true",
                        help="accepted; failing blocks never stop "
                             "the document")
    args = parser.parse_args(argv)

    source = Path(args.input)
    markdown = source.read_text(encoding="utf-8")
    document, errors = convert(markdown, title=args.title)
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
