# Projection correspondence / loss table

What each projection of the notation model (`music.notation`)
keeps, transforms, or loses, feature by feature. This file is
generated from the structured data in `tools/correspondence.py`
(the single source); edit there and regenerate with
`python3 tools/correspondence.py > CORRESPONDENCE.md`.
`./run-tests.sh` fails if this file differs from the generator.

How to read it:

- Rows are model features; columns are projections. Out columns
  are model -> file/text/events. In columns are file -> model,
  except ABC in, which is the `music.abc` event importer
  (the `music.musicxml` event importer is likewise separate
  from the MusicXML in column, which is `musicxml>notation-score`): it
  produces `{ start midi dur }` events, not a notation score,
  so notation detail cannot survive it by construction.
- `exact` survives as itself; `transformed` survives in another
  form (expanded, realized, merged, re-derived); `lossy` partly
  survives; `dropped` does not appear / is not read; `throws`
  refuses rather than approximating.
- MIDI / performance is `score>midi-bytes` with the performance
  layer on (the default); the plain export
  (`score>midi-bytes-with` with `f`) ignores expression marks,
  ornaments, and tempo marks, at fixed velocity 80.
- emit is `score>factor-program`: exact means evaluating the
  program rebuilds an equal score. What has no exact authoring
  form (unknown tuning-name or mark kind, unreproducible mark
  value, unknown bar attribute) throws instead of approximating.
- sounding is `>sounding`: `{ onset-beats ratio beats }` events.
- Markdown embedding is `tools/factor-music-md.py`: a LilyPond
  staff image, performed audio (`score>performance-events`),
  an ABC text block, and the original DSL source kept verbatim
  in a collapsible element. The cell describes the rendered /
  audible form; the authored feature is always recoverable from
  the kept DSL source.
- MusicXML in/out were hardened against a 244-file public
  corpus on 2026-12-15 (LilyPond test suite + W3C examples,
  OpenScore Lieder and Orchestra samples; manifest in
  `tools/musicxml-corpus.md`, harness
  `tools/musicxml-corpus-check.factor`): every file imports,
  re-exports and re-imports; sounding still differs after the
  round trip in 16 files, spelling in 2, mark-kind multisets
  in 52 (mostly small count differences from split durations,
  spacer padding and chord/grace mark placement).
- Adding a mark kind or projection: add/extend rows in
  `tools/correspondence.py` (the test suite checks every
  `known-mark-kinds` entry is covered), regenerate, and point
  README / NOTATION-DESIGN / HELP at this table instead of
  restating losses.


## Pitch, spelling, tuning

| feature | LilyPond out | MusicXML out | MusicXML in | ABC out | ABC in | MIDI / performance | emit | sounding | Markdown embedding |
|---|---|---|---|---|---|---|---|---|---|
| exact ratio (just intonation) | **lossy** — spelling only; opt-in cents markup annotates deviation | **dropped** — spelling only | **lossy** — re-derived, triadic table under the part's written key; a spelling outside the table falls back to the natural degree times (25/24)^alter | **dropped** | **dropped** — MIDI note numbers | **lossy** — nearest note + pitch bend (error about 0.012 cents max) | **exact** | **exact** — ratio normalized to tonic = 1 | **transformed** — audio synthesized at exact ratios; image/ABC spelling only |
| spelling (step / alter / octave) | **exact** — absolute Dutch names | **exact** — step/alter/octave | **exact** | **exact** — accidental state machine (key + bar memory) | **lossy** — collapses to MIDI number; enharmonics merge | **dropped** — note number only | **exact** | **dropped** — ratio only | **transformed** — staff image + ABC text; DSL source kept |
| quarter-tone spelling (microtonal) | **exact** — ih/eh/isih/eseh suffixes | **exact** — alter +-1/2, +-3/2 | **exact** | **throws** — rather than rounding | **dropped** — no quarter-tone accidentals read | **transformed** — bend realizes the ratio; spelling lost | **exact** — microtonal pitch words | **exact** — ratio | **throws** — the ABC block fails, so the whole block errors |
| tuning table + tonic context | **lossy** — key signature from tonic/mode only | **lossy** — key fifths/mode only; table name lost | **lossy** — triadic assumed; tonic from initial key | **lossy** — K: tonic/mode only | **lossy** — K: drives accidentals; no tonic context | **transformed** — ratios realized; table name lost | **exact** — context set in program; unknown tuning-name throws | **transformed** — normalized by the tonic ratio | **transformed** — analysis fence recomputes per table |
| reference pitch (A4 anchor) | **dropped** | **dropped** | **dropped** — reset to 440 | **dropped** | **dropped** | **exact** — frequency anchor | **exact** | **dropped** — ratios are relative | **exact** — audio anchor |
| comma deviation from the table | **lossy** — only as rounded cents markup, opt-in | **dropped** | **lossy** — re-derivation erases it | **dropped** | **dropped** | **transformed** — carried by the bend | **exact** — comma-up/down, else explicit pitch construction | **exact** — inside the ratio | **transformed** — audible in audio; invisible in image |

## Rhythm and structure

| feature | LilyPond out | MusicXML out | MusicXML in | ABC out | ABC in | MIDI / performance | emit | sounding | Markdown embedding |
|---|---|---|---|---|---|---|---|---|---|
| notated durations and dots | **exact** | **transformed** — divisions 1920/quarter, type + dots to 1024th; a nonstandard duration is split into tied standard pieces (rests in sequence) | **exact** | **exact** — lengths against L:1/8 | **transformed** — ticks, 384/quarter | **transformed** — ticks 960/quarter, rounded (exact to 64ths/triplets) | **exact** — duration words, dur for the rest | **transformed** — beats, tuplets scaled, ties merged | **transformed** — staff image + ABC text; DSL source kept |
| tuplets, nested (tuplet-group) | **exact** — nested \tuplet | **transformed** — numbered tuplet notations; combined time-modification | **lossy** — nested tuplets return as one combined group | **lossy** — nested flattened to runs of equal combined scale | **transformed** — scaled ticks; grouping lost | **transformed** — timing only | **exact** | **transformed** — real time scaled | **transformed** — staff image + ABC text; DSL source kept |
| grace notes (grace, acciaccatura, appoggiatura) | **exact** — \grace / \acciaccatura / \appoggiatura | **lossy** — grace element, slash for acciaccatura; appoggiatura not distinguished from plain grace | **lossy** — plain grace returns as plain grace, so appoggiatura distinction is lost | **lossy** — {..}, {/..} for acciaccatura; appoggiatura becomes plain grace | **dropped** — skipped | **dropped** — excluded, marks on them ignored | **exact** | **dropped** — excluded (a spacer repays stolen time) | **transformed** — in image/ABC; silent in audio |
| ties (tie), incl. chord heads | **exact** — ~ per head | **exact** — tied per head | **transformed** — event-level chord tie returns as per-head ties | **exact** — also inside chords | **lossy** — merged into duration; ties inside chords not read | **transformed** — merged, not rearticulated | **exact** | **transformed** — merged per chord head | **transformed** — staff image + ABC text; DSL source kept |
| repeats (plain count, volta endings, nested) | **exact** — \repeat volta + \alternative | **exact** — repeat/ending barlines with times | **transformed** — repeat-section rebuilt; part-wide, so every voice gains it; discontinue endings and empty ending numbers are read | **lossy** — other than 2 playings / 2 endings, empty ending, or nested: written out, sounding kept | **transformed** — expanded, endings honoured; structure lost | **transformed** — expanded | **exact** | **transformed** — expanded with alternatives | **transformed** — staff image + ABC text; DSL source kept |
| jumps (segno, coda, fine, to-coda, D.C./D.S.) | **exact** — segno/coda marks + textEndMark, once per staff | **exact** — directions + sound element, once per part | **exact** — signs and instruction words read back | **transformed** — !segno!/!coda! + quoted annotations | **dropped** — annotations skipped | **transformed** — performance plan expanded (jump once, no con replica) | **exact** | **transformed** — performance plan expanded | **transformed** — staff image + ABC text; DSL source kept |
| pickup (partial first bar) | **exact** — \partial in every staff | **exact** — implicit measure | **exact** | **dropped** — declaration lost; short first bar remains | **transformed** — short bar of events | **transformed** — timing only | **exact** | **transformed** — onsets | **transformed** — staff image + ABC text; DSL source kept |
| meter and mid-score meter change | **exact** — \time once per staff, score-wide | **exact** — attributes/time in every part | **exact** | **exact** — [M:..] in every voice | **dropped** — meter changes ignored | **exact** — time-signature meta at the change | **exact** | **dropped** — beats only | **transformed** — staff image + ABC text; DSL source kept |
| key signature and mid-score key change | **exact** — \key once per staff | **exact** — attributes/key incl. fifths beyond +-7 (double-sharp/flat signatures); accidental defaults reset | **exact** — fifths beyond +-7 read; tonic context does not move | **exact** — [K:..] | **transformed** — [K:..] changes accidental state | **exact** — key-signature meta at the change | **exact** | **dropped** — ratios unchanged | **transformed** — staff image + ABC text; DSL source kept |
| clef and clef change (bar-head and mid-bar) | **exact** — \clef at its position, mid-bar included | **exact** — attributes/clef incl. french/tab/percussion/none, mid-measure included | **lossy** — mid-measure clef returns as a marker; C5 returns as baritone (F3 on export) | **transformed** — [V:n clef=..] at its position | **dropped** — clef changes ignored | **dropped** — no clef in MIDI | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| cross-staff voice (staff-change) | **exact** — named staves + \change Staff | **transformed** — current staff number on each note | **lossy** — non-overlapping voice number returns as staff-change; overlapping stays a separate voice | **lossy** — target staff's clef follows the voice; the move is lost | **dropped** — voices are flat | **dropped** — one track per voice | **exact** | **transformed** — one voice, ties/spans continue | **transformed** — staff image + ABC text; DSL source kept |
| ottava spans (ottava-start/end) | **exact** — \ottava; notes entered at sounding pitch | **transformed** — displayed pitch + octave-shift direction | **exact** | **dropped** | **dropped** — decorations skipped | **transformed** — sounds at written ratio; span lost | **exact** | **transformed** — pitch exact; span lost | **transformed** — staff image + ABC text; DSL source kept |

## Staves, grouping, parts

| feature | LilyPond out | MusicXML out | MusicXML in | ABC out | ABC in | MIDI / performance | emit | sounding | Markdown embedding |
|---|---|---|---|---|---|---|---|---|---|
| voices and stem direction | **exact** — << { } \\ { } >>; stem slot prints in cross-staff groups, with rest direction | **transformed** — voice numbers + stem element, backup between voices | **transformed** — voices rebuilt via backup/forward; a voice absent from a measure, or stopping short of a meter-full measure, is padded with a spacer rest | **lossy** — voices flatten to V:1..n; stem direction dropped | **transformed** — one event voice per V: | **transformed** — one track per voice | **exact** | **lossy** — merged sorted by onset; voice identity lost | **transformed** — staff image + ABC text; DSL source kept |
| staff-group (piano grand staff, one part) | **exact** — \new PianoStaff | **transformed** — one part, several staves | **lossy** — kind beyond PianoStaff/StaffGroup lost (Piano when named Piano or two staves) | **dropped** — voices flatten | **dropped** | **dropped** — tracks per voice | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| ensemble grouping + section name (bracket/brace/choir-group) | **exact** — StaffGroup/ChoirStaff, delimiter, bold section label | **exact** — nested part-group (name/symbol/barline), parts stay separate | **lossy** — square -> bracket; line/none/absent -> no delimiter; absent barline -> connected; under two parts dissolves | **dropped** — grouping and section name lost; part names survive | **dropped** | **dropped** — groups walked for voices | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| part / staff names (named) | **exact** — instrumentName | **exact** — part-name | **transformed** — exporter defaults (Staff N, Piano) dropped | **exact** — name= on the V: line | **dropped** | **dropped** — no track names written | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| transposing instruments (transposing) | **exact** — written pitch + \transposition; >lilypond-concert for concert pitch | **exact** — written pitch/key + transpose (diatonic/chromatic/octave-change); half-integer chromatic throws | **lossy** — ratio re-derived from spelling (presets exact, custom ratio lost); mid-part change keeps the first; uncovered spelling ignored | **lossy** — transpose=<semitones> only; half-integer throws; importer does not read it | **dropped** | **transformed** — concert pitch; key meta concert if uniform, else written | **exact** — interval triple + transposing | **transformed** — concert pitch | **transformed** — staff image + ABC text; DSL source kept |
| cue notes (cue) | **exact** — printed small | **exact** — cue element | **exact** | **lossy** — ordinary notes; cue distinction lost | **transformed** — sound as ordinary events | **dropped** — silent, written time occupied | **exact** | **dropped** — silent, clock advances | **transformed** — small in image, silent in audio, ordinary in ABC |
| rest compression (multi-measure rests) | **exact** — counted R1*4; changes/jumps/marks break runs | **dropped** — rests written per measure; flag lost | **dropped** — flag not restored | **dropped** — rests written out | **transformed** — rest gaps in events | **dropped** — timing only | **exact** — score-compress-rests | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| spacer rests (spacer) | **exact** — s | **exact** — invisible timed rest | **exact** | **exact** — x | **transformed** — rest gap | **dropped** — silence | **exact** | **transformed** — clock advances | **transformed** — staff image + ABC text; DSL source kept |

## Expression marks

| feature | LilyPond out | MusicXML out | MusicXML in | ABC out | ABC in | MIDI / performance | emit | sounding | Markdown embedding |
|---|---|---|---|---|---|---|---|---|---|
| dynamics (pp p mp mf f ff sfz) | **exact** | **exact** — dynamics direction | **exact** | **exact** — !mf! decorations | **dropped** — decorations skipped | **transformed** — standing velocity per voice (plain export: fixed 80) | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| hairpins (cresc-start/end, dim-start/end) | **exact** — \< \> \! | **exact** — wedge directions; explicit end prints after a same-event dynamic | **exact** — a wedge stop before a dynamic reads as the dynamic closing the hairpin | **exact** — !crescendo(! etc. | **dropped** | **transformed** — velocity interpolated to next dynamic | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| slurs and phrase slurs (slur-*, phrase-slur-*) | **exact** — ( ) and \( \) | **transformed** — slur number 1, phrase slur number 2 | **exact** — number 2 returns as phrase slur | **exact** — ( ) and (( )) | **dropped** | **lossy** — phrase slur arcs velocity (+8 midpoint); plain slur no effect | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| articulations (staccato, tenuto, accent, marcato) | **exact** — -. -- -> -^ | **exact** — articulations | **exact** | **exact** — decorations | **dropped** | **transformed** — staccato halves duration; accent/marcato +16/+24 velocity; tenuto no effect | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| fermata | **exact** — \fermata | **exact** | **exact** | **exact** — !fermata! | **dropped** | **transformed** — event doubled, extra time inserted score-wide | **exact** | **dropped** — not stretched | **transformed** — staff image + ABC text; DSL source kept |
| ornaments (prall, mordent, turn, trill) | **exact** | **transformed** — prall as inverted-mordent | **exact** — inverted-mordent returns as prall | **exact** — decorations | **dropped** — decorations skipped | **transformed** — realized on the beat as note segments | **exact** | **dropped** — not realized | **transformed** — realized in audio; symbol in image/ABC |
| arpeggio | **exact** — \arpeggio | **exact** — arpeggiate | **exact** | **exact** — !arpeggio! | **dropped** | **transformed** — heads strummed 1/32 beat apart | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| pedal spans (pedal-start/end) | **exact** — \sustainOn/Off; a span may stay open (sempre Ped.) | **exact** — pedal direction; open span is a start without stop | **exact** | **dropped** | **dropped** | **transformed** — CC64 merged from all voices onto every used channel; open span released at voice end | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| manual beams (beam-start/end) | **exact** — [ ] | **exact** — beam begin/end | **transformed** — all beams import as manual marks | **dropped** — beaming by length grouping | **dropped** | **dropped** | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| fingering | **exact** — -3 | **exact** — technical/fingering | **exact** | **transformed** — !3! decoration | **dropped** | **dropped** | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| free text (text-above / text-below) | **exact** — markup above/below, escaped | **exact** — direction/words with placement, escaped | **lossy** — words matching jumps/technique read as those marks; offset ignored | **lossy** — quoted annotation; quotes/brackets stripped | **dropped** — quoted text skipped | **dropped** | **exact** — placement f normalizes to text-above | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| rehearsal marks (rehearsal, rehearsal-mark) | **exact** — \mark \default or bold label | **transformed** — automatic mark writes its computed letter | **transformed** — explicit label returns; numeric label as integer | **transformed** — [P:label], automatic letter counted per voice | **dropped** — [P:..] skipped; notes survive | **dropped** | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| notehead changes (notehead) | **exact** — NoteHead.style tweak (cross/diamond/harmonic/default) | **transformed** — notehead element; harmonic as diamond + technical/harmonic | **lossy** — x/diamond/normal/harmonic read; other values ignored | **dropped** | **dropped** | **dropped** — sounds at written pitch | **exact** | **dropped** — pitch unchanged | **transformed** — staff image + ABC text; DSL source kept |
| accidentals (forced-accidental, cautionary-accidental, parenthesized-accidental) | **lossy** — ! and ?; parenthesized override forces print; cautionary also prints in parentheses, so the two look alike | **exact** — parentheses= and cautionary= distinct, combinable | **lossy** — both attributes read back; a forced accidental that would print anyway is indistinguishable | **lossy** — cautionary and parenthesized share one parenthesized form | **lossy** — a cautionary accidental's following length reads as unit length | **dropped** | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| percussion heads (kick, snare, triangle, ...) | **transformed** — DrumStaff + \drummode drum words; instruments without a LilyPond word print as a snare head with name markup; position override as staff-position tweak | **transformed** — unpitched display-step/octave + instrument reference; score-instrument/midi-instrument (channel 10, midi-unpitched) declared in part-list | **lossy** — instrument id read as table name or short name, else snare at the printed position; default position re-derives | **lossy** — invisible rest x with instrument-name annotation; the hit does not sound | **dropped** | **transformed** — GM percussion key on channel 10; instruments with no GM sound are silent (validation warns) | **exact** | **transformed** — { onset instrument beats } with the name in place of the ratio | **transformed** — staff image + ABC text; DSL source kept |
| percussion technique (drum-roll, flam, drag) | **transformed** — roll as :32 tremolo, flam/drag as grace strokes | **lossy** — roll as tremolo notation; flam/drag dropped | **lossy** — tremolo reads back as roll; flam/drag not read | **dropped** | **dropped** | **transformed** — roll repeats every 32nd; flam/drag grace hits delay the main hit | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| pitched percussion (timpani) | **dropped** — ordinary pitched note; name the staff | **dropped** — ordinary pitched note | **dropped** | **dropped** | **dropped** | **dropped** — sounds at written pitch, program unchanged | **exact** | **dropped** — ratio as written | **transformed** — staff image + ABC text; DSL source kept |
| lyrics (lyric verses, extender) | **lossy** — lyricsto line per verse as staff sibling (placement stays below its staff in ensembles), alignment exact; syllable on a grace note dropped | **exact** — lyric number/syllabic/text/extend; chord syllables on first head | **lossy** — any head's syllable moves to the chord event; elision, extra text, placement ignored | **lossy** — w: line per verse; grace-note syllable dropped | **dropped** — w: lines not read | **dropped** — no lyric meta events | **exact** — lyric on a rest or chord head throws | **dropped** | **transformed** — staff image + ABC text; DSL source kept |

## Performance layer

| feature | LilyPond out | MusicXML out | MusicXML in | ABC out | ABC in | MIDI / performance | emit | sounding | Markdown embedding |
|---|---|---|---|---|---|---|---|---|---|
| tempo (metronome) | **exact** — \tempo 4 = 72 | **exact** — metronome direction + sound tempo | **exact** — bare sound tempo returns as quarter-note metronome | **exact** — [Q:1/4=72] | **dropped** — Q: not read | **exact** — tempo meta events | **exact** | **dropped** — beats, not seconds | **transformed** — audio at fence tempo (default 72), not the mark |
| ritardando / accelerando / a-tempo (ritardando-*, accelerando-*) | **lossy** — rit./accel./a tempo markups; span end prints nothing | **transformed** — words; span end is empty-words direction with target sound tempo | **exact** — words + empty-words closing with target | **lossy** — quoted annotation; span end and target lost | **dropped** | **transformed** — bpm interpolated linearly, sampled per whole beat | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| string technique (pizzicato, arco, con-sordino, senza-sordino) | **transformed** — pizz./arco/con sord. markups | **transformed** — words; pizz./arco also sound pizzicato | **transformed** — matching words read back as marks | **transformed** — quoted annotations | **dropped** | **transformed** — program 45/48/49; pizzicato halves duration; con sordino velocity 7/8 | **exact** | **dropped** | **transformed** — timbre/velocity audible in audio |
| bow marks (down-bow, up-bow) | **exact** — \downbow / \upbow | **exact** — technical down-bow/up-bow | **exact** | **exact** — !downbow! / !upbow! | **dropped** | **transformed** — velocity +8 / -4 | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| breath | **exact** — \breathe | **exact** — breath-mark | **exact** | **exact** — !breath! | **dropped** | **transformed** — 1/4-beat gap queued in its voice, absorbed by following written rests/cue silence; only unabsorbed remainder delays next pitched event | **exact** | **dropped** | **transformed** — audible gap in audio when not absorbed by written rests |
| swing (score-swing) | **dropped** — notation unchanged | **dropped** | **dropped** — not restored | **dropped** | **dropped** | **transformed** — offbeat eighths delayed by swing - 1/2 beats | **exact** — score-swing slot | **dropped** — straight beats | **transformed** — swung in audio; straight in image |
| humanize (export option, not in the model) | **dropped** — not a model feature | **dropped** | **dropped** | **dropped** | **dropped** | **transformed** — seeded deterministic timing/velocity jitter, off by default | **dropped** — option, not emitted | **dropped** | **dropped** — audio is not humanized |

## Header

| feature | LilyPond out | MusicXML out | MusicXML in | ABC out | ABC in | MIDI / performance | emit | sounding | Markdown embedding |
|---|---|---|---|---|---|---|---|---|---|
| title / subtitle / composer / opus | **exact** — \header, only when set | **lossy** — work/movement-title + creator; subtitle dropped | **lossy** — title/composer/opus read; subtitle not restored | **lossy** — T:/C: title, subtitle as second T:, composer; opus dropped | **dropped** — T: read and ignored | **dropped** — header ignored | **exact** | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| paper block (score-paper, raw LilyPond) | **exact** — \paper contents raw | **dropped** — no counterpart | **dropped** | **dropped** | **dropped** | **dropped** | **exact** | **dropped** | **dropped** — staff image uses the tool's own template |

## Input-only content

| feature | LilyPond out | MusicXML out | MusicXML in | ABC out | ABC in | MIDI / performance | emit | sounding | Markdown embedding |
|---|---|---|---|---|---|---|---|---|---|
| MusicXML-only content (harmony, figured bass, layout/print, glissando, unpitched notes) | **dropped** — not in the model | **dropped** — never written | **lossy** — ignored, unknown elements never crash; unpitched notes pass time only | **dropped** | **dropped** | **dropped** | **dropped** — not in the model | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
| ABC-only content (chord symbols, broken rhythm > <) | **dropped** — not in the model | **dropped** — never written | **dropped** | **dropped** — never written | **lossy** — chord symbols skipped; broken rhythm becomes event durations | **dropped** | **dropped** — not in the model | **dropped** | **transformed** — staff image + ABC text; DSL source kept |
