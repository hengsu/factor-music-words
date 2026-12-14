#!/usr/bin/env python3
"""Embed Factor notation DSL blocks in Markdown as engraved music.

Method C of the Markdown-music design: the source block is Factor
notation DSL (the canonical model), and generation embeds BOTH a
LilyPond-rendered staff image and the ABC text projection, with the
original DSL kept in a collapsible <details> element.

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
import html
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent

FACTOR_PRELUDE = """\
USING: arrays io kernel make music.notation music.notation.abc
       music.notation.lilypond music.notation.model
       music.notation.pitches sequences ;
IN: markdown-music-block
"""

ABC_MARKER = "<<<factor-music-abc>>>"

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


def run_factor_block(code):
    """Evaluate one DSL block; return (lilypond_text, abc_text)."""
    program = (FACTOR_PRELUDE + code.rstrip() + "\n"
               "dup score? [ \"block must leave a score\" throw ] unless\n"
               "dup >lilypond print\n"
               f'"{ABC_MARKER}" print\n'
               ">abc print\n")
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "block.factor"
        src.write_text(program, encoding="utf-8")
        proc = subprocess.run(
            [factor_bin(), f"-roots={REPO_ROOT}", str(src)],
            capture_output=True, text=True, timeout=300)
    if proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()
        raise BlockError(f"Factor failed:\n{detail[-2000:]}")
    parts = proc.stdout.split(ABC_MARKER + "\n", 1)
    if len(parts) != 2:
        raise BlockError("Factor output missing ABC marker "
                         "(block must not print)")
    return parts[0].strip(), parts[1].strip()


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


def block_html(code, lineno):
    """HTML for one factor-music block; raises BlockError."""
    lilypond_text, abc_text = run_factor_block(code)
    png = render_staff_png(lilypond_text)
    b64 = base64.b64encode(png).decode("ascii")
    return (
        '<figure class="factor-music">\n'
        f'<img alt="楽譜（{lineno}行目のブロック）" '
        f'src="data:image/png;base64,{b64}">\n'
        "<details><summary>ABC</summary>\n"
        f"<pre><code>{html.escape(abc_text)}</code></pre></details>\n"
        "<details><summary>Factor DSL（原本）</summary>\n"
        f"<pre><code>{html.escape(code.rstrip())}</code></pre>"
        "</details>\n</figure>")


# --- minimal Markdown subset -------------------------------------------

FENCE_RE = re.compile(r"^```(\S*)\s*$")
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
            yield ("prose", prose_start, "\n".join(prose))
        prose = []

    while i < len(lines):
        match = FENCE_RE.match(lines[i])
        if match:
            yield from flush()
            info = match.group(1)
            start = i + 1
            body = []
            i += 1
            while i < len(lines) and not FENCE_RE.match(lines[i]):
                body.append(lines[i])
                i += 1
            i += 1  # closing fence (or EOF: unterminated, still used)
            kind = "music" if info == "factor-music" else "code"
            yield (kind, start, "\n".join(body))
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
    for kind, lineno, text in split_blocks(markdown):
        if kind == "music":
            try:
                body.append(block_html(text, lineno))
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
