# Changelog

All notable changes to Factor Music Words are recorded here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Fail-closed Lean bridge (LemmaSwift item 3): defining
  forms outside the translated subset (`GENERIC:`, `M:`,
  `MACRO:`, …) are named errors instead of being silently
  dropped by the definition splitter; variable quotations
  with a declared function type translate in
  `call`/`map`/`filter`/`reduce` (domain mismatch and
  `curry` through a variable quotation are named errors,
  previously unnamed crashes); `LEAN-EXCLUDE:` declares
  explicit scope with reasons (stale exclusions error),
  and every verification report carries a `scope` key
  (translated words, excluded words with reasons, tuples).
  `music.optimize` now verifies `segments` (1 law, 1 case)
  with its other 14 words explicitly excluded.

- Constraint logic prototype (`factor.logic-demo`): Factor's
  `extra/logic` tried on parallel fifths/octaves plus clean
  voices over note facts, and transitive vocabulary dependents
  over dependency facts. A demo, not a library: no tabling, so
  cyclic dependency facts do not terminate.
- Finite-domain constraint solver (`factor.clp`): a CLP(FD) core
  with generalized arc consistency propagation, first-fail
  labeling, branch-and-bound optimization over a caller-supplied
  lower bound, reification for soft constraints, and
  deletion-based failure explanation (subset-minimal core).
- Voice-leading generation (`music.clp-voice`): the inverse of
  `music.notation.harmony` -- movement-minimal four-voice
  leading from a chord progression under the same conventions,
  verified with `harmony-check`; inversions, non-chord tones,
  soft constraints and failure explanation included.
- Capability/failure annotations (`factor.caps`): `CAPS:`
  declarations beside the stack effect, checked through the
  call graph against per-vocabulary ceilings. Standard-library
  leaves are annotated in `factor.caps.leaves` (38 leaves);
  generated declarations cover all 1,886 public words of the
  54 main vocabularies in `factor.caps.project`, six of them
  with an empty ceiling. Unannotated leaves and setter
  mutation remain invisible: a declared-contract checker, not
  effect inference.
- freq-of returns f on a rest, matching the Lean Option
  Rat model (law_freqOf_rest plus a differential case;
  music 7 proved / 9 cases, music.forms 22 / 23 with
  dependencies). CI actions bumped to checkout v7 /
  cache v6 (Node 24), clearing the Node 20 deprecation.
- Property testing (`factor.prop`): the 22 Lean laws of
  music and music.forms as seeded random properties with
  shrinking. First run found transpose-note raising on
  rests where the Lean model defines rest-transposition
  as identity; fixed, with regression tests.
- Mutation testing (`factor.prop.mutate`): 39 single-token
  mutants of music/music.forms on shadow copies. First
  run 33 killed, 6 survived; four extra value properties
  killed all 39 (compile 2, unit tests 8, properties 29).
- Orchestration assignment (`music.clp-orchestra`): assign a
  chord progression to an ensemble (sounding ranges, transposing
  instruments, coverage, doubling rules, balance cap, no
  crossing, tendency resolutions) minimizing movement plus
  reified soft preferences (root doubling rewarded; third
  doubling, uncomfortable range and wide spacing penalized),
  with written pitches, harmony-check findings and failure
  explanation. Demo: flute, Bb clarinet and string quartet
  over I V7 I IV, objective 14 (movement 26, penalty -12).
  The bound does not see coverage coupling, so wide ranges
  and long progressions search hard.
- Differential conformance coverage: cases name the laws
  they instantiate under a "laws" key, and
  law-case-coverage / law-case-coverage. report the
  law-to-case table (unknown tags reported, never
  ignored). All 22 music/music.forms laws now have a
  tagged case (40 cases total, rests and edge inputs
  first; music 7 proved / 14 cases, music.forms 22 / 40
  with dependencies). Coverage is instantiation, not proof.
- Test suite grows to 1966 tests.

## [0.1.0] - 2026-12-16

First tagged release. It fixes, as one version, the state reached on
2026-12-16: a phrase-level combinator library, a full notation DSL
with just-intonation tuning, composition support, a composition
editor, and Lean-verified algebra, validated end to end on complete
pieces including the co-composed night piece 「夜の窓辺」.

### Added

- Core phrase model (`music`): notes as exact rational
  `{ pitch-ratio duration-in-beats }` pairs, with `seq`, `par`, `up`,
  `augment`, `retro` and friends.
- Form formatters (`music.forms`): canon, rondo, ternary, binary,
  variations, ostinato, sequence, repetition and rests.
- Automatic factorization (`music.optimize`): factor repeated bars and
  phrases out of a score and emit the factored program; expansion is
  verified identical to the original events.
- Input layers into the event model: MIDI (`music.midi`), MusicXML
  (`music.musicxml`), ABC (`music.abc`) and SCORE/PMX (`music.scor`).
- Notation DSL (`music.notation`): authoring words for pitches
  (315 generated pitch words, 252 quarter-tone words), durations with
  inheritance, chords, voices, staves and piano staff, bars with
  pickup, tuplets, grace notes, ties, slurs and other marks, dynamics
  and hairpins, ottava, repeats with volta endings, D.C./D.S./Coda/
  Fine jumps, and mid-score key-signature, meter and clef changes.
  Cross-staff voices and mid-bar clef changes are supported.
  Lyrics, transposing instruments, part extraction with cue notes,
  and ensemble staff grouping are modelled.
- Just-intonation tuning: pitch as step/semitone/ratio, spelling kept
  absolute, accidental display derived from key and bar history,
  degree-based tuning tables under a tonic context (triadic,
  fifth-chain, septimal and meantone variants), comma marks, and
  anchored retuning that moves the tuning anchor at bar boundaries
  (a dominant seventh closes 4:5:6:7 in septimal tuning).
- Projections from the notation model: LilyPond text (including a
  cents-annotated variant), sounding events, MusicXML (including
  `.mxl`, round-trip verified on a public corpus of 244 files), ABC,
  MIDI with pitch bend for exact ratios, and back to a Factor DSL
  program (`music.notation.emit`, including factored emission with
  parameterized transposed variants). Per-projection information
  loss is documented in `CORRESPONDENCE.md`.
- Notation-level form formatters (`music.notation.forms`), repeat
  folding, and re-notation transforms: retrograde, augmentation /
  diminution and inversion (strict and spelling variants).
- Converters back into the notation model from event bars
  (`music.notation.from-events`) and from MusicXML
  (`music.notation.from-musicxml`, round-trip verified).
- Performance layer: dynamics to velocity, hairpin interpolation,
  accent boosts, staccato shortening, fermata stretch, pedal,
  ornament realization (prall, mordent, turn, trill, arpeggio;
  on-beat Baroque convention, neighbours resolved through the tuning
  table), string programs, breath, phrase shaping, swing and
  humanize, and a tempo map (metronome marks, rit./accel., a tempo).
- Validation with error/warning severity and positions
  (`validate-score`).
- Composition support: motive development candidates, harmony and
  just-intonation checking with Markdown check blocks, Roman-numeral
  analysis (`music.notation.roman`, including cadence detection and
  progression input such as `ii7 V7 I`), accompaniment/texture
  generation from a harmonic skeleton (`music.notation.accompaniment`,
  10 textures), and form-skeleton generation
  (`music.notation.form-plan`: binary, ternary, rondo, sonata and
  other plans with per-section harmonic skeletons).
- Markdown embedding: notation, tuning-analysis and audio blocks in
  composition notes, with FluidSynth generation-side rendering
  (MuseScore_General) and a synth fallback.
- Composition editor: a Muse Space version and a standalone version
  runnable outside Muse (`composition-editor/standalone/`), with
  phrase proposals, manual Factor DSL and ABC editing, development
  support, audition (including a Karplus-Strong string model with
  pedal), and score PDF/HTML output. Body-to-Space data sync
  generates the editor's music data from Factor constants.
- Graph book: an overview and introduction bound as a spine over an
  evidence graph, projected to HTML, PDF and an Obsidian vault.
- Lean verification: 55 theorems, sorry-free, covering
  interval-algebra laws, the tuning table as a section of the
  spelling lattice with the syntonic comma in its kernel, and
  composition algebra (accompaniment, anchor, form/roman degrees,
  meantone bound); plus the `factor.lean` Factor-to-Lean translator
  (subset) with differential tests.
- Examples, including six complete validation pieces verified
  event-for-event against their sources, and 「夜の窓辺」, a piano
  night piece co-composed with the tools.
- `run-tests.sh`: runs every vocabulary suite in its own Factor
  process (loading the vocabulary first, which `tools.test` requires),
  counts the tests, fails on zero, and checks generated pitch words
  and the Lean proofs. 1030 unit tests pass at this release.
- Continuous integration (`.github/workflows/tests.yml`) running
  `run-tests.sh` on Factor 0.100.

### Known limitations

- Projection-specific information loss is documented in
  `CORRESPONDENCE.md`, which is the source of truth.
- Accompaniment generation produces one voice; the countermelody
  texture uses chord tones stepwise only (no non-chord tones).
- The standalone composition editor has no authentication and
  assumes local use; its data is not shared with the Space version.
- Listening feel of generated audio is unverified in places.

[0.1.0]: https://github.com/hengsu/factor-music-words/releases/tag/v0.1.0
