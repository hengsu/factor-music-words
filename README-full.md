# Factor Music Words

Book and manual PDFs are downloadable from the
[GitHub releases](https://github.com/hengsu/factor-music-words/releases):
[manual-v1.8](https://github.com/hengsu/factor-music-words/releases/tag/manual-v1.8)
(`manual.pdf`, source [docs/manual/](docs/manual/contents.md)),
[intro-book-v1.2](https://github.com/hengsu/factor-music-words/releases/tag/intro-book-v1.2)
(`intro-book.pdf`, source [docs/intro-book/](docs/intro-book/preface.md)),
[proof-companion-v1.0](https://github.com/hengsu/factor-music-words/releases/tag/proof-companion-v1.0)
(`proof-companion.pdf`, source
[docs/proof-companion/](docs/proof-companion/preface.md)).

A small combinator library for composing music in [Factor](https://factorcode.org):
a core phrase vocabulary, a library of formatters for fixed musical
forms (canon, rondo, ternary, ...), and worked examples. It explores, in a concatenative language, the
approach of Haskell combinator libraries such as `diagrams` and the
"composing contracts" style: a piece of music is *composed* from phrases
with musically meaningful combinators, instead of being written out as a
flat list of raw events.

Factor is unusually well suited to this: juxtaposition of words *is*
composition, quotations are first-class, and combinators (`map`, `bi`,
`curry`, ...) are the native idiom.

## Project status

The project has three layers, each with its limits documented where
they are hit:

1. **Factor vocabularies** (`music` and its companions, on `main`):
   phrase/event models, fixed-form formatters, automatic
   factorization, input layers for MIDI, MusicXML, ABC and
   SCORE/PMX, and a notation DSL (`music.notation`) that authors
   scores and projects them to LilyPond text and sounding events,
   plus constraint-based voice-leading generation
   (`music.clp-voice` over a finite-domain solver, `factor.clp`).
   The Turkish March example's 1,614 events match the source score
   exactly; the notation demos compile to PDF with LilyPond 2.24.
2. **Lean bridge** (`factor/lean`, on `main`): translates a subset
   of Factor words to Lean 4 and verifies them — type checking (L0),
   stated laws proved when `#print axioms` shows no `sorryAx` (L1:
   all 7 music laws proved, including the `totalDur`/`up`
   invariance law via an attached tactic), and differential tests
   against the Factor originals (L2), with each case naming the
   laws it instantiates (`law-case-coverage.` prints the
   law-to-case table; all 22 laws covered, 40 cases). A rest's pitch `f` is typed
   as `pitch : Option Rat` (`none` for a rest) since 2026-12-24,
   so `music.forms` verifies as a whole with its `music`
   dependency: 22 laws proved, none unproved, 40 differential
   cases passed. Out of scope by design: generic words/methods,
   IO, FFI and continuations (structural recursion over lists and
   naturals is supported).
3. **JavaScript experiment** (branch `factor-js`): a dependency-free
   interpreter for a Factor subset (exact BigInt rationals, `::`
   locals) that loads the real `.factor` sources in the browser.
   All 13 `music` words and all of `music.forms` run; the Turkish
   March produces the same 1,614 events as the Factor original, in
   the same order, and `js/index.html` plays it with WebAudio.
   It is a subset — roughly 80 primitive words, no tuples,
   hashtables, generics or FFI — and the MIDI/MusicXML/ABC/SCOR
   input layers are not ported to it.

## Layout

```
music/music.factor          the core vocabulary (IN: music)
music/music-tests.factor    unit tests for the core words
music/music-docs.factor     help documentation for the core words
music/forms/forms.factor    formatters for fixed forms (IN: music.forms)
music/forms/forms-tests.factor   unit tests for the formatters
music/forms/forms-docs.factor    help documentation for the formatters
music/optimize/optimize.factor   automatic factorization (IN: music.optimize)
music/optimize/optimize-tests.factor   unit tests for the optimizer
music/optimize/optimize-docs.factor  help documentation for the optimizer
music/midi/midi.factor      MIDI file input (IN: music.midi)
music/midi/midi-tests.factor   unit tests for the MIDI converter
music/midi/midi-docs.factor    help documentation for the MIDI converter
music/musicxml/musicxml.factor   MusicXML file input (IN: music.musicxml)
music/musicxml/musicxml-tests.factor   unit tests for the MusicXML converter
music/musicxml/musicxml-docs.factor    help documentation for the MusicXML converter
music/abc/abc.factor        ABC notation input (IN: music.abc)
music/abc/abc-tests.factor   unit tests for the ABC converter
music/abc/abc-docs.factor    help documentation for the ABC converter
music/scor/scor.factor      SCORE (PMX) input (IN: music.scor)
music/scor/scor-tests.factor   unit tests for the PMX converter
music/scor/scor-docs.factor    help documentation for the PMX converter
music/notation/model/        score model, interval algebra (IN: music.notation.model)
music/notation/tuning/       tuning tables, tonic context (IN: music.notation.tuning)
music/notation/pitches/      315 generated pitch words (IN: music.notation.pitches)
music/notation/microtonal/   252 generated quarter-tone pitch words (IN: music.notation.microtonal)
music/notation/notation.factor  authoring DSL (IN: music.notation)
music/notation/lilypond/     LilyPond text projection (IN: music.notation.lilypond)
music/notation/sounding/     sounding-event projection (IN: music.notation.sounding)
music/notation/forms/        notation-level formatters (IN: music.notation.forms)
music/notation/musicxml/     MusicXML text projection (IN: music.notation.musicxml)
music/notation/midi/         MIDI export with JI pitch bend (IN: music.notation.midi)
music/notation/from-events/  event bars back to notation (IN: music.notation.from-events)
music/notation/from-musicxml/ MusicXML back to notation model (IN: music.notation.from-musicxml)
music/notation/abc/          ABC text projection (IN: music.notation.abc)
music/notation/emit/         score back to Factor DSL program (IN: music.notation.emit)
music/notation/analysis/     sonority/comma analysis (IN: music.notation.analysis)
music/notation/parts/        part extraction (IN: music.notation.parts)
music/notation/develop/      motive development candidates (IN: music.notation.develop)
music/notation/nonchord/     non-chord-tone motion classes (IN: music.notation.nonchord)
music/notation/harmony/      voice-leading / JI checking (IN: music.notation.harmony)
music/notation/accompaniment/ accompaniment/texture generation (IN: music.notation.accompaniment)
music/notation/form-plan/   form skeletons, hypermeter, phrase expansion (IN: music.notation.form-plan)
music/notation/roman/       Roman-numeral analysis (IN: music.notation.roman)
music/notation/schema/      galant schemata (IN: music.notation.schema)
music/notation/modulation/  enharmonic modulation cost (IN: music.notation.modulation)
music/clp-voice/             CLP voice-leading generation (IN: music.clp-voice)
music/clp-orchestra/         CLP orchestration assignment (IN: music.clp-orchestra)
TUNING-ANALYSIS.md       tuning tables and comma analysis of the four pieces
NOTATION-DESIGN.md       design notes for the notation DSL
CORRESPONDENCE.md        projection correspondence/loss table (generated)
lean/NotationAlgebra.lean  interval-algebra laws proved in Lean 4 (core only)
lean/TuningTable.lean      tuning tables as a section, proved in Lean 4
lean/CompositionAlgebra.lean  accompaniment/form/roman algebra, proved in Lean 4
factor/lean/lean.factor     Factor-to-Lean translator (IN: factor.lean)
factor/lean/lean-tests.factor   unit tests for the translator
factor/lean/lean-docs.factor    help documentation for the translator
LEAN-BRIDGE-DESIGN.md       design notes for the Lean translator/verifier
factor/journal/             definition journal, continuous verification, replay, gate, status
factor/journal/TODO.md      journal known limits and their disposition
factor/clp/                  finite-domain constraint solver, CLP(FD) core (IN: factor.clp)
factor/logic-demo/           extra/logic prototype: parallels, vocab dependents (IN: factor.logic-demo)
factor/caps/                 needs/fails annotations and checker (IN: factor.caps)
factor/caps/leaves/          standard-library leaf annotations (IN: factor.caps.leaves)
factor/caps/project/         generated declarations for all main vocabularies (IN: factor.caps.project)
factor/prop/                 property testing with shrinking (IN: factor.prop)
factor/prop/mutate/          mutation testing on shadow copies (IN: factor.prop.mutate)
docs/proof-companion/       book: Factor mechanical proof companion (Japanese)
docs/intro-book/            book: Factor introductory book (Japanese)
examples/demo.factor        a minimal end-to-end demo (phrase model)
examples/demo.mp3           audio rendered from the demo
examples/turkish-march.factor   Mozart's Rondo alla Turca, full piece (event model)
examples/turkish-march.mp3      audio rendered from the program (2:17)
examples/canon-demo.factor  Frere Jacques as a four-voice round (music.forms)
examples/canon-demo.mp3     audio rendered from the canon demo
examples/rondo-demo.factor  a five-part rondo, ABACA (music.forms)
examples/rondo-demo.mp3     audio rendered from the rondo demo
examples/notation-demo.factor  notation DSL demo (LilyPond + sounding)
examples/notation-canon-demo.factor  Frere Jacques round at notation level
examples/renotation-demo.factor  retrograde/inversion/augmentation, LilyPond file out
examples/musicxml-roundtrip-demo.factor  MusicXML export/event-import round-trip check
examples/musicxml-import-demo.factor    MusicXML notation import round-trip check
examples/abc-roundtrip-demo.factor       ABC export/import round-trip check
examples/emit-demo.factor        score-to-program emission, Turkish March sizes
examples/emit-factored-demo.factor  shared-definition emission, size table
examples/midi-export-demo.factor  Turkish March as just-intonation MIDI
examples/turkish-march-notation.factor  Turkish March first phrase, authored notation
examples/turkish-march-full-notation.factor  full Turkish March converted to notation, verified
examples/bach-invention1-notation.factor  Bach Invention No. 1 (BWV 772) converted, verified
examples/bach-chorale-notation.factor  Bach chorale BWV 244, SATB + lyrics, verified
examples/dvorak-quartet-notation.factor  Dvorak Op. 96 quartet excerpt, verified
examples/mozart-kv488-notation.factor  Mozart KV 488 orchestral excerpt, verified
examples/schubert-heidenroeslein-notation.factor  Schubert Heidenroeslein D.257 complete song, verified
examples/mendelssohn-gondellied-notation.factor  Mendelssohn Op. 19 No. 6 complete, verified
examples/ornament-tempo-demo.factor  ornament realization + tempo map verdicts
examples/tuning-analysis.factor  tuning tables + comma analysis report generator
examples/lyrics-transposing-demo.factor  two lyric verses + B-flat clarinet, MATCH verdicts
examples/part-extraction-demo.factor  soprano/alto/clarinet/flute parts, MATCH verdicts
examples/ensemble-group-demo.factor  nested ensemble grouping, MATCH verdicts
examples/notation-elements-demo.factor  section label, rehearsal marks, parenthesized accidental, noteheads
tools/factor-music-md.py  Markdown + factor-music blocks -> HTML (staff image + audio + ABC + DSL)
tools/correspondence.py  structured data + generator for CORRESPONDENCE.md
tools/test_factor_music_md.py  tests for the Markdown music preprocessor
examples/arietta.md       Beethoven Op.111 Arietta opening embedded in prose
examples/tuning-embedding.md  tuning-analysis block embedded in prose
examples/tuning-listening.md  five pieces x four tuning tables, listening comparison
examples/composition-notebook.md revision loop: motive variants compared
examples/motive-development.md generated development candidates compared
examples/harmony-check.md    flawed progression vs corrected, check tables
examples/accompaniment.md    one harmonic skeleton in eight textures, compared
examples/form-plan.md        one motive as ternary, rondo and sonata, compared
examples/roman-demo.factor   Roman-numeral readings and round trips
examples/roman.md            night piece, chorale and I-V-vi-IV read as numerals
examples/nonchord.md         non-chord-tone motion classes, roman residue, findings
examples/augmented-sixth.md  augmented-sixth / common-tone chords, JI cents vs V7
examples/galant-schema.md    galant schema chains, form fill, JI deviation by tuning
examples/modulation.md       enharmonic reinterpretation roads, comma cost by tuning
examples/hypermeter.md       hypermeter, elision 4=1 and repetition in form-plan
examples/doubling-tendency.md doubling rules, tendency catalog, fusion severity
js/factor.js                (branch factor-js) subset interpreter in JavaScript
js/index.html               (branch factor-js) self-contained browser demo page
js/README.md                (branch factor-js) plan and status of the JS experiment
```

## The phrase model (`music` vocabulary)

A note is `{ pitch-ratio duration-in-beats }`: the duration is an
exact rational, and the pitch is an exact rational ratio — or `f`
for a rest (see `music.forms` below).
Pitches are frequency ratios (just intonation), so no 12-tone grid is
assumed: `1` is the tonic, `9/8` a whole tone, `5/4` a just major third,
`3/2` a perfect fifth, `2` an octave. A phrase is an array of notes.

| Word | Stack effect | Meaning |
| --- | --- | --- |
| `note` | `( ratio dur -- note )` | build a note |
| `pitch` / `dur` | `( note -- ratio )` / `( note -- dur )` | accessors |
| `seq` | `( phrase phrase -- phrase' )` | play two phrases one after another |
| `par` | `( phrase phrase -- voices )` | overlay two phrases as voices |
| `up` | `( phrase ratio -- phrase' )` | transpose a phrase by a ratio |
| `augment` | `( phrase factor -- phrase' )` | scale all durations by a factor |
| `retro` | `( phrase -- phrase' )` | retrograde (play backwards) |
| `total-dur` | `( phrase -- dur )` | total length in beats |
| `freqs` | `( phrase base -- freqs )` | absolute frequencies for a base (e.g. A=440) |

(`transpose-note` and `stretch-note` are the per-note helpers behind
`up` and `augment`.)

The demo builds a four-note motif (`1, 9/8, 5/4, 3/2`), sequences it with
itself transposed up a fifth, and finishes with the retrograde — ten
beats in all.

## Formatters (`music.forms` vocabulary)

A formatter is a higher-order combinator: give it thematic material
and it assembles a complete piece in a classical fixed form. The
phrase model gains rests — a note whose pitch is `f` — so voices can
enter late. All the formatters, including the words that touch
rests (`canon`, `rest-note`, `rest-note?`, `delay-by`), live in
`music.forms`, which carries Lean bridge declarations, laws and
differential cases and verifies as a whole (22 laws proved and
40 cases passed including its `music` dependency; see
`docs/proof-companion/`, chapter 7). (The rest-touching words
were split into `music.forms.rest` on 2026-12-20, when a rest's
pitch `f` could not be typed in the Lean `Note` model, and
merged back on 2026-12-24 after the model gained
`pitch : Option Rat`.)

| Word | Stack effect | Form |
| --- | --- | --- |
| `canon` | `( phrase delay interval n -- voices )` | strict imitation: voice *k* is the phrase transposed by *interval^k* and delayed by *k·delay* beats. Interval `1` is a round; `3/2` a canon at the fifth |
| `rondo` | `( refrain episodes -- phrase )` | the refrain returns after every episode: episodes `{ B C }` give ABACA, `{ B C B }` give ABACABA (sonata rondo) |
| `ternary` | `( a b -- phrase )` | ABA (da capo) |
| `binary` | `( a b -- phrase )` | AABB, each section repeated |
| `variations` | `( theme quots -- phrase )` | the theme, then the theme transformed by each quotation in turn |
| `ostinato` | `( bass melody -- voices )` | a ground bass (passacaglia/chaconne) repeated to cover the melody |
| `steps` | `( phrase step n -- phrase )` | a melodic sequence: the phrase repeated, transposed by *step^k* |
| `rep` | `( phrase n -- phrase )` | a phrase repeated *n* times |
| `rest-note` / `delay-by` | `( dur -- note )` / `( phrase beats -- phrase )` | rests and delayed entries |

The canon demo builds *Frère Jacques* from its four lines (each
stated twice with `rep`, joined with `seq`) and turns it into a
four-voice round with a single `canon` call. The rondo demo makes
its episodes from the refrain itself — B is the refrain backwards
(`retro`), C is the refrain up a fifth — and lets `rondo` interleave
them into ABACA.

## Automatic optimization (`music.optimize` vocabulary)

Repeated material should be stated once and referenced afterwards —
and that refactoring can itself be a word.

| Word | Stack effect | Meaning |
| --- | --- | --- |
| `factor-phrase` | `( phrase n -- table indices )` | split a phrase into segments of *n* notes; return the distinct segments and the segment index at each position (a compressed form) |
| `expand-phrase` | `( table indices -- phrase )` | the exact inverse of `factor-phrase` |
| `emit-optimized` | `( voices names bar-ticks pickup -- )` | print a complete factored program for an event-model score: distinct bars become `bar-N` words, 8-bar phrases are built with `narray`, repeated phrases are shared |

`emit-optimized` automates the optimization first done by hand for
the Turkish March below. Run on that score (256 bar instances), it
emits a 17,296-byte program — against 30,630 bytes unfactored and
18,629 for the hand-optimized version — whose event output is
byte-identical to the original's (1,614 events).

## MIDI input (`music.midi` vocabulary)

A conversion layer on top of Factor's bundled `midi` vocabulary,
which parses Standard MIDI Files. These words turn its delta-timed
events into the array models used here:

| Word | Stack effect | Meaning |
|---|---|---|
| `track>notes` | `( track -- notes )` | one track → `{ start midi dur }` events with absolute ticks, sorted by start (note-on with velocity 0 counts as note-off; overlapping notes of one pitch pair up FIFO) |
| `midi>voices` | `( midi -- voices )` | every track of a parsed file → one note array per track |
| `midi>division` | `( midi -- division )` | the file's ticks per quarter note |
| `file>voices` | `( path -- voices )` | read a MIDI file → voices of absolute-tick notes |
| `events>bars` | `( notes bar-ticks pickup -- bars )` | group absolute-tick notes into bars (bar 0 is the pickup bar); starts become bar-relative, silent bars stay empty |
| `file>score` | `( path bar-ticks pickup -- voices )` | read a MIDI file → voices of bars, ready for `emit-optimized` |

The whole pipeline — MIDI file → `file>score` → `emit-optimized` →
factored program — was verified on the Turkish March: the emitted
program's event output is byte-identical to the golden output
(1,614 events).

## MusicXML input (`music.musicxml` vocabulary)

Reads score-partwise MusicXML documents, on top of Factor's bundled
`xml` vocabulary, into the same event model:

| Word | Stack effect | Meaning |
|---|---|---|
| `musicxml>score` | `( string -- voices )` | parse a MusicXML document from a string → voices of bars |
| `musicxml-file>score` | `( path -- voices )` | read a MusicXML file → voices of bars |

Pitches are built from step, alter and octave; rests, `<chord>`
notes, `<backup>` and `<forward>` (multiple voices in a part) are
handled; tied notes are merged into single events; grace notes are
skipped; the file's `<divisions>` are scaled to 384 ticks per
quarter note. All voices and staves within a part are merged into
the part's event stream. Verified on a full Turkish March document
(256 measures): the resulting score feeds `emit-optimized` to a
program byte-identical to the one produced from the MIDI file.
This is the event-level importer; to read MusicXML into the
notation model with spelling, voices, bars and marks preserved,
use `musicxml>notation-score` in `music.notation.from-musicxml`
(see the notation DSL section).

## ABC notation input (`music.abc` vocabulary)

Reads tunes in ABC notation (the text format of abcnotation.com)
into the same event model:

| Word | Stack effect | Meaning |
|---|---|---|
| `abc>score` | `( string -- voices )` | parse an ABC tune from a string → voices of bars |
| `abc-file>score` | `( path -- voices )` | read an ABC file → voices of bars |

Header fields `L:` (default note length) and `K:` (key signature —
major, minor, dorian, mixolydian, lydian, phrygian and locrian) are
honoured; several voices are declared with `V:` fields. Accidentals
persist within the bar; note lengths are numbers and fractions of
the `L:` unit; rests, chords, ties, tuplets and broken rhythm
(`>` and `<`) are handled; grace notes, quoted chord symbols and
decorations are skipped. Unlike the other two inputs, repeats are
performed: `|: :|` sections are expanded, with first and second
endings, and `[K:...]` fields change the key mid-tune. Verified
against the canon demo: Frère Jacques written in ABC with repeats
produces exactly the demo tune's 32 events.

## SCORE (PMX) input (`music.scor` vocabulary)

Reads PMX, the ASCII form of SCORE data, into the same event model:

| Word | Stack effect | Meaning |
|---|---|---|
| `scor>score` | `( string -- voices )` | parse PMX text from a string → voices of bars |
| `scor-file>score` | `( path -- voices )` | read a PMX file → voices of bars |

SCORE, written by Leland Smith at Stanford, began in 1967 as an
input language for MUSIC V, produced the first complete
computer-typeset work in 1971, and was a commercial engraving
product from 1987 to its final release in 2013; publishers such as
Schott used it for decades, and research centres such as CCARH hold
very large corpora engraved in it. Those corpora are the reason to
read SCORE today — but its data is graphical, not logical: a note
is a horizontal position on the page (P3), a diatonic staff
position (P4) and a duration (P7). This vocabulary reconstructs
pitch from staff position, clef (treble/bass/alto/tenor), key
signature and the accidental packed into P5, with accidentals
persisting within the bar, and rebuilds time from the order of
positions within each bar, so archival SCORE pages become music
that can be analysed, played and re-factored like any other input.
Suggested use: obtain PMX with SCORE's own PMX command or by
converting binary .MUS/.PAG files with scorelib, read it with
`scor-file>score`, and archive the result as an `emit-optimized`
program. One rhythmic voice per staff is assumed; grace notes are
skipped and slurs joining equal pitches are merged as ties.
Verified on real published data: the PMX for the subject of Bach's
Fugue in C minor, BWV 847, from the Wikipedia article on SCORE
reproduces the subject exactly, accidentals included.

## Notation DSL (`music.notation` vocabularies)

The input layers above turn score files into events; `music.notation`
is the reverse direction: authoring a score in Factor and projecting
it to engraving and to sound. A pitch is a triple
`{ step, semi, ratio }` — diatonic position, semitone position, and
exact just-intonation frequency ratio — and an interval is the same
shape, so transposition, composition and respelling are componentwise
arithmetic (the Pythagorean comma falls out of twelve fifths minus
seven octaves). Pitch words (`c4`, `fis4`, `ees4`, ...) resolve their
ratio through a tuning table keyed by scale degree, under a dynamic
tonic/tuning context, so the same quotation can be re-run under a
different tonic or comma placement. Authoring is comma collection
with duration inheritance:

```factor
USING: music.notation music.notation.pitches
       music.notation.lilypond music.notation.sounding ;
[ c4 q mf slur-start , d4 e staccato cresc-start ,
  e4 e slur-end , f4 q forte , ] cmn >lilypond .
! "c'4\mf( d'8-.\< e'8) f'4\f"
```

The canonical form is the score model (spelling, ratio, notated
duration, marks, voices, bars). What each projection keeps,
transforms, or loses, feature by feature, is tabulated in
`CORRESPONDENCE.md` (generated from `tools/correspondence.py`;
that table is the single source for loss statements, and the
paragraphs below keep only local specifics); `>lilypond` renders it as LilyPond
text, `>musicxml` as score-partwise MusicXML 4.0 for interchange
(a piano grand staff becomes one part with two staves), and
`>sounding` as `{ onset-beats, ratio, beats }` events with
ties merged, tuplets scaled and repeats expanded. The MusicXML
projection is verified by round-tripping through the
`music.musicxml` importer (Turkish March phrase, 92 events), and
MusicXML input (`musicxml-file>notation-score`, plain text or
compressed `.mxl`) was hardened against a 244-file public corpus
(LilyPond test suite, W3C examples, OpenScore Lieder/Orchestra
samples): every file imports, re-exports and re-imports; see
`tools/musicxml-corpus.md` for the manifest and remaining
round-trip differences. Form formatters
are lifted to notation level in `music.notation.forms` — strict
canon by interval triple and diatonic canon by scale step differ
exactly where just intonation says they should. Retrograde,
augmentation/diminution, and inversion are re-notation transforms
in the same vocabulary (`retrograde-voice`, `augment-voice`,
`diminish-voice`, `invert-voice`, `diatonic-invert-voice`,
retrograde-inversion compositions, and score wrappers): the voice
flattens to a slot stream with repeats expanded, transforms, and
re-bars with durations decomposed into writable values
(`decompose-duration`, exact coin change) and ties re-split at
barlines (`rebar-events`). Decomposition is beat-aware when the
meter is known (`decompose-duration-at`): pieces show the beat,
the middle of an even-group bar, and compound beat groups, so a
half note landing on beat 2 of 4/4 ties across the middle as two
quarters and a half note in 6/8 ties at the dotted beat. Retrograde mirrors bar durations (a
pickup becomes a final short bar), reverses ties so merged
sounding durations survive, swaps span marks (hairpins flip
cresc/dim, including one closed by a dynamic), and keeps grace
notes with their main note; augmentation scales durations by a
rational factor and re-bars to the inferred meter (score wrappers
take meter and pickup from the header), grace durations unscaled,
tuplets keeping scale with inner durations scaled; strict
inversion negates the interval from an axis pitch in step, semi,
and ratio, diatonic inversion reflects steps about an axis step
with ratios re-resolved and comma deviation preserved, both
preserving bars, repeats, and jump signs. Mid-voice key/time/clef
changes and jump signs drop under re-barring (the first bar's
declarations are kept) and a D.C./D.S. instruction is an error
there. Verified by sounding properties (mirror, exact scaling,
interval negation, retrograde-of-retrograde and
augment-then-diminish identities), validation without errors, and
`examples/renotation-demo.factor`, whose output is a complete
LilyPond file (Frere Jacques, retrograde, inversion,
augmentation) that compiles with zero warnings. Design notes are
in `NOTATION-DESIGN.md`. Ottava spans
(`ottava-up`/`ottava-down`/`n ottava-start` … `ottava-end`) keep
the model pitch sounding and shift only the engraved display.
Key signatures can change mid-score: `a3 "major" key-change ,`
at a bar boundary folds into that bar's attributes and drives
the LilyPond `\key`, the MusicXML attributes/key and accidental
display, and the MIDI key-signature meta event, without
touching resolved ratios or the tonic context. The full
Turkish March example uses it for the A-major sections
(three sharps) against the A-minor refrain. Meter and clef
change the same way (`3 4 time-change ,`, `"bass" clef-change ,`,
also `-change-at` on a built voice): meter is score-wide and
clef per staff, conflicting declarations are errors, LilyPond
prints each once per staff (a meter declared in one staff
prints in every staff), MusicXML writes one attributes
element per measure in every part, and MIDI writes a time-signature meta
event at the change tick (clef has no MIDI form).
A clef change inside a bar stays in the event sequence at
its position (`g3 s , "treble" clef-change , g4 s ,`):
LilyPond prints `\clef` there, MusicXML an attributes/clef
mid-measure, ABC an inline `[V:n clef=..]`, and the bar-head
change back is not suppressed. A voice can also move
between the staves of its group mid-stream
(`1 staff-change ,` ... `0 staff-change ,`, 0-based index
into the group): it stays one voice -- sounding, ties and
spans continue -- LilyPond names the group's staves and
prints `\change Staff`, MusicXML writes the current staff
number on each note (backup as usual), ABC renders the
target staff's clef following the voice, and
`validate-score` checks the target exists in the group.
`examples/cross-staff-demo.factor` shows both; the Bach
Invention example places the left hand's bar-9 clef change
at its exact mid-bar position.
Long repeats use jump signs as stream markers folded into
bar attributes: `segno ,` and `coda ,` head their bar,
`fine ,`, `to-coda ,` and one instruction (`dc-al-fine ,`,
`dc-al-coda ,`, `ds-al-fine ,`, `ds-al-coda ,`) tail
theirs (a tail sign right after a barline tails the bar
before it). Sounding and MIDI expand the jump through the
model's performance plan — play to the instruction, jump
back once to the start or the segno, stop after Fine or
jump to the coda at To Coda — and internal repeats are
not re-taken on the jumped-back pass (a volta repeat
plays body plus last ending; repeats in the coda section
are taken), the standard convention without con replica.
The structure is score-wide: signs declared in any voice
govern every voice (bar-aligned), identical declarations
merge. LilyPond prints `\segnoMark`/`\codaMark` and
`\textEndMark "D.C. al Fine"` etc. once per staff;
MusicXML writes segno/coda direction-types and words with
a `sound` element (`dacapo`/`dalsegno`/`tocoda`/`fine`)
once per part. `validate-score` reports a missing,
duplicated or misplaced target as an error and an unused
sign or never-played bars as warnings; `fold-repeats`
does not fold a voice carrying an instruction, since
folding would change the jumped-back pass.
`voice-bars-valid?`/`score-bars-valid?` check bar totals
against the meter in force, pickup included. Free text
attaches to an event with `"dolce" text-above` /
`"a tempo" text-below` (LilyPond `^\markup` / `_\markup`,
MusicXML direction/words with placement, escaped in both).
`validate-events`/`validate-voice`/`validate-score`
(`music.notation.model`) return a structured report of
`validation-issue` tuples (severity, kind, voice/bar index,
message) instead of a boolean: unbalanced spans, bar totals
against the meter (pickup and final-complement exceptions,
repeat bars unchecked), conflicting key/meter/clef
declarations, ties to a different pitch, and empty repeat
bodies/alternatives are errors; a ratio more than 50 cents
from its 12-TET spelling, nonstandard durations, and
unknown marks are warnings. `fold-repeats`
(`music.notation.forms`) folds identical adjacent bar blocks
into repeat sections, skipping any candidate whose body or
volta ending is not internally span-balanced or whose
dynamic would close a hairpin opened before the block, so a
slur/hairpin/ottava crossing the fold boundary prevents
that fold while balanced or enclosing spans still fold. The score
header (`score-title`, `score-composer`, `score-opus`,
`score-paper`) emits LilyPond `\header`/`\paper` (paper
contents raw) and MusicXML work/movement-title plus
identification/creator, only when set; the Turkish March
example carries its title and composer this way.
Lyrics attach to notes and chords as syllable marks
(`c4 q "a-" lyric , d4 "-men" lyric ,`, verse 2 with
`2 "b-" lyric-verse`, a trailing `_` or `lyric-extend`
for a melisma extender; `lyric-line`/`lyric-line-verse`
assign a whole line of syllables to a voice, skipping
rests, grace notes and tied continuations). The model
is a mark of kind `"lyric"` whose value is a
`lyric-syllable` tuple (verse, text, syllabic
single/begin/middle/end, extender flag), so transposition,
inversion, augmentation and fold-repeats carry syllables
with their notes; retrograde reverses hyphenation and
drops the extender. LilyPond names a lyric voice and
emits one `\new Lyrics \lyricsto` line per verse
(`\addlyrics` for a standalone voice) with automatic
melisma detection off, so alignment is exactly the
model's -- `--` hyphen, `__` extender, `_` under a
melisma, `\skip 1` for a note without a syllable, and
repeat-sections mirrored into the lyric line. MusicXML
writes `lyric` elements (number = verse, syllabic, text,
extend; a chord's syllables on its first head) and the
importer reads them back; ABC writes one `w:` line per
verse (`*` skip, `_` extender); emit writes the authoring
words back. `validate-score` errors on a lyric on a rest
or chord head, a duplicate verse on one event, and an
invalid syllable, and warns on a lyric on a grace note
(LilyPond and ABC lyric lines drop it). A score without
lyrics renders byte-identically in every projection.
Transposing instruments declare a written-to-concert
interval on a staff or staff-group
(`b-flat-transposition transposing` after `treble-staff`;
presets `a-transposition`, `f-transposition` -- horn in F
sounds a perfect fifth below written --,
`e-flat-alto-transposition`, `b-flat-tenor-transposition`,
or any interval triple). Pitches and the score key stay
as written (the authored key is the written key); a
group declaration is inherited by its staves, and a
different declaration inside is a validation error.
Sounding and MIDI sound at concert pitch (ornament
neighbors spelled in written space, then shifted), with
the preset ratios chosen for the default triadic table --
B-flat is the minor tone down 9/10, so a written D-major
scale resolved under a D tonic sounds as exact C-major
triadic ratios; the fifth-chain 8/9 is an explicit
interval away. LilyPond renders written pitch with
`\transposition bes` (etc.) by default and concert pitch
-- notes and key signatures transposed -- with
`>lilypond-concert`; MusicXML writes written pitch/key
plus `attributes/transpose` (octave-change split out,
numbered per staff when needed) and the importer reads it
back, re-deriving the ratio from the spelling; ABC
writes `transpose=-2` on the voice's `V:` line (chromatic
interval only); emit writes the declaration back as an
interval triple plus `transposing`. `transpose-voice` on
such a staff moves the written pitch, interval unchanged.
A score with no transposition renders byte-identically
in every projection.
Ensemble grouping separates engraving from part identity:
`bracket-group` bundles parts into one system under a
bracket with connected barlines (the string-quartet form;
`brace-group` the brace form, `choir-group` bracket
without connected barlines, `make-ensemble-group` the
general delimiter/barline? form), nesting for orchestra
sections, while a plain staff-group such as `piano-staff`
stays one part. LilyPond engraves nested `StaffGroup` /
`ChoirStaff` contexts with a `systemStartDelimiter`
override, and the ensemble name, declared with `named`,
engraves as a bold section label on the group context
(`instrumentName = \markup { \bold "Strings" }`), which
LilyPond places clear of the part names inside the
bracket; MusicXML keeps each part separate under nested
`part-group` elements
(`group-name`/`group-symbol`/`group-barline`) and the
importer reads them back; ABC drops the grouping and the
section name with it (voices flatten, part names
survive); emit writes the grouping words and the name
back. The Dvorak quartet score is one
`bracket-group`; `examples/ensemble-group-demo.factor`
nests winds/strings sections around a piano grand staff.
Rehearsal marks, parenthesized accidentals and notehead
changes are marks like the rest. `rehearsal` is the
automatic sequence (A, B, C, ...), `"B" rehearsal-mark`
and `12 rehearsal-mark` explicit labels, on a note,
chord or rest (declare them in one voice, like tempo
marks): LilyPond emits `\mark \default` or a bold
markup label, MusicXML a `rehearsal` direction (an
automatic mark writes its computed letter, and the
importer reads directions back, a numeric label as an
integer), ABC `[P:A]`/`[P:12]` inline fields (the
importer skips them; the notes survive), emit writes
the words back, and part extraction merges the marks
into every part, breaking multi-measure rest
compression at a marked rest. `parenthesized-accidental`
prints the accidental in parentheses, distinct from
`cautionary-accidental` (the two combine): MusicXML
writes `parentheses="yes"` distinct from
`cautionary="yes"` and the importer reads both back,
LilyPond emits an `Accidental.parenthesized` override
forcing the accidental to print (a cautionary accidental
also prints in parentheses there, so the two look alike
and differ in the model and MusicXML), and ABC prints
the same parenthesized form as cautionary, losing the
distinction. `"x" notehead`, `"diamond" notehead`,
`"harmonic" notehead` and `"normal" notehead` change
the head of a note or one chord head: LilyPond emits a
`NoteHead.style` tweak (cross/diamond/harmonic/default),
MusicXML a `notehead` element (harmonic as diamond plus
`technical/harmonic`, read back by the importer), ABC
drops the change, emit writes the word back, and
sounding is unchanged -- an x head sounds its written
pitch and a harmonic head the written pitch, not the
harmonic partial. `validate-score` errors on a bad
rehearsal label or notehead kind, a duplicate mark, a
rehearsal mark on a chord head, and a notehead or
parenthesized accidental on a chord event or rest.
`examples/notation-elements-demo.factor` shows all of
it on a named string section.
Parts extract from a full score with
`music.notation.parts`: a staff or staff-group declares
its part name with `"Flute" named` (LilyPond
`instrumentName`, MusicXML `part-name`, ABC `name=`), and
`extract-part` (by part index, through ensemble grouping),
`extract-part/named` (a part name, or an ensemble group
name for the whole section),
`extract-staff-part` (flattened staff index) and
`extract-voice-part` (one voice of a shared staff, hymn
style) return a standalone score: header, written key,
tuning, meter and pickup kept, the part name as subtitle
(`score-subtitle`), and rest compression on
(`score-compress-rests`), so consecutive whole-bar rests
print in LilyPond as counted multi-measure rests
(`R1*4`; a key, meter or clef change or head jump sign
prints before the run it starts, a tail jump sign, a
tempo or rehearsal mark on the rest, or the pickup
bar breaks it). A transposing part stays at written
pitch with its transposition declared and sounds at
concert pitch. Score-wide declarations merge into the
part even when another part declared them -- meter
changes, jump signs, tempo marks and rehearsal marks
land in its first voice, voices pad with whole-bar rests to the score's
bar count, and a voice taken from a shared staff also
merges the staff's key/clef changes from its siblings
and goes to neutral stems. Extracting a whole group
keeps cross-staff voices; extracting one staff or voice
keeps the voice whole on its origin staff and drops the
staff-change markers. `extract-part-with-cues` (and
`extract-part/named-with-cues`) additionally fills the
part's longer rests with cue notes from another part: a
rest span of at least a quarter note in the first voice
is replaced when the cue part's first voice tiles exactly
that span, the copies keeping only tie/grace marks,
gaining the `cue` mark, labeled with the cue part's name
at the start of a run, a tie reaching past the span
dropped. Cue notes occupy their written time but do not
sound in the part (sounding and MIDI skip them, LilyPond
prints them small, MusicXML marks them `<cue/>` and
import reads them back, ABC prints them as ordinary
notes, emit round-trips the mark); they print at the
pitch the part's player reads for the cue line's concert
pitch, transposed by the difference of the two parts'
transpositions when those differ. On the
Dvorak quartet, the cello part with Violin II cues keeps
its 27 sounding events and validates clean. Emit writes
name, subtitle and compression
back; MusicXML import restores the part name (dropping
the exporter's "Staff N"/"Piano" defaults).
Where MusicXML can carry only the spelling, `>midi-bytes`
(`music.notation.midi`) makes the sounding projection audible:
a format 1 Standard MIDI File whose per-channel pitch bends
realize the exact ratios (nearest note plus cents deviation,
channels pooled excluding drums, A4 reference anchor from the
score header), verified by re-importing the Turkish March
phrase (92 events) and decoding the bends (max error
0.012 cents). MIDI export also realizes the expression marks
as a performance layer, on by default (`score>midi-bytes-with`
with `f` is the plain fixed-velocity export; an unmarked score
is byte-identical either way, since the default velocity 80 is
mf): dynamics set each voice's standing velocity
(pp 32, p 48, mp 64, mf 80, f 96, ff 112), cresc/dim hairpins
interpolate velocity linearly in time to the next dynamic (or
one step when ended by `cresc-end`/`dim-end`), accent/marcato/
sfz add 16/24/32 (clamped, sfz momentary), staccato halves the
sounding duration, fermata doubles its event and inserts the
extra time score-wide so all voices shift together, and
`pedal-start`/`pedal-end` become sustain CC64 merged from all
voices onto every used channel. String technique switches the
voice's MIDI program (pizzicato 45, arco 48, con sordino 49 at
7/8 velocity until senza sordino; unmarked voices stay on
program 0, channel allocation matches on program as well as
bend), down-bow/up-bow shape velocity by +8/-4, `breath`
queues a 1/4-beat gap in its voice, absorbed by following
written rests or cue silence so only any unabsorbed
remainder delays the next pitched event, a phrase slur arcs
velocity (+8 at the midpoint), `score-swing` (2/3 triplet
swing) delays offbeat eighths in performance only, and
`score>midi-bytes/options` adds seeded deterministic
humanization (off by default, byte-identical when off).
`score>performance-events` exposes the performed notes
(onset, beats, frequency, velocity, program) for audio
rendering; the Markdown embedding synthesizes from them, so
technique timbre, swing and breath are audible in the
embedded player (examples/performance.md). Ornaments are realized in
the same layer, on the beat (Baroque convention): with
short = min(note/4, a sixteenth), prall is main-upper-main,
mordent main-lower-main and turn upper-main-lower-main, the
short segments first and the remainder on the final main;
trill starts on the upper neighbor, alternates at a
sixteenth rate (shorter notes divide into four), and ends
with a lower-main termination; arpeggio strums chord heads
bottom-to-top at 1/32 beat apart, every head ending with the
chord. Neighbor pitches are diatonic, altered by the key
signature in force and resolved through the tuning table
under the score tonic, the main note's comma deviation
carried over; chord-head ornaments realize per head, an
ornament on a tie continuation is not rearticulated, marks
on grace notes are ignored with them, staccato halves the
whole realization and fermata stretches only its final
segment. Tempo marks are score-wide (declare in one voice;
identical declarations merge, conflicts at one onset are an
error): `c4 q 1/4 72 metronome ,` (beat duration as a whole
note fraction, so `3/8 72` is dotted-quarter 72),
`d4 60 ritardando-start ,` ... `ritardando-end` and the
accelerando pair interpolate quarter-note bpm linearly in
written beats, sampled at every whole beat inside the span
plus the end (no target means 3/4, resp. 4/3, of the start
tempo), and `a-tempo` restores the last metronome tempo;
the bpm argument is the initial/home tempo until a
metronome mark. LilyPond prints `\tempo 4 = 72` and
rit./accel./a tempo markups, MusicXML a metronome direction
with `sound tempo` (a span end is an empty-words direction
carrying the target sound tempo), ABC `[Q:1/4=72]` and
annotations; emit and MusicXML import round-trip them, and
the plain export ignores tempo marks and ornaments alike.
A fermata's extra time shifts later tempo points with the
notes, and a fermata inside a ritardando pauses its curve.
The sounding projection still ignores expression and tempo
marks. Transpose/inversion/augmentation carry tempo marks
with their events (an augmented ritardando stretches with
the durations); retrograde moves them unswapped, so a tempo
span comes out reversed and validation flags it -- re-author
tempo marks after retrograding. See
`examples/ornament-tempo-demo.factor`.
Quarter-tone spellings are a separate generated vocabulary,
`music.notation.microtonal` (252 words, `cih4`/`ceh4`/
`cisih4`/`ceseh4` style, alter ±1/2 and ±3/2): `semi` in
the pitch triple is a multiple of 1/2, and the ratio resolves
as the spelled natural under the tuning context times
`quarter-tone-factor` (35/34 = 50.184 cents, +0.184 from the
equal quarter tone, the closest superparticular ratio) to the
power 2·alter, so ratios stay exact. LilyPond and MusicXML
spell these alters natively. The opt-in `>lilypond-cents`
(`>lilypond-cents-with` for an explicit threshold, default
5 cents) annotates notes whose ratio deviates from the
spelling by more than the threshold with a markup such as
`^\markup { "-14¢" }` (positive is sharper than spelled;
chord heads are named by letter in one markup); plain
`>lilypond` output is byte-identical with it off. `>abc`
(`music.notation.abc`) renders a score as ABC text — header
from the score, `L:1/8`, voices flattened to `V:1..n`,
accidentals by key-plus-bar-memory state machine, chords,
tuplets, ties, grace notes, repeats with endings, and
mid-score key/meter/clef changes — verified by round-tripping
through the `music.abc` importer (Turkish March phrase,
46 + 46 events, in `examples/abc-roundtrip-demo.factor`).
ABC is the lossy exchange format of the set (exact ratios
above all); see the ABC out / ABC in columns of
`CORRESPONDENCE.md` for the full list, including the
quarter-tone throw and repeats written out textually with
sounding events preserved.
The reverse direction for MusicXML is
`musicxml>notation-score` / `musicxml-file>notation-score`
(`music.notation.from-musicxml`), the inverse of `>musicxml`:
spelling, voices, staves, grouping, bars, marks, lyrics,
rehearsal marks, noteheads, transposition and header are
preserved as far as the MusicXML in column of
`CORRESPONDENCE.md` states. Ratios are
re-derived, not recovered: each part's spelling resolves
under its own initial key signature's tonic (its written
key; fifths plus mode element, major when absent or
`none`) with the triadic tuning table,
anchored so the tonic spelling keeps its C-anchored ratio
(A minor tonic A4 is 5/3); mid-score key changes do not move
the tonic context. Verified in
`examples/musicxml-import-demo.factor`: the full Turkish
March exports and re-imports with sounding MATCH per voice
(RH 801, LH 623), identical spelling multiset and identical
LilyPond output; a synthetic score (voices, chord, tie,
triplet, volta, key/time/clef changes, ottava, grace,
spacer, dynamics, header) matches sounding, mark kinds and
LilyPond; hand-written MuseScore-style XML (divisions 480,
default-x, credit words) parses with harmony/print and
unknown elements ignored. The loss list (exact ratios and
tuning choice above all; transposition is read back, its
ratio re-derived) is the MusicXML in column of
`CORRESPONDENCE.md`.

The authoring direction also inverts: `score>factor-program`
(`music.notation.emit`) turns a score back into a complete
runnable Factor program in the authoring DSL, the notation
counterpart of `emit-optimized`. Evaluating it defines a word
`score` in `emitted-score` that rebuilds an equal score, with
the score's tonic and tuning table set as the context pitch
words resolve under (the tonic itself is explicit pitch
construction, independent of the ambient context). Emission is
idiomatic authoring — comma collection, one bar per line,
duration inheritance with equal durations omitted, pitch words
including quarter-tones, modifiers, chord/tuplet/repeat words,
context changes and jump signs at their bars — and idempotent:
re-emitting the rebuilt score reproduces the program byte for
byte. A ratio deviating from the tuning table by a power of
the syntonic comma is the pitch word plus `comma-up`/
`comma-down`; anything else inexpressible that way (another
ratio, a spelling outside the table) is explicit
`step semi ratio pitch boa`, still exact, and what has no exact
form (unknown tuning-name or mark kind, a mark value no
authoring word reproduces, an unknown bar attribute) throws.
Authoring gained the general forms emission needs: `dur` for
durations without a letter word (`c4 1/32 dur`), `repeat-times`
for a plain repeat of any count, and `repeat-endings` for
volta endings beyond two. Verified by evaluation in
`examples/emit-demo.factor`: the full Turkish March emits a
30,621-byte, 406-line program whose evaluation matches
sounding (1,424 events), spelling and LilyPond, with identical
re-emission; after `fold-repeats-score` it is 29,733 bytes,
375 lines, with the same matches — the greedy volta fold
collapses the bar count (128 bars per voice to 26/3/3) but
its endings still carry most of the music, so the program
shrinks only slightly. `score>factor-program/factored`
answers that: repeated event subsequences, within and
across voices and event-aligned (barlines included),
become named `phrase-N` definitions spliced into the
comma collection with `%`, extracted greedily by estimated
byte savings and nesting as later definitions call earlier
ones. A subsequence that returns transposed shares a
parameterized definition: strict variants take an
interval parameter (`fifth-interval phrase-1 %`, rebuilt
by `transpose-events` in `music.notation.forms`), and
diatonic variants — same alters and tuning-table
deviations at another scale degree, the shape of
imitative counterpoint — take a dstep parameter
(`4 phrase-2 %`, `diatonic-transpose-events`). Exact,
strict and diatonic candidates are scored together,
parameter overhead included. Item equality is canonical
emitted text; transposed matching uses shape text plus
links between successive pitched items, verified item for
item. Definition bodies normalize from the initial
quarter so duration inheritance at call boundaries
matches the written-out stream, and when nothing pays the
plain program returns unchanged. The Turkish March more
than halves to 14,659 bytes, 243 lines, 28 definitions
(25 exact, 2 diatonic, 1 strict), with the same matches
and byte-identical factored re-emission; folded+factored
is 29,614 bytes, because folding hides the repetitions
inside repeat-section bodies where the top-level stream
search cannot see them. Bach's Invention, whose imitation
is transposed, shrinks from 4,740 to 4,467 bytes on two
diatonic definitions — the motive and the sequence
figure. A parameterized subsequence holds plain items
only: no call items, no key-change markers, no float
ratios, and diatonic patterns need every spelling inside
the tuning table. Measured in
`examples/emit-factored-demo.factor`.

A second real piece validates the model on different ground:
Bach's Invention No. 1 in C major, BWV 772
(`examples/bach-invention1-notation.factor`), two-voice
counterpoint from the Mutopia edition (jeff covey, CC BY-SA
3.0 typesetting of a public-domain work). The MIDI events
(458 notes) convert through `music.notation.from-events` with
sharp-spelling -- the edition's chromatics are exactly fis,
cis, gis, bes -- under a single C tonic, triadic tuning and
the edition's one C-major key signature, so comma placement
comes from C even where the music touches G major, A minor
and D minor (B flat is the harmonic seventh 7/4). Marks the
event data cannot carry are restored by position from the
edition: prall and mordent ornaments (new mark kinds, with
LilyPond, MusicXML ornaments, ABC decorations and emit
support; realized by the MIDI performance layer), forced
naturals, and the final chord's arpeggio and fermata.
Verification: sounding MATCH against the source per voice
(RH 240, LH 218), validate-score clean, LilyPond compiles
with zero warnings, just-intonation MIDI readback MATCH at 470 events (the six
prall/mordent ornaments add twelve realized segments, the
final chord is arpeggiated and stretched by the fermata;
the written sounding stays 458), MusicXML round-trip
MATCH on sounding, spelling and mark kinds, and emit
round-trip MATCH with byte-identical re-emission (4,740
bytes, 66 lines). Two gaps showed up and were closed: voice 2 changes to
treble clef mid-bar in bar 9 (mid-bar clef changes and
cross-staff voices were added; the change now sits at its
exact position), and `from-events` could not write a whole
note or dotted half (its standard lengths now include both).

A third real piece validates four-part writing with lyrics:
Bach's chorale "O Haupt voll Blut und Wunden" from the
Matthaeus-Passion, BWV 244
(`examples/bach-chorale-notation.factor`), hymn style
(S+A treble, T+B bass) with a quarter pickup, fermatas at
the eight phrase ends, and two lyric verses on the soprano,
from the Mutopia edition by dwb (Edition Peters source,
typesetting placed in the public domain). The voices are
authored in the DSL and checked note for note against the
source MIDI (255 written events; the source MIDI merges
three tenor/bass unison overlaps). Each verse has 52
syllables for the soprano's 57 notes: five untied melismas
on the eighth-note pairs, which prompted the lyric-line
"_" continuation slot. The chorale is in D minor, but the
tonic context is F, the relative major, triadic tuning
anchored at F4 = 4/3: chorale harmony is the
just-intonation test, and under F the final F-major triad,
the D-minor tonic chord and the A-major dominant are all
exact (1 : 5/4 : 3/2 and 1 : 6/5 : 3/2); under a D tonic
C natural would take the harmonic seventh 7/4 and the
final chord would not close. The fermata-chord analysis
the example prints shows seven of the eight phrase-end
sonorities exact, the C-major chord at beat 55 with its G
a syntonic comma flat (the triadic table's comma
placement, not a copying error). Verification: sounding
MATCH per voice (S 57, A 68, T 66, B 64), validate-score
clean, LilyPond one page with both lyric verses, JI MIDI
readback MATCH at 255 events with the fermata stretches
accounted, MusicXML round-trip MATCH including lyrics,
emit round-trip MATCH (6,033 bytes; factored 5,595).

A fourth real piece validates string-quartet writing:
Dvorak's String Quartet No. 12 in F major, Op. 96
"American", IV. Finale, bars 298-310
(`examples/dvorak-quartet-notation.factor`), from the
Mutopia edition (CC0, after Simrock 1894). Four named
parts with double stops throughout, first-violin divisi
in bars 307-308, cello pizzicato from bar 299 to arco in
bar 310, and an up-bow in bar 310 -- the string-technique
marks `pizzicato`/`arco`/`down-bow`/`up-bow` this piece
prompted, carried through LilyPond, MusicXML (technical
bow marks, pizz./arco words with sound pizzicato), ABC,
emit and the MIDI performance layer (pizzicato notes
shortened until arco). Every pitch and onset was checked
against a MIDI rendering of the Mutopia voices, part by
part. Verification: sounding MATCH per part (Violin I 36,
Violin II 62, Viola 46, Violoncello 27 events),
validate-score clean, MusicXML and emit round-trips
MATCH, part extraction applied to all four parts. Two
bugs surfaced and were fixed: span validation
double-counted marks inside tuplets (a slur starting in
a triplet and ending after it read as unclosed), and
MusicXML import crashed on a measure ending in a triplet.

A fifth real piece validates orchestral writing:
Mozart's Piano Concerto No. 23 in A major, KV 488,
I. Allegro, bars 1-18 (`examples/mozart-kv488-notation.factor`),
from the Mutopia edition (CC0, after Breitkopf and
Haertel 1879); the piano is tacet throughout and omitted.
Eight parts in nested wind and string bracket-groups,
clarinets and horns in A written in C major against the
A-major score, eight-bar rests before the winds enter.
Every concert pitch and onset was checked against a MIDI
rendering of the Mutopia voices (LilyPond applies the
declared transposition, so the rendering is concert
pitch; unison bassoon bars and staccato durations are
accounted in the example header). Verification: sounding
MATCH per part (Flute 39, Clarinets 57, Bassoons 62,
Horns 34, Violin I 48, Violin II 42, Viola 34,
Violoncello 34 events), validate-score clean, MusicXML
and emit round-trips MATCH including the grouping, the
clarinet part extracted with Violin I cues printed at
written pitch, the horn part's counted multi-measure
rests, full score and parts as warning-free PDFs, and
just-intonation MIDI. Three gaps surfaced and were fixed:
cue copies now transpose by the difference of the two
parts' transpositions, MusicXML import re-derives ratios
under each part's own initial key (its written key), and
MIDI export walks nested ensemble groups; rest
compression also wraps the body in `\compressMMRests` so
the counted rests actually count.

A sixth real piece validates solo song: Schubert's
"Heidenroeslein", D. 257 (Op. 3, No. 3), complete
(`examples/schubert-heidenroeslein-notation.factor`), from
the Mutopia edition by Ph. Raynaud (public domain, after
Breitkopf & Haertel). A 16-bar G-major strain for voice
and piano is repeated three times for Goethe's three
verses; each verse has 46 syllables over 60 vocal notes
(14 untied melisma notes), and the piano postlude carries
appoggiaturas, staccato and second voices in both staves.
Every pitch, onset and written duration was checked
against a MIDI rendering of the Mutopia voices (a check
against the edition's data, not the Breitkopf scan;
staccato durations, dropped appoggiaturas and merged
bar-16 unisons are accounted in the example header).
Lyric alignment is the source limitation: the Mutopia
lyric lines drift under modern LilyPond, so syllable
alignment follows the OpenScore Lieder CC0 MusicXML
transcription while the text follows Mutopia.
Verification: sounding MATCH per part over three verses
(voice 180, piano 396; 192 sounding events per strain,
576 total), validate-score clean, MusicXML and emit
round-trips MATCH including all three lyric verses,
warning-free visually checked PDF with verses between
voice and piano, and just-intonation MIDI (G-major
triadic table, A4 = 440 exactly). Three gaps surfaced
and were fixed: LilyPond projection now emits
`\appoggiatura` distinctly, breath gaps are absorbed by
following written rests so singer and piano stay aligned,
and LilyPond Lyrics contexts are emitted as siblings
after their staff so ensemble placement does not hoist
verses below the accompaniment. Editorial phrase slurs
and breath marks were added where musical; postlude
slurs are simplified to phrase pairs.

The keyboard companion to the sixth validation is
Mendelssohn's "Venetianisches Gondellied", Op. 19 No. 6,
complete (`examples/mendelssohn-gondellied-notation.factor`),
from the Mutopia edition by Ryan Prince
(Mutopia-2009/06/12-1679, CC BY, after Breitkopf &
Haertel 1874-77). The 46-bar G-minor piece has three
voices: a melody in thirds and sixths, an accompaniment
voice that crosses from the bass staff to the treble at
bar 11 and back at bar 40, and a bass voice; it carries
pedal spans (bars 22-23 and a "sempre Ped." left open
from bar 34), dynamics and hairpins including an
overlapping cresc.-dim. in bar 25, accents, staccato,
phrase slurs, forced accidentals, fermatas and the
"Andante sostenuto." tempo word, but no ornaments and
no metronome mark. Every pitch, onset and written
duration was checked per voice against MIDI renderings
of the Mutopia voices (melody 200, accompaniment 156,
bass 245 sounding events; the bass count includes both
heads of a bis3/c4 chord that LilyPond's MIDI merges,
and staccato durations are restored to written values;
a check against the edition's data, not the Breitkopf
scan). Verification: sounding MATCH per voice,
validate-score clean, MusicXML and emit round-trips
MATCH, warning-free visually checked PDF, and
just-intonation MIDI (G-minor triadic table, A4 = 440
exactly) with the pedal CC64 events decoded from the
file, the open sempre pedal released at the voice end.
Three gaps surfaced and were fixed: validation allows a
pedal span to stay open to the end of a voice (a stray
pedal-end is still an error), an explicit hairpin end
sharing an event with a dynamic round-trips through
MusicXML (the wedge stop prints after the dynamic), and
stem slots in a cross-staff group also set rest
direction so crossed and resident rests resolve.
Source limitations are recorded in the example header:
stem direction is fixed per voice where the source
changes it mid-voice, pitched rests print at the
default position, two scaled durations print as plain
eighths, and whiteout/bold markups print as plain text.

The interval algebra itself (compose/transpose/pitch-interval as
componentwise operations on the triple) is also stated and proved
in Lean 4 in `lean/NotationAlgebra.lean`: group laws, the
affine-space laws, fifth+fourth=octave, thirds summing to a fifth,
and the Pythagorean and syntonic commas as computed values, with
`#print axioms` showing no `sorryAx`.  It is hand-written rather
than bridge-generated because the bridge subset excludes tuples;
differential `#eval` checks tie its concrete values to the Factor
model.  Check it with `lean lean/NotationAlgebra.lean`.  The
tuning tables are formalized the same way in
`lean/TuningTable.lean` (importing `NotationAlgebra`): both comma
placements (triadic 10/9 and 5/3, fifth-chain 9/8 and 27/16) as a
section from the spelling lattice to the interval group, with
octave consistency, the syntonic comma in the kernel of the
spelling projection, enharmonic distinction (F# 45/32 against Gb
64/45), and a proved counterexample to homomorphism -- two spelled
fifths compose to 9/4 while the table spells the summed degree at
20/9.  The composition-support algebra is formalized in
`lean/CompositionAlgebra.lean` (importing `TuningTable`):
accompaniment chord tones closing exactly (septimal dominant
seventh 4:5:6:7, triads 4:5:6 and 10:12:15, the supertonic
triad under both comma placements), anchored retuning for an
arbitrary anchor pitch, form-plan key-relation and roman-degree
arithmetic (V/V is the supertonic degree), comma drift as
(81/80)^n, inversion as an involution, and the meantone
rational-fifth error bound ((643/430)^4/4 overshoots 5/4 by
25601/136752040000, under 2*10^-7 in ratio).  `./run-tests.sh`
checks all three Lean files (compiling each to a temporary
`.olean` for the next import) and fails on any `sorryAx` or
missing axiom audit.

Four tuning tables are registered by name (`tuning-by-name`):
triadic and fifth-chain (the two comma placements), septimal
(triadic naturals with 7-limit altered degrees -- Eb 7/6,
F# 7/5, Gb 10/7, Bb 7/4, so the tonic dominant seventh closes
as 4:5:6:7; its seventh identity is proved in
`lean/TuningTable.lean` too), and meantone (quarter-comma
meantone with the irrational fifth 5^(1/4) approximated by the
rational 643/430, +0.000065 cents, every degree an exact power
of it; wolf fifth G#-Eb at 737.64 cents). Emit and MIDI resolve
a score's tuning-name through the registry.
`music.notation.analysis` re-resolves a score's spelling under
another table (`score-retune`; a transposing staff resolves
under its written tonic, so written degrees keep their degree
meaning at concert pitch) and measures vertical
sonorities: exact triads/sevenths by rational equality and
pairwise deviation from the nearest just interval.
`examples/tuning-analysis.factor` runs it on the four
validation pieces under all four tables; `TUNING-ANALYSIS.md`
is the captured report. Headlines: fifth-chain suits the
Turkish March, triadic/septimal close the chorale's phrase
chords, septimal has the lowest mean deviation in the
Invention, and meantone never closes a triad exactly. The
septimal table anchors its harmonic seventh at the tonic,
so a dominant seventh on the dominant degree spells its
seventh at 16/9, a septimal comma (64/63) above 7/4; the
remedy is moving the anchor, not a bigger table:
`score-retune/anchored` / `analyze-tuning/anchored` take an
assoc of bar index to anchor pitch and re-resolve from each
anchor bar under that anchor (the anchor note keeps its home
ratio, so segments join without drift; authoring does the
same shift with `with-tonic` quotations, and
`septimal-comma-up`/`down` adjust a single pitch). On the
quartet excerpt, re-anchoring septimal at C from the
dominant pedal (bar 306) closes its dominant seventh
(exact sevenths 0/4 -> 1/4, triads still 40/40, mean
deviation 0.62 -> 0.29 cents); the anchor identity is
proved in `lean/TuningTable.lean`
(`dominant_seventh_anchor`).

Music also embeds in prose. `tools/factor-music-md.py`
(stdlib Python, no new dependencies) turns a Markdown document
whose fenced ```` ```factor-music ```` blocks contain notation
DSL -- code that leaves one score on the stack, with the notation
vocabularies pre-imported -- into one self-contained HTML file:
each block becomes a LilyPond-engraved staff image (cropped PNG,
base64), a playable audio rendering, a collapsible ABC text
block, and a collapsible copy of the original DSL. The audio is
rendered at the score's exact ratios (reference anchored at
A4, as in the MIDI projection) and embedded as MP3, because
iPad Safari plays MP3 in `<audio>` but not MIDI, and WAV would
bloat the self-contained file; without ffmpeg the WAV is
embedded instead.  When FluidSynth and a soundfont (MS Basic /
MuseScore_General, MIT) are available, generation renders the
performance events through them (nearest note plus pitch bend,
so the ratios survive; only the MP3 is embedded, with an
attribution line), and otherwise falls back to the stdlib
decaying-harmonic synth; `--audio-engine auto|fluidsynth|synth`
(or `audio-engine=` per fence, `FLUIDSYNTH_BIN` /
`FACTOR_MUSIC_SOUNDFONT` for paths) selects. Fence options set the tempo
(```` ```factor-music tempo=40 ````, quarter-note bpm) or
suppress the player (`audio=off`). A second fence,
```` ```factor-music-analysis ````, computes the tuning
analysis of the score its block leaves and embeds the per-table
numbers with a verdict sentence, so prose figures regenerate
with the document; `examples/tuning-embedding.md` reproduces
the chorale row of `TUNING-ANALYSIS.md` this way. Further
fence options excerpt bar containers (`bars=8-17`, 0-based,
end exclusive, key/time/clef state carried into the first
excerpt bar), retune the excerpt to one table (`tuning=septimal`,
optionally `anchor=2:c4` for a re-anchored segment), or render
the staff once with one labelled player and analysis row per
table (`compare=triadic,fifth-chain,septimal,meantone`, plus
`anchored=septimal@2:c4` for one re-anchored extra);
`staff=off` embeds audio only. For composition revision,
consecutive blocks with `variant=GROUP/LABEL` (optionally
`date=YYYY-MM-DD` and `note="..."`) render as one comparison of
takes: labelled buttons switch staff image and player in the
browser (inline script, no external assets), every take prints,
and each take after the first carries an event-level diff
summary (event count, pitch/rhythm changes) against the first.
Prose references `[[bar:N]]` (nearest preceding score, 1-based
bar-container number) and `[[variant:GROUP/LABEL]]` link to the
figure/take anchor; the staff is one PNG, so highlighting a bar
inside the image is not possible. Optional frontmatter
(`title`/`date`/`revised`/`note`, `history:` list) shows as a
revision-history header. `examples/composition-notebook.md` is
the prototype: one motive in three takes (original, diatonic
inversion, rhythm variant) with listening notes. Motive
development (`music.notation.develop`) generates 26 labeled
candidates for a motive voice -- diatonic transposition by
-3..+4 steps, strict fourth/fifth, strict and diatonic
inversion and retrograde inversion, retrograde, augmentation
and diminution, dotted and reverse-dotted rhythm, sequence up
and down, imitation at the fifth and octave entering one bar
later, head/tail fragments, and a prall ornament -- measures
each against a stated harmony (duration-weighted JI deviation
in cents and exact triad/seventh share, via
`music.notation.analysis`) and against the original (range
excess, mean leap, contour preservation, length ratio), and
ranks them by a transparent penalty whose components are all
in the candidate's metrics tuple; validation-error candidates
are dropped. `motive-candidates` uses the tonic triad on the
first pitch as harmony, `develop-top` picks the best n for
variant blocks. `examples/motive-development.md` generates the
candidates inside the document and compares five takes by
label. The penalty ranks closeness to the original, not
interest: sequence and imitation rank low on length and range
while remaining the usual development material. Harmony
checking (`music.notation.harmony`) applies the four-part
voice-leading conventions to a written score -- parallel
and direct perfect intervals (contrary motion into a
perfect interval is not flagged), crossing, overlap,
spacing, leading-tone resolution over a dominant bass,
chordal-seventh resolution, unresolved suspension and
appoggiatura (narrowly conditioned on an accented figure
over a bass established as chord root; nothing on the
validation pieces), augmented melodic intervals --
plus just-intonation comma placement: sonorities that
close exactly after moving one pitch by a syntonic comma,
with the pitch and remedy named. Findings are
deterministic tuples {kind severity bar beat voices
pitches message fusion}; the conventions are style-dependent,
so counts by severity are the usable output. Parallel and
direct-perfect severity is re-derived from the written
ratio's fusion strength (1/(1+Tenney height)): a spelled
fifth whose ratio is the wolf fifth 40/27 grades warning,
not error, and a septimal fifth-like 7/5 plainer still.
Doubling rules and the tendency-tone catalog (18 tones with
resolution expectations and never/avoid/free doubling) are
checked in gated four-voice chords -- exactly four voices,
one pitch each, on a beat, matching a triad/seventh/
augmented-sixth template -- with doubling-assessments
reporting every verdict and v7-resolutions classifying the
standard, incomplete-V7 and leading-tone-drop solutions;
accompaniment inversion choice adds the same rules as a
doubling penalty. On the BWV 244 chorale the check finds no
parallel or direct perfects (0 errors; 21 warnings, mostly
alto/tenor crossing and overlap Bach's hymn style permits
plus one doubled diminished fifth, and 13 infos: 7 comma
placement, 6 doubled major thirds). The other validation
pieces' counts are unchanged (the doubling gate opens only
for four-voice textures; Dvorak's divisi makes five voices).
examples/doubling-tendency.md works the flawed/corrected
pair, the three V7 solutions, the fusion table and the
measured counts. A third Markdown fence, ```` ```factor-music-check ````,
renders the findings table, the per-table tuning summary
and a verdict sentence in a notebook;
`examples/harmony-check.md` compares a flawed progression
(3 errors) with a corrected one (0 errors, 1 comma info).
`examples/tuning-listening.md`
uses this to let the five validation pieces be heard under all
four tables, excerpt by excerpt, with the analysis numbers
regenerated beside each set of players. Accompaniment generation
(`music.notation.accompaniment`) turns a harmonic skeleton --
root, quality and beats per chord, authored as
`[ f2 major-chord 3 chord-beats , c3 dominant7-chord 3
chord-beats , ] progression` -- into one accompaniment voice:
oom-pah bass and chord stabs (the night piece's left hand),
Alberti figures, arpeggios up/down/up-down, block chords,
walking bass with approach notes, countermelody (stepwise
chord tones, contrary to a given melody), pedal point and
ostinato patterns. Options set meter, pattern unit, register,
close/open (drop-2) voicing, dynamic and tuning anchoring;
inversions minimize movement from the previous chord so common
tones stay put, and barring reuses rebar-events/time. Chord
tones resolve through the tuning table in the current tonic
context -- a septimal dominant seventh on the tonic closes as
4:5:6:7, on the dominant degree it keeps the home anchor's
comma placement unless the anchored? option re-anchors each
chord at its root. `examples/accompaniment.md` compares eight
textures over one F-major skeleton with score, audio, harmony
check and tuning analysis; `examples/accompaniment-demo.factor`
prints the same verdicts for all ten textures. Form skeleton
generation (`music.notation.form-plan`) sits one level above:
a plan is sections with roles, bar allocations, key relations
to the home key (I/V/vi/IV, parallel, relative, neapolitan),
cadence types (perfect, half, deceptive, plagal) and phrase
labels, built by constructors for binary, rounded binary,
ternary, rondo, sonata, minuet-trio/scherzo, variations,
sentence and period forms, from section bar counts or a total.
Each section carries a harmonic skeleton (one chord per bar,
the cadence pair last) that feeds the accompaniment textures,
and sections fill with a home-key motive transposed strictly
or diatonically to the section key; `plan-realize` returns a
grand-staff score with key changes, rehearsal marks and tempo,
resolved under the home tonic anchor in the plan's tuning.
`examples/form-plan.md` realizes one motive as ternary, rondo
and sonata with score, audio, harmony check and tuning
analysis; `examples/form-plan-demo.factor` prints the section
listings and verdicts. Galant schemata
(`music.notation.schema`, after Open Music Theory v2) are the
alternative section fill: 22 prototypes -- Romanesca, Do-Re-Mi,
Sol-Fa-Mi, Meyer, Aprile, Jupiter, Pastorella, Prinner,
Modulating Prinner, Fonte, Monte, Ponte, Fenaroli, Indugio,
Passo Indietro, Comma, Converging Cadence, Cadenza Semplice /
Composta / Doppia, the deceptive cadence and Quiescenza --
held as melody and bass degree sequences with strong/weak
placement, formal function and intended harmony per mode.
Degree alterations distinguish diatonic degrees (minor flattens
3 and 6, the leading tone stays natural) from absolute flat /
sharp against the major scale (Monte's flat-7 and flat-6,
Fonte's sharp-1, the sharp-4s). schema-realize gives two
voices in 4/4 (weak starts pick up half a bar, odd stage
counts lengthen the final stage), schema-chain sentences such
as Romanesca-Prinner-Monte-Ponte-Cadenza, and schema>skeleton
the harmonic skeleton accompaniment fills, which roman reads
back as the intended progression (two voices alone
underdetermine the harmony). Every schema in both modes
validates and harmony-checks with no errors. Form-plan fills
sections with a schema chain in the section key
(fill-section-schema, plan-realize/schema) as an alternative
to motive repetition: head schemata cycle Prinner, Monte,
Fonte, Romanesca, Modulating Prinner -- Prinner leads so a
tonic-octave close does not parallel Romanesca's opening
octave -- and the section cadence selects the closing schema.
The type is tuning-independent, its sound is not:
schema-ji-report-of measures a realization's mean deviation
under a tuning table, what re-anchoring at each stage's bass
absorbs, and the meantone comparison. The textbook chain in C
major averages 3.6 cents triadic, 7.1 fifth-chain, 3.1
septimal, 3.6 meantone, anchored absorption taking triadic to
1.4 while meantone absorbs nothing; in C minor meantone's max
deviation is 5.4 cents, but in major Monte's flat-6 touches
the wolf side for a 38.0-cent max. Romanesca and Prinner close
exactly under triadic; Aprile sits a comma out on every stage
and anchoring absorbs all of it. The prototype is undecorated
by design -- develop ornaments it. examples/galant-schema.md
works the chain across tuning tables, a skeleton
accompaniment, ternary form by schema fill, and the deviation
table. Roman-numeral analysis
(`music.notation.roman`) reads a score's harmony as roles in
its key: sonorities are sliced in written order and labelled
by candidate matching (case, figured bass, seventh qualities,
augmented and sus, borrowed iv/flat-VI/flat-III and the
Neapolitan N6), with non-chord tones, missing chord tones and
confidence reported beside every label, and an incomplete
slice that belongs to a neighbouring chord read as part of it
(smoothing to a fixpoint, each slice moving at most once, so
a row of rootless tonic slices reads as tonic throughout).
Non-chord tones are classified by motion
(`music.notation.nonchord`, after Open Music Theory v2:
passing PT, neighbour NT, appoggiatura APP, escape ESC,
suspension SUS, retardation RET, anticipation ANT, pedal PED,
accented or not, with the exact resolution ratio): a
classified decoration of a candidate chord costs 1 or 2 in
scoring against 4 unexplained, and the winning residue is
named by kind in the tuple's decorations slot and message.
Secondary dominants are contextual: a chromatic major or
diminished chord becomes V/x or vii/x only when the next chord
is its resolution target, otherwise it keeps its chromatic
numeral. Rootless special chords ride the same context pass
(after Open Music Theory v2): It+6, Fr+6 and Ger+6 are exact
spelled degree-set patterns (flat-6/1/sharp-4, adding 2 or
flat-3) awarded only when the next distinct chord is
dominant-function or a cadential 6/4 moving to V, the german
set between two tonic chords reads as common-tone CT+6, and a
diminished-shaped set retaining the root of the tonic or
dominant chord it stands between reads as CT°7; a special
shape without its context keeps its ordinary numeral with the
reason in the message, and spelling keeps a G-flat-spelled
flat-VI7 from ever reading as Ger+6. In just intonation the
two are different chords: the augmented sixth flat-6 to
sharp-4 is 225/128 (977 cents) triadic, 7/4 (969) septimal,
966 meantone, against the seventh reading's 16/9 (996),
25/14 (1004) and 1007, where equal temperament makes both
1000 cents; the message reports ratio and cents under the
score tuning-name, and augmented-sixth-ratio /
enharmonic-seventh-ratio are the measuring words. Harmony
cross-references the one parallel fifth this creates: a
Ger+6 moving straight to V has its flat-6/flat-3 fifth named
with the cadential-6/4 remedy. The input tokens It+6, Fr+6,
Ger+6, CT+6 and CT°7 (CTdim7, CT°7/V) become the
accompaniment qualities italian-sixth, french-sixth,
german-sixth, common-tone-augmented-sixth and
common-tone-diminished7, spelled from the bass tone with an
augmented sixth { 5 10 } where dominant7 carries { 6 10 }.
examples/augmented-sixth.md works the SATB cadence, the
direct-connection parallel, a skeleton realization compared
across tuning tables, and the common-tone pair. Enharmonic reinterpretation modulation
(`music.notation.modulation`, after Open Music Theory v2)
enumerates the roads between two keys -- pivot chord,
common tone, Ger+6 = V7 both ways, diminished seventh --
and prices each road: tones resolved under the old and
new tonic anchors with the pivot tone held, each tone's
quotient exact, in cents, and as a syntonic-comma power
plus residual, ranked by total movement with the net
quotient kept separate so cancellation cannot hide the
price. Ger+6 = V7 from C to D-flat costs 19.6 cents of
movement in fifth-chain (the respelt tone only), 41.1
triadic (two tones a comma in opposite directions, net
-2.0) and meantone (the diesis only), 54.5 septimal
(two septimal commas 64/63: the dominant seventh closes
4:5:6:7 only under a root anchor, not the tonic-anchored
table). The Widmung common tone A-flat to G-sharp costs
128/125 in every table; pivot chords charge only
re-anchoring, so where a table places its comma decides
which pivot is free. Generation sounds the reinterpreted
sonority under a disposition -- hold, comma (nearest
comma power, absorbing all but 2.0 cents except
septimal's 11.5), retune, anchored -- and appends it
with the new tonic triad to a skeleton (modulate-via) or
builds a key-changing score (modulation-score).
examples/modulation.md works the tuning comparison, the
disposition residuals, diminished-seventh, Widmung and
pivot roads. Hypermeter and phrase expansion
(after Open Music Theory v2) live in form-plan: each
section carries a 2-, 3- or 4-bar cycle (default 4) and
a phase, propagated in hyperbeat-count space so an
expansion does not shift what follows. plan-extend/elision
overlaps the next section's first bar with this section's
last (4=1, allocated bars counted in both, sounding bars
once, the earlier cadence chord and fill kept);
plan-extend/repeat restates a section's final bars
(hyperbeats 3-4 of four), the cadence pair and the fill
tail sounding twice. form-plan-issues checks cadence
placement on the final hyperbeat, core bars filling whole
cycles, and an elided bar's chord agreeing between
sections -- a period's half-cadence V against the
consequent's opening I, or a ternary close against the
vi episode's opening, is flagged, so standard boundaries
elide only where the cadence target is the next opening.
Measured: two home perfect sections elide 8 allocated
bars into 7 sounding, skeleton reading I-vi-V-I-vi-V-I,
validate and harmony clean; a repeated ternary A sounds
14 bars with hyperbeats 1 2 3 4 3 4; an unexpanded 6+4
period draws three findings and none read as repetition.
hypermeter-estimate ranks period/phase readings of cadence
bars (ties prefer 4, then 2, then 3); the night piece's
cadences at bars 5 and 21 read as a four-bar cycle ending
there, the same bars beginning phrases under elision.
examples/hypermeter.md works elision and repetition with
motive and schema fills, the findings and the estimate
table. Cadences (perfect, imperfect, half, Phrygian half,
deceptive, plagal) are read at bar level at phrase boundaries,
and the analysis follows declared key changes or explicit key
segments for a modulation the key signature does not state.
The input side parses a progression string ("I V vi IV",
"ii7 V7 I", "N6 Ger+6 I64 V I", "I CT°7 I", beats as
"I:2 V:2") into an
accompaniment skeleton, and reading the skeleton back returns
the numerals. The Markdown check fence shows the bar-level
progression and cadences beside the harmony findings;
`examples/roman.md` reads the night piece in one key and with
its D-minor middle section stated, the BWV 244 chorale in
D minor, and a generated I-V-vi-IV realization, and
`examples/roman-demo.factor` prints the round trips. The source
stays Markdown, the music stays the canonical model, and the
projections ride along (method C: DSL source, image, audio and
ABC out). A failing block shows its error with
the source line number in place, the rest of the document still
renders, and the exit status is 1. Output is deterministic and
readable on iPad Safari; there is no PDF output (print the HTML).
`examples/arietta.md` is the minimal proof: Beethoven's Op.111
Arietta opening (9/16, dotted-eighth pickup, grand staff with
two right-hand voices, checked note for note against the
KernScores Humdrum data) embedded in Japanese prose with the
Doktor Faustus Kretschmar reference, plus the upper voice alone.
Generate it with
`python3 tools/factor-music-md.py examples/arietta.md -o arietta.html`.
The Markdown renderer is a small subset (headings, paragraphs,
lists, blockquotes, rules, other fenced code, inline
code/bold/italic/links), not full CommonMark.

## Lean translation (`factor.lean` vocabulary)

A book-length companion (in Japanese),
『Factor の機械証明：Lean への橋のコンパニオン』, explains how to
prove laws about Factor words through this bridge and check the
translation by differential testing, including where the boundary
lies: [docs/proof-companion/preface.md](docs/proof-companion/preface.md).

An introductory book (in Japanese),
『スタックで考える：Factor による計算の構造』, teaches Factor
through a running music example — stack-effect declarations,
abstraction barriers, state, language abstraction, reading the
machine, and stating and proving laws in every chapter — and
finishes by reading this repository's own vocabularies:
[docs/intro-book/preface.md](docs/intro-book/preface.md).

A prototype translator from Factor to Lean 4, built as Stage 1 of
the design in `LEAN-BRIDGE-DESIGN.md`. It takes word definitions as
strings and produces Lean definitions by symbolic stack execution:
the stack is a list of Lean expressions, shuffle words rearrange it
for free, quotations become lambda expressions, and `map`, `reduce`
and `curry` have dedicated rules. Stack-effect declarations supply
the shape of each definition; a type environment (an assoc from
slot names to Lean types) supplies the types.

| Word | Stack effect | Meaning |
|---|---|---|
| `factor>lean` | `( string types vocabs -- lean-string )` | translate one definition |
| `factor-file>lean` | `( path types -- lean-string )` | translate a whole source file, in order |
| `factor-files>lean` | `( paths types -- lean-string )` | translate several files, sharing one word table |
| `lean-check` | `( lean-string -- errors )` | run Lean on a source string, return its error lines |
| `verify-factor-word` | `( string types vocabs prelude specs -- report )` | translate + verify stated laws (L1) |
| `verify-factor-file` | `( path types prelude specs -- report )` | same, for a whole source file |
| `diff-test-word` | `( string types vocabs prelude cases -- report )` | differential test one definition (L2) |
| `diff-test-file` | `( path types prelude cases -- report )` | differential test a whole source file (L2) |
| `diff-test-files` | `( paths types prelude cases -- report )` | differential test several files (L2) |

Stage 1 covered the whole `music` vocabulary: literals, arithmetic,
`append`/`reverse`, `map`/`reduce`/`curry`/`call`/`dip`/`keep`,
`2array`, `>float` (dropped, keeping rationals exact), the
projections `first`/`second`, and simple `::` locals. Stage 2 added
the shuffle words, comparisons, `min`/`max`/`mod`, `filter`,
`length`/`rest`/`nth`/`cons`/`empty?`, `if`/`when`/`unless` (both
branches executed on the same stack; differing values become
if-then-else), `bi`/`bi@`/`cleave`/`compose`, and element-type
propagation through `List` types. Anything else is reported as an
error naming the word. The generated definitions were checked with
Lean itself: with the Note/Phrase prelude prepended they typecheck,
and the computed values match the hand-written Lean port (for the
music words) and hand-computed values (for a synthetic Stage 2 word
set) exactly. Stage 3 adds layer L1 property verification:
`verify-factor-file` turns stated laws into theorems, tries a
tactic palette (`rfl`, `decide`, `simp` over the generated
definitions, plus Rat zero lemmas) or a spec-supplied tactic, and
counts a law as proved only when its `#print axioms` line shows no
`sorryAx`. At that stage, on the music vocabulary the palette proved
`retro (retro p) = p` and the two unit laws unaided; the singleton
and append laws for `totalDur` need spec-supplied tactics; the
`totalDur`/`up` invariance law was reported unproved — the honest
limit of the palette at the time, with the generated file kept as a
skeleton for manual proofs (an attached induction tactic later
proved it; all 6 music laws now prove). Stage 4 adds layer L2 differential testing:
`diff-test-file` runs each case through the Factor original and
the generated Lean definition and compares canonical renderings
(rationals as n/d, a two-number array as a note, with a "shape"
hint for two-number lists); all 8 music cases and 4 synthetic
Stage 2 cases agree, including the `freqs` cases, whose Factor
side passes through floats and is compared through its decimal
print. Stage 5 extends the subset to `music.forms` and
`music.optimize`: boolean literals, `1array` and data array
literals, `replicate`/`concat`/`<iota>`/`<array>`/`member?`/
`suffix`/`index`/`not`, `call` on a function-typed local, the
typed `call( a -- b )` annotation, and parsing of bodies that use
a vocabulary's private words. At that stage 11 of the 14 forms
words translated (`rest-note?` was out because a rest's pitch is
`f`, which the then-current `Note` model could not type; `rondo`
was recursion and was reported as such; `ostinato` needed a
rational ceiling, absent from core Lean), and the Lean-checked
subsets passed differential tests:
6 forms cases (`rep`, `ternary`, `binary`, `variations`,
`steps`) and 2 optimize cases (`expand-phrase`, `(distinct)`)
all agree. With Stage 5, the roadmap in `LEAN-BRIDGE-DESIGN.md`
was complete. Since then the bridge grew definition-time
verification (`V:`/`V::`, declarations, `verify-factor-vocab`,
dependency pull-in) and a wider pure-computation subset
(structural recursion, tuples as structures, strings as
`List Nat`). The forms vocabulary was split along the rest
boundary on 2026-12-20, when a rest's pitch `f` could not be
typed in the `Note` model; on 2026-12-24 the model gained
`pitch : Option Rat` (none for a rest) and the 5 rest-touching
words were merged back, so `music.forms` again holds all 13
formatters and verifies as a whole (with its `music`
dependency: 22 laws proved, none unproved, 40 differential
cases passed).

## Definition journal and continuous verification (`factor/journal`)

Two consumers of Factor's own `definition-observers`, plus replay
and a proposal gate:

- `factor.journal` records each compilation unit touching project
  vocabularies as one append-only JSON line: sequence, time, hash
  chain, provenance (explicit mark, or inferred from `where` with
  the quality recorded), and each changed definition with its
  source, acquisition route and quality (`exact` /
  `slice-parser` / `slice` / `lossy`). Agent definitions enter
  through `agent-define` / `agent-run-file` with explicit
  provenance. Resuming an existing journal continues the chain;
  a corrupt tail is refused. Several journal objects can record
  simultaneously (own file, prefixes and chain, writes
  serialized by a per-journal lock); the global API drives a
  default journal.
- `factor.journal.verify` queues declared vocabularies touched by
  a unit, debounces, and verifies in a background thread with
  `verify-factor-vocab`, caching by a hash of the whole bridge
  closure. Only regressions (proved/passed names lost) are
  reported. Dependents are re-queued through the bridge's own
  `USING:` closure and marked stale until re-verified;
  `verify-status` shows per-vocabulary state.
- `factor.journal.replay` verifies the hash chain, replays a
  journal prefix into a fresh subprocess for reconstruction
  checking, evaluates branch probes without touching the live
  image, and rolls definitions back to a sequence point (the
  rollback itself is journaled, history is never rewritten).
- `factor.journal.gate` verifies agent proposals in a subprocess
  before stacking them: compile success and, for declared
  vocabularies, no proved/passed regression against the current
  baseline. Human listener definitions stay record +
  verify-after.
- `factor.journal.status` joins a word's current definition,
  referrers in the loaded image (crossref), recent journal
  changes, verification state, and mentioning laws/cases into
  one screen (`word-status` / `word-status.`), with unknowns
  (no journal running, vocabulary never queued) stated.

Known limits are kept in `factor/journal/TODO.md` (the parser
connection for source slicing and the tuple-ised journal with
write lock are done; remaining limits are recorded there).


## Constraint logic and voice-leading generation

Added 2026-12-31, after evaluating SWI-Prolog: the mechanisms
were borrowed, the system was not installed.

- `factor.clp` is a CLP(FD) core prototype: constraints are
  quotations over value arrays, propagation is generalized arc
  consistency, labeling is first-fail, and optimization is
  branch-and-bound over a caller-supplied lower bound
  (`clp-optimize`, `clp-optimize/domains`). Reification
  (`reify`, `bool-and`/`bool-or`, `exactly-k` and friends)
  ties a boolean variable to a constraint holding, which is
  what soft constraints are built from. `clp-explain` explains
  unsatisfiability with a deletion-based subset-minimal core
  (removing any one core constraint makes it satisfiable;
  smallest cardinality is not guaranteed, and domain-only
  conflicts give an empty core). Builders mutate the problem.
  Wide constraints over large domains pay for support search
  by combination enumeration; this is a core, not clpfd.
- `music.clp-voice` is its first consumer and the inverse of
  `music.notation.harmony`: from a chord progression it
  generates movement-minimal four-voice leading under the same
  conventions and verifies the result with `harmony-check`
  (`voice-leading`, demos `vl-demo.` and friends). Inversions
  (figured bass or solver-chosen bass), non-chord tones
  (`voice-leading/nct`: passing, neighbour, escape,
  suspension, retardation, appoggiatura), soft constraints
  (`voice-leading/soft`: leap penalties, common-tone and
  contrary-motion rewards, hard rules staying hard) and
  Japanese failure explanation (`voice-leading/explain`,
  `vl-explanation.`) are included. Optimality is exact with
  respect to the stated rules and objective; choosing the
  rules and weights remains the user's. `vl-score` bridges to
  the notation model with the tonic fixed at C.
- `music.clp-orchestra` is the ensemble counterpart: assign a
  chord progression to instruments ordered high to low (table
  names from `music.notation.orchestrate` with practical
  sounding ranges and the usual transpositions, or custom
  specs with range, transposition and a comfortable band),
  under coverage (root/third/seventh somewhere, fifth
  omissible), no-double pitch classes, an optional per-pc
  balance cap, adjacent no-crossing, bass tone in the lowest
  instrument and tendency resolutions, minimizing movement
  plus reified soft preferences (root doubling rewarded;
  third doubling, outside the comfortable range and spacing
  over an octave penalized; weights in semitones of movement).
  The result carries sounding and written parts and
  harmony-check findings on the sounding score; failure
  explanation reuses the deletion core. Demo: flute, Bb
  clarinet and string quartet over I V7 I IV, objective 14
  (movement 26, penalty -12, one parallel octave between
  doublings reported). The bound (per-instrument cheapest
  line plus soft bound) is admissible, so the optimum is
  exact, but it does not see coverage coupling: wide ranges
  and longer progressions search hard (six chords for the
  demo ensemble took tens of thousands of nodes), so narrow
  each part's band to its role.
- `factor.logic-demo` tries Factor's own `extra/logic`
  (unification and backtracking) on parallel fifths/octaves
  over note facts and transitive vocabulary dependents over
  dependency facts. It is a demo, not a library: the fact base
  is global and replaced on load, there is no tabling or
  indexing, and cyclic dependency facts do not terminate.
  The division of labour: logic for relation queries, CLP for
  generation with domains, propagation and search.

The user manual (Japanese, `docs/manual/`) covers these in
section 3.10. The whole suite is 1,964 tests.

## Capability and failure annotations (factor.caps)

`factor.caps` (2026-12-31 prototype, leaves and project
coverage 2027-01-02) declares what a word needs from the
world and how it can fail, beside its stack effect:

    CAPS: load-score needs file fails not-found io-error ;
    VOCAB-CAPS: needs mutation ;

The checker walks the call graph (nested quotations
included, through unannotated intermediates) and reports
under-declared contracts and ceiling breaches by name.
`factor.caps.leaves` annotates 38 standard-library leaves
(io, files, clock, threads, processes, environment,
randomness, in-place mutation, division/indexing failures);
no project word calls a network or FFI leaf, so none is
annotated. `factor.caps.project` holds generated static
declarations for all 1,884 public words of the 54 main
vocabularies with a needs ceiling each; six vocabularies
(music, music.forms, music.notation.microtonal,
music.notation.percussion, music.notation.pitches,
music.notation.sounding) have an empty ceiling. The
declarations are the contract: reaching a new leaf later
is reported until reviewed and regenerated
(`factor/caps/project/generate.factor`). Limits: unannotated
leaves and tuple-setter mutation are invisible, generic
method targets and dynamic calls are not followed. This is
a declared-contract checker, not effect inference; its
soundness is the honesty of the leaf annotations.

## Property and mutation testing (factor.prop)

`factor.prop` (2027-01-02 prototype) runs the 22 Lean
bridge laws of music (7) and music.forms (15) as seeded
random properties against the real Factor words, with
rest-bearing generated phrases and greedy shrinking of
counterexamples. On its first run six laws failed
whenever a phrase contained a rest: transpose-note
multiplied f by the ratio and raised, while the Lean
model (pitch as Option Rat) defines a rest transposing
to itself; transpose-note now matches the model; freq-of likewise
returns f on a rest (law_freqOf_rest), and freqs maps
rests to f.
`factor.prop.mutate` applies 39 single-token mutants
(operator swaps, constant changes, dropped words) to
shadow copies of music.factor and forms.factor and runs
the unit tests plus the properties against each. The
first run left 6 survivors (freq-of, freqs, the
transposition ratio, the canon delay, ostinato ceiling:
the length-only laws could not see wrong values); four
extra value properties killed all 39 (2 by compile
error, 8 by unit tests, 29 by properties alone). A full
mutation run takes about 30 seconds and is not part of
the unit suite. Limits: two vocabularies, single-token
mutants, equivalent mutants appear as survivors needing
reading, and shrinking is schema-free.


## The event model (Turkish March example)

Real scores need rests, chords, and several voices, so the full-piece
example uses events: `{ start midi dur }` in ticks (384 ticks = one
quarter note), grouped into bars, bars into 8-bar phrases. The
combinators assemble the score:

- `seq` joins phrases, `par` overlays the right- and left-hand voices
- `voice-events` / `score-events` flatten the structured score into an
  absolute event list, which `main` prints — ready to feed to any
  synthesizer or MIDI writer

The piece is Mozart's *Rondo alla Turca* (Piano Sonata No. 11, K. 331,
3rd movement), all 128 bars, 1,614 notes. Its event output was verified
to match the source score's note set exactly. The MP3 was rendered from
the program's own output at quarter = 112 with a simple harmonic
synthesizer (right hand slightly louder than left).

## Running

Requires Factor 0.102 (also verified on 0.100).

Run every test suite (each vocabulary loaded before testing, in
its own process, with test counts; plus the Lean algebra check
and pitch-word regeneration) with:

```sh
./run-tests.sh
```

```sh
# core vocabulary tests: in the Factor listener, add this directory
# as a vocabulary root, then run the test suite
factor -run=listener
USING: tools.test vocabs.loader ;
"/path/to/factor-music-words" add-vocab-root
"music" test
"music.forms" test
"music.optimize" test
"music.midi" test
"music.musicxml" test
"music.abc" test
"music.scor" test
"music.notation.model" test
"music.notation.tuning" test
"music.notation.pitches" test
"music.notation.microtonal" test
"music.notation" test
"music.notation.lilypond" test
"music.notation.sounding" test
"music.notation.forms" test
"music.notation.musicxml" test
"music.notation.midi" test
"music.notation.from-events" test
"music.notation.from-musicxml" test
"music.notation.abc" test
"music.notation.emit" test
"factor.lean" test
"factor.journal" test
"factor.journal.verify" test
"factor.journal.replay" test
"factor.journal.gate" test
"factor.journal.status" test
"factor.logic-demo" test
"factor.clp" test
"music.clp-voice" test
"factor.caps" test
"factor.caps.project" test

# examples are standalone scripts
factor examples/demo.factor
factor examples/turkish-march.factor   # prints start/midi/dur per note
factor examples/canon-demo.factor      # prints the voices' pitch/dur pairs
factor examples/rondo-demo.factor
factor examples/notation-demo.factor        # prints LilyPond + sounding events
factor examples/notation-canon-demo.factor  # notation-level round
factor -roots=$PWD examples/renotation-demo.factor  # LilyPond file + MATCH verdicts
factor -roots=$PWD examples/musicxml-roundtrip-demo.factor  # MusicXML round-trip MATCH
factor -roots=$PWD examples/musicxml-import-demo.factor    # MusicXML notation import MATCH
factor -roots=$PWD examples/abc-roundtrip-demo.factor  # ABC round-trip MATCH
factor -roots=$PWD examples/turkish-march-full-notation.factor  # full score, MATCH + JI MIDI
factor -roots=$PWD examples/emit-demo.factor  # emit program, eval, MATCH + sizes
factor -roots=$PWD examples/emit-factored-demo.factor  # shared definitions, size table
factor -roots=$PWD examples/tuning-analysis.factor  # tuning tables + comma analysis
factor -roots=$PWD examples/lyrics-transposing-demo.factor  # lyrics + transposing, MATCH
factor -roots=$PWD examples/bach-chorale-notation.factor  # SATB chorale + lyrics, MATCH
factor -roots=$PWD examples/dvorak-quartet-notation.factor  # string quartet, MATCH
factor -roots=$PWD examples/mozart-kv488-notation.factor  # orchestra, MATCH
factor -roots=$PWD examples/schubert-heidenroeslein-notation.factor  # voice+piano song, MATCH
factor -roots=$PWD examples/mendelssohn-gondellied-notation.factor  # piano solo, MATCH
```

## Credits and references

- **Created with Muse.** All of the code in this repository — the
  `music` vocabulary, its tests, the examples, and the verification
  that the Turkish March program's events match the source score —
  was written and checked on 2026-11-24 in conversation with Muse,
  Meta's personal AI agent. The `music.forms` formatters, their
  demos, and the `music.optimize`, `music.midi`, `music.musicxml`,
  `music.abc` and `music.scor` vocabularies followed on 2026-11-25.
- **Originating idea:** Sandy Maguire, "An Overview of an Ambitious
  Music Project", *Reasonably Polymorphic*, 2026-11-02 —
  <https://reasonablypolymorphic.com/blog/music-overview/>
  The post sets out to build a constructive theory of music as a
  Haskell combinator library, under three desiderata: express any
  music without assuming 12 pitch classes or harmonic function; make
  it easy to get good results through musically meaningful
  combinators; and make understanding the system teach you something
  about music. This repository is a small experiment in whether the
  same approach works in Factor.
- **The lineage that post draws on:**
  - Simon Peyton Jones, Jean-Marc Eber, Julian Seward, "Composing
    Contracts: An Adventure in Financial Engineering" (ICFP 2000) —
    <https://www.lexifi.com/pdf/contracts.pdf>
  - Brent Yorgey et al., *diagrams*, a declarative vector-graphics
    combinator library in Haskell — <https://diagrams.github.io/>

## Licenses

- Code: MIT (see `LICENSE`).
- Mozart's composition is public domain. The Turkish March score data
  comes from the [Mutopia Project](https://www.mutopiaproject.org)
  edition (typeset by Rune Zedeler and Chris Sawer), which is also
  public domain.

---

日本語: Haskell のコンビネータライブラリのような「音楽をコンビネータで
構成する」試みを、連結型言語 Factor で実装した小さなライブラリと実例。
`examples/turkish-march.factor` はモーツァルト「トルコ行進曲」全曲
（128小節・1,614音）をこの仕組みでプログラムしたもので、出力イベントが
原譜の音符と完全一致することを検証済みです。`music.forms` はカノン、
ロンド（ABACA）、三部形式、変奏、オスティナートなどの定型形式を
組み立てるフォーマッタ集で、「フレール・ジャック」の4声輪唱と
ロンドのデモ付きです。`music.optimize` は繰り返しの自動検出と
ファクタリングを行う最適化ワード集で、トルコ行進曲の手作業の
最適化を自動で再現できます。`music.midi` は Standard MIDI ファイルを
読み込み、トラックを音符イベントの配列や小節単位のスコアに変換する
入力層で、MIDI → 最適化プログラムの全経路をトルコ行進曲で検証済みです。
`music.musicxml` は MusicXML（score-partwise）を読む入力層で、タイの
結合、和音、backup/forward による複数声部にも対応し、同じイベント
モデルに変換します。`music.abc` は ABC記譜法を読む入力層で、調号
（長調・短調・各旋法）、小節内のみ有効な臨時記号、連符、ブロークン・
リズムに対応し、反復記号は1番・2番カッコを含めて展開します。
`music.scor` は SCORE のテキスト形式 PMX を読む入力層です。SCORE は
スタンフォード大学の Leland Smith が作った楽譜浄書システムで、1967年に
MUSIC V の入力言語として始まり、1971年にはコンピュータで浄書された
最初の全曲作品を生み、1987年から2013年の最終版まで商用製品として
Schott 社など多くの出版社の版を支えました。CCARH をはじめ研究機関には
SCORE で浄書された膨大な楽譜コーパスが残っており、それを再利用できる
ことがこの入力層の有用性です。ただし SCORE のデータは論理的ではなく
図形的（音符＝ページ上の水平位置・五線上の位置・長さ）なので、本
ボキャブラリが音高（音部記号・調号・P5 に詰め込まれた臨時記号から）と
時刻（小節内の位置の順序から）を再構成してイベントモデルに変換します。
利用方法の提案：SCORE 本体の PMX コマンドか、オープンソースの
scorelib でバイナリ（.MUS/.PAG）を PMX に変換し、`scor-file>score` で
読み、`emit-optimized` のプログラムとして保存するのが、アーカイブの
活用に適します。検証は Wikipedia の SCORE 記事に掲載された実データ
（バッハ BWV 847 フーガ主題）で、臨時記号まで含めて一致しました。
`factor.lean` は Factor のワード定義（文字列）を Lean 4 の定義に
変換する試作ボキャブラリで、設計書 `LEAN-BRIDGE-DESIGN.md` の
Stage 1 です。スタックを「Lean の式の列」として記号的に実行し、
シャッフル語は並べ替え、quotation は λ式、`map`/`reduce`/`curry`
は専用規則で変換します。型はスタック効果のスロット名への型環境で
補います。Stage 1 では `music` ボキャブラリの全ワードが変換でき、
生成した定義は Lean 自身で型検査を通し、Frère Jacques の計算値が
手書きの Lean 移植と一致することまで確認しました。Stage 2
（2026-12-03）でシャッフル語、比較・min/max/mod、filter、
length/rest/nth/cons/empty?、if/when/unless、bi/bi@/cleave/compose、
List 型を通じた要素型の伝播を追加し、合成ワード24個でも生成定義の
型検査と計算値の一致を確認しました。対象外のワードは
誤変換せず、名前を挙げてエラーにします。
Stage 3（2026-12-03）では L1 仕様検証（定理生成＋戦術パレット＋
#print axioms による sorryAx 検査）、Stage 4（同日）では L2 差分
テスト（同じ入力を Factor 原版と生成 Lean 定義の両方で実行して
正準形で比較）を追加しました。Stage 5（同日）では対象を
music.forms / music.optimize の部分集合へ広げ、真偽リテラル、
1array、replicate/concat/<iota>/<array>/member?/suffix/index/not、
関数型ローカルへの call、複数ファイルを1つのワード表で変換する
factor-files>lean と diff-test-files を追加しました。forms は
14語中11語が変換可能で（rest-note? は休符の pitch が f で型付け
できないため、rondo は再帰、ostinato は有理数の天井が core Lean
に無いため、いずれも対象外）、Lean 検査対象の部分集合は差分
テスト6件＋optimize 2件が全件一致しました。これで設計書の
Stage 1–5 は全工程完了です。
証明の意味については、マニュアル3.10節「証明の意味」が正本です。
要旨は、法則の証明は翻訳された Lean 模型の性質であって
Factor 実行そのものの保証ではなく、生成や型検査の通過だけでは
証明にならず、型宣言・模型・差分テストの入力選びは信頼して置く
前提であって証明ではなく、差分テストは選んだ有限個の入力での
一致だけを確かめる、ということです。
`factor-js` ブランチ（2026-12-03〜04）では、Factor のサブセットを
ブラウザ上の JavaScript で実行する実験を行いました。BigInt による
厳密な有理数と `::` ローカルを備えた依存なしのインタプリタ
`js/factor.js` が、本物の .factor ソースをそのまま読み込んで実行
します。music の全13語と music.forms の全語が動作し、トルコ行進曲は
Factor 原版と順序まで一致する1,614イベントを生成します。
`js/index.html` は単一ファイルのデモページで、ソースの編集・実行と
WebAudio によるトルコ行進曲の再生ができます。あくまでサブセット
（基本語は約80語、タプル・ハッシュテーブル・汎用語・FFI はなし）で、
入力層（midi/musicxml/abc/scor）の JS 移植はしていません。
記譜 DSL（2026-12-13）では、入力層とは逆向きの著述と出力を
追加しました。音高は幹音位置・半音位置・純正律の周波数比の
三つ組で、音程も同じ形のため移調・合成・異名書き換えが成分ごとの
演算になります。音名ワードは主音と調律表の文脈で比を解決し、
同じ引用を別の主音・コンマ配置で再実行できます。楽譜モデルから
LilyPond テキストへの描画射影と、タイ融合・連符倍率・繰り返し
展開を含む発音射影を持ち、形式フォーマッタも記譜レベルへ
持ち上げました（厳格カノンと調性カノンの差が純正律通りに出ます）。
デモ2件は LilyPond 2.24 で PDF までコンパイル確認済みです。
MusicXML は記譜モデルへの逆向き入力
（`music.notation.from-musicxml`）も持ち、綴り・声部・小節・
記号を保って読み戻します。比はファイルに無いため、最初の調号の
主音の下で triadic 調律表から再導出します。トルコ行進曲全曲の
往復で発音（右手801・左手623）・綴り・LilyPond 出力が一致する
ことをデモで検証済みです。楽譜モデルから著述 DSL のプログラムへ
戻す出力（`music.notation.emit` の `score>factor-program`）も
持ち、評価すると等しい楽譜を再構成し、再出力はバイト単位で
一致します。トルコ行進曲全曲では30,621バイト・406行、
繰り返しを畳んだ後では29,733バイト・375行で、発音・綴り・
LilyPond の一致をデモで検証済みです。共通部分を定義に括る
`score>factor-program/factored` では、声部内・声部間を問わず
繰り返すイベント列を `phrase-N` 定義にして `%` で差し込みます。
移調して戻る列はパラメータ化定義を共有します。厳密移調は
音程パラメータ（`fifth-interval phrase-1 %`）、調性移調
（alter と調律表からの偏差を保って幹音だけずらす、模倣対位法の
形）は dstep パラメータ（`4 phrase-2 %`）で、実行時は
`music.notation.forms` の `transpose-events`／
`diatonic-transpose-events` が再構成します。トルコ行進曲は
14,659バイト・243行（定義28件）まで縮みます。畳んでから
括ると29,614バイトで、繰り返しが repeat 本体の中に隠れて
見えなくなる分だけ不利です。移調模倣が中心のバッハも、
動機とゼクエンツ音型の調性定義2件で4,740バイトから
4,467バイトに縮みます。2曲目の実証として
バッハ「インヴェンション第1番」BWV 772（Mutopia 版、CC BY-SA
3.0）も変換し、発音（右手240・左手218）・MusicXML 往復・
emit 往復・純正律 MIDI 読み戻しが一致し、LilyPond は警告ゼロで
コンパイルできます。装飾記号 prall／mordent／turn／trill と
arpeggio を記号として追加しました（演奏実現はしません）。
左手声部が9小節目の途中でト音記号へ変わる箇所は、小節頭の
音部記号変更しか持たない現モデルの不足として記録しています。
3曲目の実証としてバッハのコラール「O Haupt voll Blut und
Wunden」BWV 244（Mutopia 版 dwb、組版は公有）も著述 DSL で
書き、SATB 4声部・歌詞2節・弱起・フレーズ末フェルマータで
検証しました（発音255件、MusicXML 往復は歌詞含め一致、emit
6,033バイト／factored 5,595バイト）。ニ短調ですが主音文脈は
平行調のヘ長調・triadic で、終止のヘ長調三和音・ニ短調主和音・
イ長調属和音がすべて正確な比になります。歌詞のタイなし
メリスマ5箇所のため、lyric-line に "_" 継続スロットを
追加しました。
調律表は triadic／fifth-chain に加え、septimal（7-limit：
Eb 7/6、F# 7/5、Gb 10/7、Bb 7/4）と meantone（四分コンマ
ミーントーン、五度 5^(1/4) を有理数 643/430 で近似、誤差
+0.000065セント）を名前で登録しました。music.notation.analysis
で同じ綴りを各表で再解決し、4曲の垂直和音の純正比からの
偏差と正確な三和音数を測った結果が TUNING-ANALYSIS.md です。
合奏の譜表束ね（ensemble-group）も実装しました。
`bracket-group`／`brace-group`／`choir-group`／
`make-ensemble-group` が複数パートを1システムに束ね
（入れ子で管弦楽のセクションも可）、描画の束ねと
MusicXML のパートを分離します。LilyPond は入れ子の
StaffGroup／ChoirStaff、MusicXML は part-group の下に
個別パート、ABC は束ねを落とし、emit は往復します。
ドヴォルザーク四重奏の総譜は bracket-group 一つで出ます。
パート譜抽出（music.notation.parts）も実装しました。
譜表・譜表グループに `"Flute" named` でパート名を宣言し、
`extract-part`（束ねを通したパート番号）／`extract-part/named`
（パート名、または束ね名でセクション全体）／`extract-staff-part`／
`extract-voice-part`（共有譜表から1声部）で単独の楽譜に
切り出します。ヘッダ・記譜調・拍子・弱起を保ち、パート名が
副題になり、全小節休符は LilyPond で `R1*4` の数え付き
複数小節休符に圧縮されます（調号・拍子変更はランの頭に印刷、
テンポ・リハーサル記号・弱起小節は圧縮を切ります）。移調
パートは記譜音高のまま実音で鳴り、他パートが宣言した
拍子変更・ジャンプ記号・テンポ記号もパートへ統合されます。
設計は NOTATION-DESIGN.md にまとめています。
Meta社のMuseが作成しました。
発想の元は Reasonably Polymorphic の記事「An Overview of an Ambitious
Music Project」です（リンクは上の Credits and references を参照）。
