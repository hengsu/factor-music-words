# MusicXML corpus hardening (2026-12-15)

Real-file corpus used to harden `music.notation.from-musicxml`
(input) and `music.notation.musicxml` (re-export). The corpus
files themselves are not committed; this manifest records the
sources so the run can be reproduced. Harness:
`tools/musicxml-corpus-check.factor` — for each file it imports,
validates, re-exports, re-imports, and compares sounding,
spelling multiset and mark-kind multiset, one TSV line per file.

## Corpus

| source | selection | files | bytes | license |
|---|---|---:|---:|---|
| LilyPond unofficial MusicXML test suite (`input/regression/musicxml`, lilypond/lilypond `c6db2df`) | all | 165 | — | test-suite files; reference data only, not redistributed here |
| W3C MusicXML examples (`docs/src/data/examples`, w3c/musicxml `061b454`) | all `.musicxml` | 13 | — | W3C Community Group repository; reference data only |
| OpenScore Lieder (OpenScore/Lieder `38c5db5`) | 40 evenly spaced of 752 `.mxl` (vocal + piano, MuseScore exports) | 40 | 429,208 | CC0 1.0 |
| OpenScore Orchestra / Hauptstimme (MarkGotham/Hauptstimme `9309b15`) | 26 of 96 non-melody orchestral `.mxl`, stratified by composer (Bach 8, Beethoven 9, Brahms 4, Beach/Boulanger/Bruckner/Haydn/Schubert 1 each) | 26 | 6,369,238 | scores CC0 1.0 |

Test-suite + W3C files together: 178 files, 1,310,170 bytes.
Total: 244 files. PDMX (250k MuseScore files) was considered
and rejected: too large, per-file provenance unclear.

Note: the first (baseline) run extracted the `.mxl` files to
plain XML first, because the importer could not read `.mxl`;
direct `.mxl` import failed for all 66 sampled MuseScore
files. The after run reads the `.mxl` files directly. The
sample lists were recreated after a `/tmp` loss mid-task, so
the Lieder/Hauptstimme samples are the same selection method
and quotas but may not be file-identical to the baseline run.

## Results

Import + re-export + re-import all succeeding:

| corpus | before | after |
|---|---:|---:|
| test suite + W3C | 161/178 (import fail 7, export fail 10) | 178/178 |
| Lieder sample | 23/40 (2, 15) | 40/40 |
| Orchestra sample | 18/26 (5, 3) | 26/26 |
| total | 202/244 (82.8%) | 244/244 |

Round-trip mismatches among the 244 after files: sounding
differs in 16, spelling multiset in 2 (both test-suite edge
files: extreme durations, invalid ottava size), mark-kind
multiset in 52 (mostly small count differences: split-duration
tie marks, spacer padding, chord/grace mark placement).
Validation issues on imported scores are dominated by
`bar-duration` (intentionally incomplete test fragments,
pickup/final bars), `unbalanced-span` and tie issues in
MuseScore exports, and `cents-deviation` warnings from
re-derived ratios — source properties, not import crashes.

## Fixes the corpus forced

- `.mxl` compressed MusicXML input (zip central directory,
  stored/deflate via `compression.inflate`,
  `META-INF/container.xml` rootfile).
- Repeat scanning: `and` does not short-circuit, so ending
  scans read past the last measure; `type="discontinue"`
  endings and empty ending numbers now read.
- Key signatures beyond ±7 fifths (double-sharp/flat
  signatures) in importer, exporter and ABC.
- French/tab/percussion/none clefs export; C5 imports as
  baritone.
- A spelling outside the triadic table no longer throws:
  natural degree ratio × (25/24)^alter.
- A voice absent from a measure, or stopping short of a
  meter-full measure, is padded with a spacer rest, so bar
  totals, repeat ranges and segment alignment hold across
  voices; meter-change onsets use the largest cumulative
  duration per bar index, so a sparse voice cannot move a
  meter change.
- Exporter: padding-segment slot order (unequal voice bar
  counts crashed), nonstandard durations split into tied
  standard pieces (rests in sequence), type table extended
  to 1024th, nonstandard grace type falls back to quarter.

Regression fixtures are small synthetic cases in
`music/notation/from-musicxml/from-musicxml-tests.factor`
(incl. the synthetic 629-byte `.mxl`, stored as base64
text in `corpus-fixture.mxl.b64` because the snapshot
push rejects non-UTF-8 files, and decoded to a temp
file by the test) and
`music/notation/musicxml/musicxml-tests.factor`.
