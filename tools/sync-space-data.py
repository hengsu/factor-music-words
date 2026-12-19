#!/usr/bin/env python3
"""Generate the composition-editor Space's shared music data from Factor.

The Factor vocabularies are the source of truth for the tuning
tables, just intervals, exact sonority patterns, develop penalty
coefficients, harmony finding severities, duration values, pitch
spelling constants, and the percussion instrument table. The Space (composition-editor/) used to
hand-copy them into client/src/music.ts; this script instead runs
Factor to dump the canonical values and writes them as TypeScript
to composition-editor/client/src/generated/musicData.ts, which
music.ts imports.

Usage:
    python3 tools/sync-space-data.py           # regenerate in place
    python3 tools/sync-space-data.py --check   # fail if drifted
    python3 tools/sync-space-data.py --stdout  # print, do not write

FACTOR_BIN overrides the Factor executable, as in run-tests.sh.
Regeneration is deterministic and idempotent: hash iteration
order in Factor is sorted away here, and ratios are emitted as
the shortest float that round-trips (the Space computes in
floats; exact rationals stay in the Factor model).
"""

import argparse
import difflib
import os
import subprocess
import sys
import tempfile
from fractions import Fraction
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUTPUT = ROOT / "composition-editor/client/src/generated/musicData.ts"

# The dump program: one tab-separated record per line.
#   tuning <name> <dstep> <dsemi> <num/den>
#   natural-semi <index> <semi>     letter <index> <letter>
#   duration <name> <num/den>       (fraction of a whole note)
#   just <num/den>                  (order preserved)
#   pattern <name> <num/den>...     penalty <name> <value>
#   severity <kind> <severity>      constant <name> <num/den>
#   percussion <name> <short> <position> <notehead> <gm|-> <lily|->
DUMP_PROGRAM = r"""
USING: arrays assocs io kernel locals math math.parser
       music.notation music.notation.analysis
       music.notation.develop music.notation.harmony
       music.notation.model music.notation.tuning
       sequences strings ;
IN: sync-space-data-dump

:: ratio>string ( ratio -- string )
    ratio numerator number>string "/" append
    ratio denominator number>string append ;

: emit ( seq -- ) "\t" join print ;

:: emit-tuning ( name -- )
    name tuning-by-name [| degree ratio |
        "tuning" name degree first number>string
        degree second number>string ratio ratio>string
        5 narray emit
    ] assoc-each ;

: emit-tunings ( -- ) tuning-names [ emit-tuning ] each ;

: emit-spelling ( -- )
    natural-semis [| semi index |
        "natural-semi" index number>string
        semi number>string 3 narray emit
    ] each-index
    letter-names [| letter index |
        "letter" index number>string letter 1string
        3 narray emit
    ] each-index ;

: emit-durations ( -- )
    duration-values [| name value |
        "duration" name value ratio>string 3 narray emit
    ] assoc-each ;

: emit-just ( -- )
    just-intervals [| ratio |
        "just" ratio ratio>string 2 narray emit
    ] each ;

: emit-patterns ( -- )
    exact-patterns [| name ratios |
        "pattern" name 2array
        ratios [ ratio>string ] map append emit
    ] assoc-each ;

: emit-penalty ( -- )
    develop-penalty-coefficients [| name value |
        "penalty" name value number>string 3 narray emit
    ] assoc-each ;

: emit-severities ( -- )
    harmony-finding-severities [| kind severity |
        "severity" kind severity 3 narray emit
    ] assoc-each ;

:: emit-percussion ( -- )
    percussion-instruments [| name entry |
        "percussion" name
        entry first
        entry second number>string
        entry third
        entry fourth [ number>string ] [ "-" ] if*
        entry 4 swap nth [ ] [ "-" ] if*
        7 narray emit
    ] assoc-each ;

:: emit-constant ( name ratio -- )
    "constant" name ratio ratio>string 3 narray emit ;

: emit-constants ( -- )
    "syntonic-comma" syntonic-comma emit-constant
    "quarter-tone-factor" quarter-tone-factor emit-constant
    "meantone-fifth" meantone-fifth emit-constant ;

: main ( -- )
    emit-tunings emit-spelling emit-durations emit-just
    emit-patterns emit-penalty emit-severities emit-constants
    emit-percussion ;

main
"""


def find_factor() -> str:
    env = os.environ.get("FACTOR_BIN")
    if env:
        return env
    known = Path.home() / "workspace/tools/factor/factor"
    if known.exists() and os.access(known, os.X_OK):
        return str(known)
    return "factor"


def dump() -> dict:
    with tempfile.NamedTemporaryFile(
        "w", suffix=".factor", delete=False
    ) as handle:
        handle.write(DUMP_PROGRAM)
        program = handle.name
    try:
        result = subprocess.run(
            [find_factor(), f"-roots={ROOT}", program],
            capture_output=True,
            text=True,
            timeout=300,
        )
    finally:
        os.unlink(program)
    if result.returncode != 0:
        sys.stderr.write(result.stdout)
        sys.stderr.write(result.stderr)
        raise SystemExit("sync-space-data: Factor dump failed")
    data = {
        "tunings": {},
        "natural_semis": {},
        "letters": {},
        "durations": {},
        "just": [],
        "patterns": {},
        "penalty": {},
        "severities": {},
        "constants": {},
        "percussion": [],
    }
    for line in result.stdout.splitlines():
        fields = line.split("\t")
        kind = fields[0]
        if kind == "tuning":
            _, name, dstep, dsemi, ratio = fields
            data["tunings"].setdefault(name, {})[
                f"{dstep},{dsemi}"
            ] = Fraction(ratio)
        elif kind == "natural-semi":
            data["natural_semis"][int(fields[1])] = int(fields[2])
        elif kind == "letter":
            data["letters"][int(fields[1])] = fields[2]
        elif kind == "duration":
            data["durations"][fields[1]] = Fraction(fields[2])
        elif kind == "just":
            data["just"].append(Fraction(fields[1]))
        elif kind == "pattern":
            data["patterns"][fields[1]] = [
                Fraction(r) for r in fields[2:]
            ]
        elif kind == "penalty":
            data["penalty"][fields[1]] = Fraction(fields[2])
        elif kind == "severity":
            data["severities"][fields[1]] = fields[2]
        elif kind == "constant":
            data["constants"][fields[1]] = Fraction(fields[2])
        elif kind == "percussion":
            _, name, short, position, notehead, gm, lily = fields
            data["percussion"].append({
                "name": name,
                "short": short,
                "position": int(position),
                "notehead": notehead,
                "gm": None if gm == "-" else int(gm),
                "lilypond": None if lily == "-" else lily,
            })
        elif line.strip():
            raise SystemExit(f"sync-space-data: bad dump line {line!r}")
    if not data["tunings"] or not data["just"] or not data["percussion"]:
        raise SystemExit("sync-space-data: dump came back empty")
    return data


def num(value) -> str:
    """Shortest round-tripping JS number literal for a Fraction/int."""
    if isinstance(value, Fraction):
        if value.denominator == 1:
            return str(value.numerator)
        return repr(value.numerator / value.denominator)
    return repr(value)


def render(data: dict) -> str:
    lines = [
        "// Generated by tools/sync-space-data.py from the Factor",
        "// vocabularies (the source of truth). Do not edit by hand:",
        "// change the Factor side and regenerate, or run",
        "// `python3 tools/sync-space-data.py --check` to see drift.",
        "// Ratios are floats here; exact rationals live in Factor.",
        "",
    ]
    semis = [data["natural_semis"][i] for i in sorted(data["natural_semis"])]
    lines.append(
        "export const NATURAL_SEMI: readonly number[] = ["
        + ", ".join(str(s) for s in semis)
        + "];"
    )
    letters = [data["letters"][i] for i in sorted(data["letters"])]
    lines.append(
        "export const LETTER_NAMES: readonly string[] = ["
        + ", ".join(f'"{c}"' for c in letters)
        + "];"
    )
    lines.append("")
    lines.append("// Duration letter values in quarter-note beats")
    lines.append("// (Factor duration-values are whole-note fractions).")
    lines.append("export const DURATION_BEATS: Record<string, number> = {")
    for name in sorted(data["durations"], key=lambda n: -data["durations"][n]):
        lines.append(f"  {name}: {num(data['durations'][name] * 4)},")
    lines.append("};")
    lines.append("")
    lines.append("// Tuning tables: degree \"dstep,dsemi\" (relative to the")
    lines.append("// tonic) to ratio within the octave.")
    lines.append(
        "export const TUNING_TABLES: Record<string, Record<string, number>> = {"
    )
    for name in sorted(data["tunings"]):
        lines.append(f'  "{name}": {{')
        table = data["tunings"][name]
        for degree in sorted(
            table, key=lambda d: tuple(int(x) for x in d.split(","))
        ):
            lines.append(f'    "{degree}": {num(table[degree])},')
        lines.append("  },")
    lines.append("};")
    lines.append("")
    lines.append(
        "export const JUST_RATIOS: readonly number[] = ["
        + ", ".join(num(r) for r in data["just"])
        + "];"
    )
    lines.append("")
    lines.append("export const EXACT_PATTERNS: Record<string, readonly number[]> = {")
    for name in sorted(data["patterns"]):
        ratios = ", ".join(num(r) for r in data["patterns"][name])
        lines.append(f'  "{name}": [{ratios}],')
    lines.append("};")
    lines.append("")
    for const_name, ts_name in [
        ("syntonic-comma", "SYNTONIC_COMMA"),
        ("quarter-tone-factor", "QUARTER_TONE_FACTOR"),
        ("meantone-fifth", "MEANTONE_FIFTH"),
    ]:
        lines.append(
            f"export const {ts_name} = {num(data['constants'][const_name])};"
        )
    lines.append("")
    lines.append("// Develop penalty weights (ji-mean-cents and mean-leap")
    lines.append("// carry weight 1).")
    lines.append("export const DEVELOP_PENALTY = {")
    for name in sorted(data["penalty"]):
        camel = name.split("-")[0] + "".join(
            part.capitalize() for part in name.split("-")[1:]
        )
        lines.append(f"  {camel}: {num(data['penalty'][name])},")
    lines.append("} as const;")
    lines.append("")
    lines.append(
        "export const HARMONY_FINDING_SEVERITIES: Record<"
        'string, "error" | "warning" | "info"> = {'
    )
    for kind in sorted(data["severities"]):
        lines.append(f'  "{kind}": "{data["severities"][kind]}",')
    lines.append("};")
    lines.append("")
    lines.append("// Percussion instruments (drum kit and orchestral in one")
    lines.append("// table): short authoring word, default staff position")
    lines.append("// (staff step, C4 = 28), default notehead, General MIDI")
    lines.append("// percussion key (channel 10, null = no GM sound), and")
    lines.append("// the LilyPond \\drummode word (null = none). Sorted by")
    lines.append("// GM key, then name; GM-less instruments last.")
    lines.append("export interface PercussionInstrumentData {")
    lines.append("  name: string;")
    lines.append("  short: string;")
    lines.append("  position: number;")
    lines.append("  notehead: string;")
    lines.append("  gm: number | null;")
    lines.append("  lilypond: string | null;")
    lines.append("}")
    lines.append("")
    lines.append(
        "export const PERCUSSION_INSTRUMENTS: readonly "
        "PercussionInstrumentData[] = ["
    )
    ordered = sorted(
        data["percussion"],
        key=lambda e: (e["gm"] is None, e["gm"] or 0, e["name"]),
    )
    for entry in ordered:
        gm = "null" if entry["gm"] is None else str(entry["gm"])
        lily = (
            "null" if entry["lilypond"] is None
            else f'"{entry["lilypond"]}"'
        )
        lines.append(
            f'  {{ name: "{entry["name"]}", short: "{entry["short"]}", '
            f'position: {entry["position"]}, '
            f'notehead: "{entry["notehead"]}", gm: {gm}, '
            f"lilypond: {lily} }},"
        )
    lines.append("];")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--check", action="store_true",
                       help="fail if the generated file has drifted")
    group.add_argument("--stdout", action="store_true",
                       help="print the generated file, do not write")
    args = parser.parse_args()

    content = render(dump())
    if args.stdout:
        sys.stdout.write(content)
        return 0
    if args.check:
        current = OUTPUT.read_text() if OUTPUT.exists() else ""
        if current == content:
            print("ok   space data sync (no drift)")
            return 0
        print("FAIL space data sync (drifted; regenerate with "
              "tools/sync-space-data.py)", file=sys.stderr)
        diff = difflib.unified_diff(
            current.splitlines(), content.splitlines(),
            fromfile=str(OUTPUT), tofile="generated", lineterm="",
        )
        for line in list(diff)[:40]:
            print(line, file=sys.stderr)
        return 1
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    OUTPUT.write_text(content)
    print(f"wrote {OUTPUT.relative_to(ROOT)} ({len(content)} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
