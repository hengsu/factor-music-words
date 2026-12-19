#!/usr/bin/env python3
"""Generate CORRESPONDENCE.md, the projection correspondence table.

Single source of truth for what each projection of the notation
model keeps, transforms, or loses.  The data below is the source;
CORRESPONDENCE.md is generated from it and checked in.  Regenerate
with:

    python3 tools/correspondence.py > CORRESPONDENCE.md

./run-tests.sh fails when the checked-in table differs from the
generator output, and tools/test_correspondence.py checks the
data itself (every row complete, statuses valid, every mark kind
in music/notation/model/model.factor's known-mark-kinds covered).

Cell shorthand: "status" or "status: note", where status is one
of exact / transformed / lossy / dropped / throws:

  exact       the feature survives as itself (for an input column:
              it is reconstructed as itself)
  transformed the feature survives in another form (expanded,
              realized, merged, re-derived, ...)
  lossy       part of the feature survives, part does not
  dropped     the feature does not appear / is not read
  throws      the projection refuses rather than approximating

Row defaults (DEFAULTS) fill columns a row does not mention;
every row still expands to all nine columns.  The defaults are
the common case: emit rebuilds the model exactly, sounding
ignores marks, and the Markdown embedding shows the LilyPond
image and ABC text with the DSL source kept verbatim.
"""

COLUMNS = [
    ("lilypond", "LilyPond out"),
    ("musicxml-out", "MusicXML out"),
    ("musicxml-in", "MusicXML in"),
    ("abc-out", "ABC out"),
    ("abc-in", "ABC in"),
    ("midi", "MIDI / performance"),
    ("emit", "emit"),
    ("sounding", "sounding"),
    ("markdown", "Markdown embedding"),
]

STATUSES = ("exact", "transformed", "lossy", "dropped", "throws")

DEFAULTS = {
    "emit": "exact",
    "sounding": "dropped",
    "markdown": "transformed: staff image + ABC text; DSL source kept",
}

# Each row: (section, feature, {column: cell, ...}).
# Columns not mentioned take DEFAULTS; a column with neither a
# cell nor a default is a data error (the test suite checks).
ROWS = [
    # --- pitch, spelling, tuning ---
    ("Pitch, spelling, tuning", "exact ratio (just intonation)", {
        "lilypond": "lossy: spelling only; opt-in cents markup annotates deviation",
        "musicxml-out": "dropped: spelling only",
        "musicxml-in": "lossy: re-derived, triadic table under the part's written key; a spelling outside the table falls back to the natural degree times (25/24)^alter",
        "abc-out": "dropped",
        "abc-in": "dropped: MIDI note numbers",
        "midi": "lossy: nearest note + pitch bend (error about 0.012 cents max)",
        "sounding": "exact: ratio normalized to tonic = 1",
        "markdown": "transformed: audio synthesized at exact ratios; image/ABC spelling only",
    }),
    ("Pitch, spelling, tuning", "spelling (step / alter / octave)", {
        "lilypond": "exact: absolute Dutch names",
        "musicxml-out": "exact: step/alter/octave",
        "musicxml-in": "exact",
        "abc-out": "exact: accidental state machine (key + bar memory)",
        "abc-in": "lossy: collapses to MIDI number; enharmonics merge",
        "midi": "dropped: note number only",
        "sounding": "dropped: ratio only",
    }),
    ("Pitch, spelling, tuning", "quarter-tone spelling (microtonal)", {
        "lilypond": "exact: ih/eh/isih/eseh suffixes",
        "musicxml-out": "exact: alter +-1/2, +-3/2",
        "musicxml-in": "exact",
        "abc-out": "throws: rather than rounding",
        "abc-in": "dropped: no quarter-tone accidentals read",
        "midi": "transformed: bend realizes the ratio; spelling lost",
        "emit": "exact: microtonal pitch words",
        "sounding": "exact: ratio",
        "markdown": "throws: the ABC block fails, so the whole block errors",
    }),
    ("Pitch, spelling, tuning", "tuning table + tonic context", {
        "lilypond": "lossy: key signature from tonic/mode only",
        "musicxml-out": "lossy: key fifths/mode only; table name lost",
        "musicxml-in": "lossy: triadic assumed; tonic from initial key",
        "abc-out": "lossy: K: tonic/mode only",
        "abc-in": "lossy: K: drives accidentals; no tonic context",
        "midi": "transformed: ratios realized; table name lost",
        "emit": "exact: context set in program; unknown tuning-name throws",
        "sounding": "transformed: normalized by the tonic ratio",
        "markdown": "transformed: analysis fence recomputes per table",
    }),
    ("Pitch, spelling, tuning", "reference pitch (A4 anchor)", {
        "lilypond": "dropped",
        "musicxml-out": "dropped",
        "musicxml-in": "dropped: reset to 440",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "exact: frequency anchor",
        "sounding": "dropped: ratios are relative",
        "markdown": "exact: audio anchor",
    }),
    ("Pitch, spelling, tuning", "comma deviation from the table", {
        "lilypond": "lossy: only as rounded cents markup, opt-in",
        "musicxml-out": "dropped",
        "musicxml-in": "lossy: re-derivation erases it",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "transformed: carried by the bend",
        "emit": "exact: comma-up/down, else explicit pitch construction",
        "sounding": "exact: inside the ratio",
        "markdown": "transformed: audible in audio; invisible in image",
    }),

    # --- rhythm and structure ---
    ("Rhythm and structure", "notated durations and dots", {
        "lilypond": "exact",
        "musicxml-out": "transformed: divisions 1920/quarter, type + dots to 1024th; a nonstandard duration is split into tied standard pieces (rests in sequence)",
        "musicxml-in": "exact",
        "abc-out": "exact: lengths against L:1/8",
        "abc-in": "transformed: ticks, 384/quarter",
        "midi": "transformed: ticks 960/quarter, rounded (exact to 64ths/triplets)",
        "emit": "exact: duration words, dur for the rest",
        "sounding": "transformed: beats, tuplets scaled, ties merged",
    }),
    ("Rhythm and structure", "tuplets, nested (tuplet-group)", {
        "lilypond": "exact: nested \\tuplet",
        "musicxml-out": "transformed: numbered tuplet notations; combined time-modification",
        "musicxml-in": "lossy: nested tuplets return as one combined group",
        "abc-out": "lossy: nested flattened to runs of equal combined scale",
        "abc-in": "transformed: scaled ticks; grouping lost",
        "midi": "transformed: timing only",
        "sounding": "transformed: real time scaled",
    }),
    ("Rhythm and structure", "grace notes (grace, acciaccatura, appoggiatura)", {
        "lilypond": "exact: \\grace / \\acciaccatura / \\appoggiatura",
        "musicxml-out": "lossy: grace element, slash for acciaccatura; appoggiatura not distinguished from plain grace",
        "musicxml-in": "lossy: plain grace returns as plain grace, so appoggiatura distinction is lost",
        "abc-out": "lossy: {..}, {/..} for acciaccatura; appoggiatura becomes plain grace",
        "abc-in": "dropped: skipped",
        "midi": "dropped: excluded, marks on them ignored",
        "sounding": "dropped: excluded (a spacer repays stolen time)",
        "markdown": "transformed: in image/ABC; silent in audio",
    }),
    ("Rhythm and structure", "ties (tie), incl. chord heads", {
        "lilypond": "exact: ~ per head",
        "musicxml-out": "exact: tied per head",
        "musicxml-in": "transformed: event-level chord tie returns as per-head ties",
        "abc-out": "exact: also inside chords",
        "abc-in": "lossy: merged into duration; ties inside chords not read",
        "midi": "transformed: merged, not rearticulated",
        "sounding": "transformed: merged per chord head",
    }),
    ("Rhythm and structure", "repeats (plain count, volta endings, nested)", {
        "lilypond": "exact: \\repeat volta + \\alternative",
        "musicxml-out": "exact: repeat/ending barlines with times",
        "musicxml-in": "transformed: repeat-section rebuilt; part-wide, so every voice gains it; discontinue endings and empty ending numbers are read",
        "abc-out": "lossy: other than 2 playings / 2 endings, empty ending, or nested: written out, sounding kept",
        "abc-in": "transformed: expanded, endings honoured; structure lost",
        "midi": "transformed: expanded",
        "sounding": "transformed: expanded with alternatives",
    }),
    ("Rhythm and structure", "jumps (segno, coda, fine, to-coda, D.C./D.S.)", {
        "lilypond": "exact: segno/coda marks + textEndMark, once per staff",
        "musicxml-out": "exact: directions + sound element, once per part",
        "musicxml-in": "exact: signs and instruction words read back",
        "abc-out": "transformed: !segno!/!coda! + quoted annotations",
        "abc-in": "dropped: annotations skipped",
        "midi": "transformed: performance plan expanded (jump once, no con replica)",
        "sounding": "transformed: performance plan expanded",
    }),
    ("Rhythm and structure", "pickup (partial first bar)", {
        "lilypond": "exact: \\partial in every staff",
        "musicxml-out": "exact: implicit measure",
        "musicxml-in": "exact",
        "abc-out": "dropped: declaration lost; short first bar remains",
        "abc-in": "transformed: short bar of events",
        "midi": "transformed: timing only",
        "sounding": "transformed: onsets",
    }),
    ("Rhythm and structure", "meter and mid-score meter change", {
        "lilypond": "exact: \\time once per staff, score-wide",
        "musicxml-out": "exact: attributes/time in every part",
        "musicxml-in": "exact",
        "abc-out": "exact: [M:..] in every voice",
        "abc-in": "dropped: meter changes ignored",
        "midi": "exact: time-signature meta at the change",
        "sounding": "dropped: beats only",
    }),
    ("Rhythm and structure", "key signature and mid-score key change", {
        "lilypond": "exact: \\key once per staff",
        "musicxml-out": "exact: attributes/key incl. fifths beyond +-7 (double-sharp/flat signatures); accidental defaults reset",
        "musicxml-in": "exact: fifths beyond +-7 read; tonic context does not move",
        "abc-out": "exact: [K:..]",
        "abc-in": "transformed: [K:..] changes accidental state",
        "midi": "exact: key-signature meta at the change",
        "sounding": "dropped: ratios unchanged",
    }),
    ("Rhythm and structure", "clef and clef change (bar-head and mid-bar)", {
        "lilypond": "exact: \\clef at its position, mid-bar included",
        "musicxml-out": "exact: attributes/clef incl. french/tab/percussion/none, mid-measure included",
        "musicxml-in": "lossy: mid-measure clef returns as a marker; C5 returns as baritone (F3 on export)",
        "abc-out": "transformed: [V:n clef=..] at its position",
        "abc-in": "dropped: clef changes ignored",
        "midi": "dropped: no clef in MIDI",
    }),
    ("Rhythm and structure", "cross-staff voice (staff-change)", {
        "lilypond": "exact: named staves + \\change Staff",
        "musicxml-out": "transformed: current staff number on each note",
        "musicxml-in": "lossy: non-overlapping voice number returns as staff-change; overlapping stays a separate voice",
        "abc-out": "lossy: target staff's clef follows the voice; the move is lost",
        "abc-in": "dropped: voices are flat",
        "midi": "dropped: one track per voice",
        "sounding": "transformed: one voice, ties/spans continue",
    }),
    ("Rhythm and structure", "ottava spans (ottava-start/end)", {
        "lilypond": "exact: \\ottava; notes entered at sounding pitch",
        "musicxml-out": "transformed: displayed pitch + octave-shift direction",
        "musicxml-in": "exact",
        "abc-out": "dropped",
        "abc-in": "dropped: decorations skipped",
        "midi": "transformed: sounds at written ratio; span lost",
        "sounding": "transformed: pitch exact; span lost",
    }),

    # --- staves, grouping, parts ---
    ("Staves, grouping, parts", "voices and stem direction", {
        "lilypond": "exact: << { } \\\\ { } >>; stem slot prints in cross-staff groups, with rest direction",
        "musicxml-out": "transformed: voice numbers + stem element, backup between voices",
        "musicxml-in": "transformed: voices rebuilt via backup/forward; a voice absent from a measure, or stopping short of a meter-full measure, is padded with a spacer rest",
        "abc-out": "lossy: voices flatten to V:1..n; stem direction dropped",
        "abc-in": "transformed: one event voice per V:",
        "midi": "transformed: one track per voice",
        "sounding": "lossy: merged sorted by onset; voice identity lost",
    }),
    ("Staves, grouping, parts", "staff-group (piano grand staff, one part)", {
        "lilypond": "exact: \\new PianoStaff",
        "musicxml-out": "transformed: one part, several staves",
        "musicxml-in": "lossy: kind beyond PianoStaff/StaffGroup lost (Piano when named Piano or two staves)",
        "abc-out": "dropped: voices flatten",
        "abc-in": "dropped",
        "midi": "dropped: tracks per voice",
    }),
    ("Staves, grouping, parts",
     "ensemble grouping + section name (bracket/brace/choir-group)", {
        "lilypond": "exact: StaffGroup/ChoirStaff, delimiter, bold section label",
        "musicxml-out": "exact: nested part-group (name/symbol/barline), parts stay separate",
        "musicxml-in": "lossy: square -> bracket; line/none/absent -> no delimiter; absent barline -> connected; under two parts dissolves",
        "abc-out": "dropped: grouping and section name lost; part names survive",
        "abc-in": "dropped",
        "midi": "dropped: groups walked for voices",
    }),
    ("Staves, grouping, parts", "part / staff names (named)", {
        "lilypond": "exact: instrumentName",
        "musicxml-out": "exact: part-name",
        "musicxml-in": "transformed: exporter defaults (Staff N, Piano) dropped",
        "abc-out": "exact: name= on the V: line",
        "abc-in": "dropped",
        "midi": "dropped: no track names written",
    }),
    ("Staves, grouping, parts", "transposing instruments (transposing)", {
        "lilypond": "exact: written pitch + \\transposition; >lilypond-concert for concert pitch",
        "musicxml-out": "exact: written pitch/key + transpose (diatonic/chromatic/octave-change); half-integer chromatic throws",
        "musicxml-in": "lossy: ratio re-derived from spelling (presets exact, custom ratio lost); mid-part change keeps the first; uncovered spelling ignored",
        "abc-out": "lossy: transpose=<semitones> only; half-integer throws; importer does not read it",
        "abc-in": "dropped",
        "midi": "transformed: concert pitch; key meta concert if uniform, else written",
        "emit": "exact: interval triple + transposing",
        "sounding": "transformed: concert pitch",
    }),
    ("Staves, grouping, parts", "cue notes (cue)", {
        "lilypond": "exact: printed small",
        "musicxml-out": "exact: cue element",
        "musicxml-in": "exact",
        "abc-out": "lossy: ordinary notes; cue distinction lost",
        "abc-in": "transformed: sound as ordinary events",
        "midi": "dropped: silent, written time occupied",
        "sounding": "dropped: silent, clock advances",
        "markdown": "transformed: small in image, silent in audio, ordinary in ABC",
    }),
    ("Staves, grouping, parts", "rest compression (multi-measure rests)", {
        "lilypond": "exact: counted R1*4; changes/jumps/marks break runs",
        "musicxml-out": "dropped: rests written per measure; flag lost",
        "musicxml-in": "dropped: flag not restored",
        "abc-out": "dropped: rests written out",
        "abc-in": "transformed: rest gaps in events",
        "midi": "dropped: timing only",
        "emit": "exact: score-compress-rests",
    }),
    ("Staves, grouping, parts", "spacer rests (spacer)", {
        "lilypond": "exact: s",
        "musicxml-out": "exact: invisible timed rest",
        "musicxml-in": "exact",
        "abc-out": "exact: x",
        "abc-in": "transformed: rest gap",
        "midi": "dropped: silence",
        "sounding": "transformed: clock advances",
    }),

    # --- expression marks ---
    ("Expression marks", "dynamics (pp p mp mf f ff sfz)", {
        "lilypond": "exact",
        "musicxml-out": "exact: dynamics direction",
        "musicxml-in": "exact",
        "abc-out": "exact: !mf! decorations",
        "abc-in": "dropped: decorations skipped",
        "midi": "transformed: standing velocity per voice (plain export: fixed 80)",
    }),
    ("Expression marks", "hairpins (cresc-start/end, dim-start/end)", {
        "lilypond": "exact: \\< \\> \\!",
        "musicxml-out": "exact: wedge directions; explicit end prints after a same-event dynamic",
        "musicxml-in": "exact: a wedge stop before a dynamic reads as the dynamic closing the hairpin",
        "abc-out": "exact: !crescendo(! etc.",
        "abc-in": "dropped",
        "midi": "transformed: velocity interpolated to next dynamic",
    }),
    ("Expression marks", "slurs and phrase slurs (slur-*, phrase-slur-*)", {
        "lilypond": "exact: ( ) and \\( \\)",
        "musicxml-out": "transformed: slur number 1, phrase slur number 2",
        "musicxml-in": "exact: number 2 returns as phrase slur",
        "abc-out": "exact: ( ) and (( ))",
        "abc-in": "dropped",
        "midi": "lossy: phrase slur arcs velocity (+8 midpoint); plain slur no effect",
    }),
    ("Expression marks",
     "articulations (staccato, tenuto, accent, marcato)", {
        "lilypond": "exact: -. -- -> -^",
        "musicxml-out": "exact: articulations",
        "musicxml-in": "exact",
        "abc-out": "exact: decorations",
        "abc-in": "dropped",
        "midi": "transformed: staccato halves duration; accent/marcato +16/+24 velocity; tenuto no effect",
    }),
    ("Expression marks", "fermata", {
        "lilypond": "exact: \\fermata",
        "musicxml-out": "exact",
        "musicxml-in": "exact",
        "abc-out": "exact: !fermata!",
        "abc-in": "dropped",
        "midi": "transformed: event doubled, extra time inserted score-wide",
        "sounding": "dropped: not stretched",
    }),
    ("Expression marks", "ornaments (prall, mordent, turn, trill)", {
        "lilypond": "exact",
        "musicxml-out": "transformed: prall as inverted-mordent",
        "musicxml-in": "exact: inverted-mordent returns as prall",
        "abc-out": "exact: decorations",
        "abc-in": "dropped: decorations skipped",
        "midi": "transformed: realized on the beat as note segments",
        "sounding": "dropped: not realized",
        "markdown": "transformed: realized in audio; symbol in image/ABC",
    }),
    ("Expression marks", "arpeggio", {
        "lilypond": "exact: \\arpeggio",
        "musicxml-out": "exact: arpeggiate",
        "musicxml-in": "exact",
        "abc-out": "exact: !arpeggio!",
        "abc-in": "dropped",
        "midi": "transformed: heads strummed 1/32 beat apart",
    }),
    ("Expression marks", "pedal spans (pedal-start/end)", {
        "lilypond": "exact: \\sustainOn/Off; a span may stay open (sempre Ped.)",
        "musicxml-out": "exact: pedal direction; open span is a start without stop",
        "musicxml-in": "exact",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "transformed: CC64 merged from all voices onto every used channel; open span released at voice end",
    }),
    ("Expression marks", "manual beams (beam-start/end)", {
        "lilypond": "exact: [ ]",
        "musicxml-out": "exact: beam begin/end",
        "musicxml-in": "transformed: all beams import as manual marks",
        "abc-out": "dropped: beaming by length grouping",
        "abc-in": "dropped",
        "midi": "dropped",
    }),
    ("Expression marks", "fingering", {
        "lilypond": "exact: -3",
        "musicxml-out": "exact: technical/fingering",
        "musicxml-in": "exact",
        "abc-out": "transformed: !3! decoration",
        "abc-in": "dropped",
        "midi": "dropped",
    }),
    ("Expression marks", "free text (text-above / text-below)", {
        "lilypond": "exact: markup above/below, escaped",
        "musicxml-out": "exact: direction/words with placement, escaped",
        "musicxml-in": "lossy: words matching jumps/technique read as those marks; offset ignored",
        "abc-out": "lossy: quoted annotation; quotes/brackets stripped",
        "abc-in": "dropped: quoted text skipped",
        "midi": "dropped",
        "emit": "exact: placement f normalizes to text-above",
    }),
    ("Expression marks", "rehearsal marks (rehearsal, rehearsal-mark)", {
        "lilypond": "exact: \\mark \\default or bold label",
        "musicxml-out": "transformed: automatic mark writes its computed letter",
        "musicxml-in": "transformed: explicit label returns; numeric label as integer",
        "abc-out": "transformed: [P:label], automatic letter counted per voice",
        "abc-in": "dropped: [P:..] skipped; notes survive",
        "midi": "dropped",
    }),
    ("Expression marks", "notehead changes (notehead)", {
        "lilypond": "exact: NoteHead.style tweak (cross/diamond/harmonic/default)",
        "musicxml-out": "transformed: notehead element; harmonic as diamond + technical/harmonic",
        "musicxml-in": "lossy: x/diamond/normal/harmonic read; other values ignored",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "dropped: sounds at written pitch",
        "sounding": "dropped: pitch unchanged",
    }),
    ("Expression marks",
     "accidentals (forced-accidental, cautionary-accidental, parenthesized-accidental)", {
        "lilypond": "lossy: ! and ?; parenthesized override forces print; cautionary also prints in parentheses, so the two look alike",
        "musicxml-out": "exact: parentheses= and cautionary= distinct, combinable",
        "musicxml-in": "lossy: both attributes read back; a forced accidental that would print anyway is indistinguishable",
        "abc-out": "lossy: cautionary and parenthesized share one parenthesized form",
        "abc-in": "lossy: a cautionary accidental's following length reads as unit length",
        "midi": "dropped",
    }),
    ("Expression marks", "percussion heads (kick, snare, triangle, ...)", {
        "lilypond": "transformed: DrumStaff + \\drummode drum words; instruments without a LilyPond word print as a snare head with name markup; position override as staff-position tweak",
        "musicxml-out": "transformed: unpitched display-step/octave + instrument reference; score-instrument/midi-instrument (channel 10, midi-unpitched) declared in part-list",
        "musicxml-in": "lossy: instrument id read as table name or short name, else snare at the printed position; default position re-derives",
        "abc-out": "lossy: invisible rest x with instrument-name annotation; the hit does not sound",
        "abc-in": "dropped",
        "midi": "transformed: GM percussion key on channel 10; instruments with no GM sound are silent (validation warns)",
        "sounding": "transformed: { onset instrument beats } with the name in place of the ratio",
    }),
    ("Expression marks", "percussion technique (drum-roll, flam, drag)", {
        "lilypond": "transformed: roll as :32 tremolo, flam/drag as grace strokes",
        "musicxml-out": "lossy: roll as tremolo notation; flam/drag dropped",
        "musicxml-in": "lossy: tremolo reads back as roll; flam/drag not read",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "transformed: roll repeats every 32nd; flam/drag grace hits delay the main hit",
    }),
    ("Expression marks", "pitched percussion (timpani)", {
        "lilypond": "dropped: ordinary pitched note; name the staff",
        "musicxml-out": "dropped: ordinary pitched note",
        "musicxml-in": "dropped",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "dropped: sounds at written pitch, program unchanged",
        "sounding": "dropped: ratio as written",
    }),
    ("Expression marks", "lyrics (lyric verses, extender)", {
        "lilypond": "lossy: lyricsto line per verse as staff sibling (placement stays below its staff in ensembles), alignment exact; syllable on a grace note dropped",
        "musicxml-out": "exact: lyric number/syllabic/text/extend; chord syllables on first head",
        "musicxml-in": "lossy: any head's syllable moves to the chord event; elision, extra text, placement ignored",
        "abc-out": "lossy: w: line per verse; grace-note syllable dropped",
        "abc-in": "dropped: w: lines not read",
        "midi": "dropped: no lyric meta events",
        "emit": "exact: lyric on a rest or chord head throws",
    }),

    # --- performance layer ---
    ("Performance layer", "tempo (metronome)", {
        "lilypond": "exact: \\tempo 4 = 72",
        "musicxml-out": "exact: metronome direction + sound tempo",
        "musicxml-in": "exact: bare sound tempo returns as quarter-note metronome",
        "abc-out": "exact: [Q:1/4=72]",
        "abc-in": "dropped: Q: not read",
        "midi": "exact: tempo meta events",
        "sounding": "dropped: beats, not seconds",
        "markdown": "transformed: audio at fence tempo (default 72), not the mark",
    }),
    ("Performance layer",
     "ritardando / accelerando / a-tempo (ritardando-*, accelerando-*)", {
        "lilypond": "lossy: rit./accel./a tempo markups; span end prints nothing",
        "musicxml-out": "transformed: words; span end is empty-words direction with target sound tempo",
        "musicxml-in": "exact: words + empty-words closing with target",
        "abc-out": "lossy: quoted annotation; span end and target lost",
        "abc-in": "dropped",
        "midi": "transformed: bpm interpolated linearly, sampled per whole beat",
    }),
    ("Performance layer",
     "string technique (pizzicato, arco, con-sordino, senza-sordino)", {
        "lilypond": "transformed: pizz./arco/con sord. markups",
        "musicxml-out": "transformed: words; pizz./arco also sound pizzicato",
        "musicxml-in": "transformed: matching words read back as marks",
        "abc-out": "transformed: quoted annotations",
        "abc-in": "dropped",
        "midi": "transformed: program 45/48/49; pizzicato halves duration; con sordino velocity 7/8",
        "markdown": "transformed: timbre/velocity audible in audio",
    }),
    ("Performance layer", "bow marks (down-bow, up-bow)", {
        "lilypond": "exact: \\downbow / \\upbow",
        "musicxml-out": "exact: technical down-bow/up-bow",
        "musicxml-in": "exact",
        "abc-out": "exact: !downbow! / !upbow!",
        "abc-in": "dropped",
        "midi": "transformed: velocity +8 / -4",
    }),
    ("Performance layer", "breath", {
        "lilypond": "exact: \\breathe",
        "musicxml-out": "exact: breath-mark",
        "musicxml-in": "exact",
        "abc-out": "exact: !breath!",
        "abc-in": "dropped",
        "midi": "transformed: 1/4-beat gap queued in its voice, absorbed by following written rests/cue silence; only unabsorbed remainder delays next pitched event",
        "markdown": "transformed: audible gap in audio when not absorbed by written rests",
    }),
    ("Performance layer", "swing (score-swing)", {
        "lilypond": "dropped: notation unchanged",
        "musicxml-out": "dropped",
        "musicxml-in": "dropped: not restored",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "transformed: offbeat eighths delayed by swing - 1/2 beats",
        "emit": "exact: score-swing slot",
        "sounding": "dropped: straight beats",
        "markdown": "transformed: swung in audio; straight in image",
    }),
    ("Performance layer", "humanize (export option, not in the model)", {
        "lilypond": "dropped: not a model feature",
        "musicxml-out": "dropped",
        "musicxml-in": "dropped",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "transformed: seeded deterministic timing/velocity jitter, off by default",
        "emit": "dropped: option, not emitted",
        "markdown": "dropped: audio is not humanized",
    }),

    # --- header ---
    ("Header", "title / subtitle / composer / opus", {
        "lilypond": "exact: \\header, only when set",
        "musicxml-out": "lossy: work/movement-title + creator; subtitle dropped",
        "musicxml-in": "lossy: title/composer/opus read; subtitle not restored",
        "abc-out": "lossy: T:/C: title, subtitle as second T:, composer; opus dropped",
        "abc-in": "dropped: T: read and ignored",
        "midi": "dropped: header ignored",
    }),
    ("Header", "paper block (score-paper, raw LilyPond)", {
        "lilypond": "exact: \\paper contents raw",
        "musicxml-out": "dropped: no counterpart",
        "musicxml-in": "dropped",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "dropped",
        "markdown": "dropped: staff image uses the tool's own template",
    }),
    # --- input-only content (no model feature) ---
    ("Input-only content",
     "MusicXML-only content (harmony, figured bass, layout/print, glissando, unpitched notes)", {
        "lilypond": "dropped: not in the model",
        "musicxml-out": "dropped: never written",
        "musicxml-in": "lossy: ignored, unknown elements never crash; unpitched notes pass time only",
        "abc-out": "dropped",
        "abc-in": "dropped",
        "midi": "dropped",
        "emit": "dropped: not in the model",
    }),
    ("Input-only content",
     "ABC-only content (chord symbols, broken rhythm > <)", {
        "lilypond": "dropped: not in the model",
        "musicxml-out": "dropped: never written",
        "musicxml-in": "dropped",
        "abc-out": "dropped: never written",
        "abc-in": "lossy: chord symbols skipped; broken rhythm becomes event durations",
        "midi": "dropped",
        "emit": "dropped: not in the model",
    }),
]

INTRO = """# Projection correspondence / loss table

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
"""


def expand(row):
    """Return {column: (status, note)} for one row, defaults applied."""
    section, feature, cells = row
    out = {}
    for key, _label in COLUMNS:
        cell = cells.get(key, DEFAULTS.get(key))
        if cell is None:
            raise ValueError(f"row {feature!r} has no cell for {key}")
        status, sep, note = cell.partition(": ")
        if status not in STATUSES:
            raise ValueError(f"row {feature!r} column {key}: bad status {status!r}")
        out[key] = (status, note if sep else "")
    return out


def render():
    lines = [INTRO]
    section = None
    header = "| feature | " + " | ".join(label for _k, label in COLUMNS) + " |"
    divider = "|" + "---|" * (len(COLUMNS) + 1)
    for row in ROWS:
        if row[0] != section:
            section = row[0]
            lines.append(f"\n## {section}\n")
            lines.append(header)
            lines.append(divider)
        cells = expand(row)
        rendered = []
        for key, _label in COLUMNS:
            status, note = cells[key]
            text = f"**{status}**" + (f" — {note}" if note else "")
            rendered.append(text.replace("|", "\\|"))
        lines.append(f"| {row[1]} | " + " | ".join(rendered) + " |")
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    print(render(), end="")
