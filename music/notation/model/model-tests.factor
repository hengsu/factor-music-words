USING: accessors arrays assocs combinators kernel locals math music.notation.model sequences
       tools.test ;
IN: music.notation.model.tests

:: mark-note ( kind -- event )
    f f kind <mark> 1array note-event boa ;

! B4 + fifth = F#5, alter derived as +1, ratio 45/16
{ 38 18 45/16 1 }
[ 34 11 15/8 pitch boa fifth-interval transpose
  { [ step>> ] [ semi>> ] [ ratio>> ] [ pitch-alter ] } cleave ]
unit-test

! F4 + fourth = Bb4 at 16/9, not the table default 9/5
{ 34 10 16/9 -1 }
[ 31 5 4/3 pitch boa fourth-interval transpose
  { [ step>> ] [ semi>> ] [ ratio>> ] [ pitch-alter ] } cleave ]
unit-test

! major third + minor third = fifth
{ 4 7 3/2 }
[ major-third-interval minor-third-interval music.notation.model:compose
  [ dstep>> ] [ dsemi>> ] [ ratio>> ] tri ]
unit-test

! C4 + major third + minor third = G4
{ 32 7 3/2 }
[ 28 0 1 pitch boa major-third-interval transpose
  minor-third-interval transpose
  [ step>> ] [ semi>> ] [ ratio>> ] tri ]
unit-test

! respelling F#4 up gives Gb4 spelling at the same ratio
{ 32 6 45/32 }
[ 31 6 45/32 pitch boa respell-up transpose
  [ step>> ] [ semi>> ] [ ratio>> ] tri ]
unit-test

! but table Gb4 (64/45) is a comma away from table F#4 (45/32):
! pitch-interval ( p1 p2 -- interval ) is p1 minus p2
{ 1 0 2048/2025 }
[ 32 6 64/45 pitch boa 31 6 45/32 pitch boa pitch-interval
  [ dstep>> ] [ dsemi>> ] [ ratio>> ] tri ]
unit-test

! fifth + fourth = octave
{ 7 12 2 }
[ fifth-interval fourth-interval music.notation.model:compose
  [ dstep>> ] [ dsemi>> ] [ ratio>> ] tri ]
unit-test

! C4 + 12 fifths - 7 octaves = B#3, the Pythagorean comma
{ 27 0 531441/524288 }
[ 28 0 1 pitch boa
  12 [ fifth-interval transpose ] times
  7 [ octave-interval negate-interval transpose ] times
  [ step>> ] [ semi>> ] [ ratio>> ] tri ]
unit-test

! spelling derivation
{ "f" 4 1 }
[ 31 6 45/32 pitch boa
  [ pitch-letter ] [ pitch-octave ] [ pitch-alter ] tri ]
unit-test

{ -1 -48 }
[ 27 natural-semi 0 natural-semi ]
unit-test

! cents deviation: just major third is about -14 cents
{ t }
[ 30 4 5/4 pitch boa pitch-cents-deviation -14 - abs 1 < ]
unit-test

! span validation: slur and hairpin cross, dynamic closes hairpin
{ t }
[ { "slur-start" "cresc-start" "slur-end" "f" }
  [ mark-note ] map spans-valid? ]
unit-test

{ f }
[ { "slur-start" } [ mark-note ] map
  spans-valid? ]
unit-test

{ f }
[ { "slur-end" } [ mark-note ] map
  spans-valid? ]
unit-test

! meter/clef bar attributes and time-signature validity
:: bar-of-duration ( duration -- bar )
    28 0 1 pitch boa duration { } note-event boa
    1array f bar boa ;

{ { 3 4 } "bass" }
[ 1/4 bar-of-duration { 3 4 } bar-with-time "bass" bar-with-clef
  [ bar-time ] [ bar-clef ] bi ] unit-test

{ t f f f f }
[ { 3 4 } valid-time-signature?
  { 3 3 } valid-time-signature?
  { 0 4 } valid-time-signature?
  { 3 } valid-time-signature?
  f valid-time-signature? ] unit-test

[ 1/4 bar-of-duration { 3 3 } bar-with-time ] must-fail
[ 1/4 bar-of-duration "" bar-with-clef ] must-fail

! effective meter follows time changes; bar totals validate
! against it, with a pickup first bar checked as partial
{ { { 4 4 } { 3 4 } { 3 4 } } t f }
[| | 1 bar-of-duration
    3/4 bar-of-duration { 3 4 } bar-with-time
    3/4 bar-of-duration 3array f voice-part boa :> v
  v { 4 4 } effective-bar-times
  v { 4 4 } f voice-bars-valid?
  1 bar-of-duration 1 bar-of-duration { 3 4 } bar-with-time
  2array f voice-part boa { 4 4 } f voice-bars-valid? ] unit-test

{ t }
[ 1/4 bar-of-duration 1/2 bar-of-duration 2array f voice-part boa
  { 2 4 } 1/4 voice-bars-valid? ] unit-test

! score-level validation flattens staff groups
{ t }
[| | 1 bar-of-duration
    3/4 bar-of-duration { 3 4 } bar-with-time 2array
  f voice-part boa 1array "treble" swap f f staff boa 1array
  "PianoStaff" swap f f staff-group boa 1array :> staves
  28 0 1 pitch boa "major" "triadic" 440 { 4 4 } f staves
  f f f f f f f score boa score-bars-valid? ] unit-test

! --- structured validation report ---

: issue-kinds ( issues -- kinds ) [ kind>> ] map ;

:: pitched ( semi ratio duration marks -- event )
    28 semi ratio pitch boa duration marks note-event boa ;

: plain-note ( -- event ) 0 1 1/4 { } pitched ;

:: score-of ( staves -- score )
    28 0 1 pitch boa "major" "triadic" 440 { 4 4 } f staves
    f f f f f f f score boa ;

: voice-of ( bars -- voice ) f voice-part boa ;

! relative span balance and open counts (fold-repeats basis)
{ t f t 1 1 }
[ { "slur-start" "cresc-start" "slur-end" "f" }
  [ <mark> ] map marks-span-balanced?
  { "slur-end" } [ <mark> ] map marks-span-balanced?
  { "cresc-start" "f" } [ <mark> ] map marks-span-balanced?
  { "slur-start" "cresc-start" } [ <mark> ] map
  span-open-counts dup "slur" swap at swap "cresc" swap at ]
unit-test

! unbalanced span is an error; a clean sequence reports
! nothing and validates ok
{ { "unbalanced-span" } "error" f { } t }
[ 0 1 1/4 "slur-start" <mark> 1array pitched 1array
  validate-events
  dup issue-kinds swap dup first severity>>
  swap first bar>> { } validate-events
  dup issue-kinds swap validation-ok? ]
unit-test

! a pedal span may stay open to the end ("sempre Ped.");
! a stray pedal-end is still an unbalanced-span error
{ { } { "unbalanced-span" } }
[ 0 1 1/4 "pedal-start" <mark> 1array pitched 1array
  validate-events issue-kinds
  0 1 1/4 "pedal-end" <mark> 1array pitched 1array
  validate-events issue-kinds ] unit-test

! tie to a different pitch, tie with no target, tie into a
! rest: errors. A respelled tie only warns.
{ { "tie-pitch-mismatch" } { "tie-without-target" }
  { "tie-without-target" } { "tie-respelled" } t }
[ 0 1 1/4 "tie" <mark> 1array pitched
  2 9/8 1/4 { } pitched 2array validate-events issue-kinds
  0 1 1/4 "tie" <mark> 1array pitched 1array
  validate-events issue-kinds
  0 1 1/4 "tie" <mark> 1array pitched
  1/4 { } rest-event boa 2array validate-events issue-kinds
  31 6 45/32 pitch boa 1/4 "tie" <mark> 1array
  note-event boa
  32 6 45/32 pitch boa 1/4 { } note-event boa
  2array validate-events dup issue-kinds
  swap validation-ok? ]
unit-test

! tie check expands repeats in played order and dedupes:
! body tie mismatches both endings, reported once
{ { "tie-pitch-mismatch" } }
[ 0 1 1/4 "tie" <mark> 1array pitched 1array
  2 9/8 1/4 { } pitched 1array dup 2array
  repeat-section boa 1array validate-events issue-kinds ]
unit-test

! cents deviation over 50 warns (still ok); a non-positive
! ratio is an error. Nonstandard duration warns, missing
! duration errors.
{ { "cents-deviation" } t { "invalid-ratio" }
  { "nonstandard-duration" } { "invalid-duration" } }
[ 0 3/2 1/4 { } pitched 1array validate-events
  dup issue-kinds swap validation-ok?
  0 -1 1/4 { } pitched 1array validate-events issue-kinds
  0 1 5/16 { } pitched 1array validate-events issue-kinds
  0 1 f { } pitched 1array validate-events issue-kinds ]
unit-test

! unknown mark warns; text mark with a bad value errors,
! a bad placement warns
{ { "unknown-mark" } { "invalid-text-mark" }
  { "invalid-placement" } }
[ 0 1 1/4 "bogus" <mark> 1array pitched 1array
  validate-events issue-kinds
  0 1 1/4 "text" 123 "above" mark boa 1array pitched
  1array validate-events issue-kinds
  0 1 1/4 "text" "dolce" "sideways" mark boa 1array pitched
  1array validate-events issue-kinds ]
unit-test

! repeat structure: empty body/alternatives error, empty
! volta ending and one-play repeat warn, plain repeat clean
{ { "empty-repeat-body" "empty-repeat-alternatives" }
  { "empty-repeat-alternative" } { "degenerate-repeat" } { } }
[ { } { } repeat-section boa 1array
  validate-events issue-kinds
  plain-note 1array { } plain-note 1array 2array
  repeat-section boa 1array validate-events issue-kinds
  plain-note 1array { { } } repeat-section boa 1array
  validate-events issue-kinds
  plain-note 1array { { } { } } repeat-section boa 1array
  validate-events issue-kinds ]
unit-test

! bar total against the meter is an error at that bar;
! pickup plus final complement bar is clean; a bar holding
! a repeat-section is unchecked in the report while the
! strict predicate still fails it
{ { "bar-duration" } 1 { } { } f }
[ 1 bar-of-duration 1/4 bar-of-duration 2array voice-of
  { 4 4 } f validate-voice dup issue-kinds
  swap first bar>>
  1/4 bar-of-duration 1 bar-of-duration
  3/4 bar-of-duration 3array voice-of
  { 4 4 } 1/4 validate-voice issue-kinds
  0 1 1 { } pitched 0 1 1 { } pitched 2array
  { { } { } } repeat-section boa 1array f bar boa
  1array voice-of dup { 4 4 } f validate-voice issue-kinds
  swap { 4 4 } f voice-bars-valid? ]
unit-test

! conflicting declarations: meter score-wide, key and clef
! per staff; the error locates the conflicting voice/bar
{ { "conflicting-time-change" } 1 1
  { "conflicting-key-change" } { "conflicting-clef-change" } }
[ 1 bar-of-duration
  3/4 bar-of-duration { 3 4 } bar-with-time 2array voice-of
  1 bar-of-duration
  1/2 bar-of-duration { 2 4 } bar-with-time 2array voice-of
  2array "treble" swap f f staff boa 1array score-of
  validate-score dup issue-kinds
  swap dup first voice>> swap first bar>>
  1 bar-of-duration 33 9 1 pitch boa "major" key-signature boa
  bar-with-key 1array voice-of
  1 bar-of-duration 33 9 1 pitch boa "minor" key-signature boa
  bar-with-key 1array voice-of
  2array "treble" swap f f staff boa 1array score-of
  validate-score issue-kinds
  1 bar-of-duration "bass" bar-with-clef 1array voice-of
  1 bar-of-duration "tenor" bar-with-clef 1array voice-of
  2array "treble" swap f f staff boa 1array score-of
  validate-score issue-kinds ]
unit-test

! key/clef may differ across staves; invalid header values
! are errors, not throws
{ { } { "invalid-time" } { "invalid-partial" }
  { "invalid-key" } }
[ 1 bar-of-duration "bass" bar-with-clef 1array voice-of
  1array "treble" swap f f staff boa
  1 bar-of-duration "tenor" bar-with-clef 1array voice-of
  1array "bass" swap f f staff boa 2array score-of
  validate-score issue-kinds
  { } score-of { 3 3 } >>time validate-score issue-kinds
  { } score-of 2 >>partial validate-score issue-kinds
  { } score-of "bogus" >>mode validate-score issue-kinds ]
unit-test

! severity filters split the report
{ 1 1 f }
[ 0 3/2 1/4 "tie" <mark> 1array pitched 1array
  validate-events dup validation-errors length
  swap dup validation-warnings length
  swap validation-ok? ]
unit-test

! --- jump markers: performance plan ---
! D.C. al Fine: to the instruction, back to the start,
! stop after Fine; repeats off on the jumped-back pass
{ { { 0 t } { 1 t } { 2 t } { 3 t } { 0 f } { 1 f } } }
[ { { "fine" 1 } { "dc-al-fine" 3 } } 4
  jump-performance-plan ] unit-test

! D.S. al Coda: intro once, segno to To Coda twice,
! then the coda section with repeats taken again
{ { { 0 t } { 1 t } { 2 t } { 3 t } { 1 f } { 2 f }
    { 4 t } { 5 t } } }
[ { { "segno" 1 } { "to-coda" 2 } { "ds-al-coda" 3 }
    { "coda" 4 } } 6 jump-performance-plan ] unit-test

! no instruction: written order, signs inert
{ { { 0 t } { 1 t } { 2 t } } }
[ { { "segno" 1 } } 3 jump-performance-plan ] unit-test

! unperformable structures throw: missing Fine, missing
! segno, duplicated Fine, two instructions, coda sign
! before the instruction
[ { { "dc-al-fine" 2 } } 3 jump-performance-plan ] must-fail
[ { { "fine" 1 } { "ds-al-fine" 2 } } 3
  jump-performance-plan ] must-fail
[ { { "fine" 0 } { "fine" 1 } { "dc-al-fine" 2 } } 3
  jump-performance-plan ] must-fail
[ { { "fine" 0 } { "dc-al-fine" 1 } { "ds-al-fine" 2 } }
  3 jump-performance-plan ] must-fail
[ { { "to-coda" 0 } { "coda" 1 } { "dc-al-coda" 2 } } 3
  jump-performance-plan ] must-fail

! bar jump markers round-trip through attributes
{ { "segno" "fine" } { } }
[ 1 bar-of-duration "segno" bar-with-jump-marker
  "fine" bar-with-jump-marker bar-jump-markers
  1 bar-of-duration bar-jump-markers ] unit-test

[ 1 bar-of-duration "bogus" bar-with-jump-marker ] must-fail

! --- jump validation ---
! missing target and duplicated sign are errors; an
! unused sign and unplayed bars only warn
{ { "missing-jump-target" } { "duplicate-jump-marker" }
  { "unused-jump-marker" } t { "unplayed-bars" } }
[ 1 bar-of-duration
  1 bar-of-duration "dc-al-fine" bar-with-jump-marker
  2array voice-of { 4 4 } f validate-voice issue-kinds
  1 bar-of-duration "segno" bar-with-jump-marker
  1 bar-of-duration "segno" bar-with-jump-marker
  1 bar-of-duration "fine" bar-with-jump-marker
  1 bar-of-duration "ds-al-fine" bar-with-jump-marker
  4array voice-of { 4 4 } f validate-voice issue-kinds
  1 bar-of-duration "segno" bar-with-jump-marker
  1array voice-of { 4 4 } f validate-voice
  dup issue-kinds swap validation-ok?
  1 bar-of-duration "fine" bar-with-jump-marker
  1 bar-of-duration "dc-al-fine" bar-with-jump-marker
  1 bar-of-duration
  3array voice-of { 4 4 } f validate-voice issue-kinds ]
unit-test

! Fine before the segno is outside the repeated section
{ { "jump-target-order" } }
[ 1 bar-of-duration "fine" bar-with-jump-marker
  1 bar-of-duration "segno" bar-with-jump-marker
  1 bar-of-duration "ds-al-fine" bar-with-jump-marker
  3array voice-of { 4 4 } f validate-voice issue-kinds ]
unit-test

! score-wide: Fine declared in the second voice only
! satisfies the first voice's instruction; the same
! segno at two bars across voices is a duplicate
{ { } { "unused-jump-marker" "duplicate-jump-marker" } }
[ 1 bar-of-duration
  1 bar-of-duration "dc-al-fine" bar-with-jump-marker
  2array voice-of
  1 bar-of-duration "fine" bar-with-jump-marker
  1 bar-of-duration
  2array voice-of
  2array "treble" swap f f staff boa 1array score-of
  validate-score issue-kinds
  1 bar-of-duration "segno" bar-with-jump-marker
  1 bar-of-duration
  2array voice-of
  1 bar-of-duration
  1 bar-of-duration "segno" bar-with-jump-marker
  2array voice-of
  2array "treble" swap f f staff boa 1array score-of
  validate-score issue-kinds ] unit-test

! a jump marker inside events is misplaced; invalid or
! duplicated kinds in bar attributes are errors
{ { "misplaced-jump-marker" } { "invalid-jump-marker" }
  { "unused-jump-marker" "duplicate-jump-marker" } }
[ "fine" jump-marker boa 1array validate-events issue-kinds
  1 bar-of-duration clone
  H{ { "jumps" { "bogus" } } } clone >>attributes
  1array voice-of { 4 4 } f validate-voice issue-kinds
  1 bar-of-duration clone
  H{ { "jumps" { "fine" "fine" } } } clone >>attributes
  1array voice-of { 4 4 } f validate-voice issue-kinds ]
unit-test

! quarter-tone spelling: half-integer semi/alter, deviation
! measured from the 24-TET position, validates clean; an
! alter that is not a multiple of 1/2 warns
{ 1/2 t { } { "alter-not-half-integer" } }
[ 28 1/2 35/34 pitch boa dup pitch-alter
  swap pitch-cents-deviation 0.184 - abs 0.001 <
  1/2 35/34 1/4 { } pitched 1array validate-events issue-kinds
  1/3 1 1/4 { } pitched 1array validate-events issue-kinds ]
unit-test

! a key tonic must keep an integer alter
[ 28 1/2 35/34 pitch boa "major" key-signature boa
  key-fifths ] must-fail

! mid-bar clef / staff-change markers validate: bad clef
! name and bad staff target are errors at event level
{ { "invalid-clef" } { "invalid-staff-change" }
  { "invalid-staff-change" } { } }
[ "" clef-change-marker boa 1array validate-events issue-kinds
  -1 staff-change-marker boa 1array validate-events issue-kinds
  1.5 staff-change-marker boa 1array validate-events issue-kinds
  "bass" clef-change-marker boa 1 staff-change-marker boa
  2array validate-events issue-kinds ] unit-test

! validate-score checks the staff-change target against
! the voice's group: 2 is outside a piano staff, 1 is not
:: marker-score ( target -- score )
    target staff-change-marker boa 1array H{ } clone bar boa
    1array f voice-part boa 1array "treble" swap f f staff boa
    { } f voice-part boa 1array "bass" swap f f staff boa
    2array "PianoStaff" swap f f staff-group boa 1array :> staves
    28 0 1 pitch boa "major" "triadic" 440 { 4 4 } f staves
    f f f f f f f score boa ;
{ t f }
[ 2 marker-score validate-score issue-kinds
  "invalid-staff-change" swap member?
  1 marker-score validate-score issue-kinds
  "invalid-staff-change" swap member? ] unit-test

! tempo mark validation: bad metronome value and target
! are errors; a-tempo closes a ritardando span
{ t t t }
[ "metronome" mark-note
  dup marks>> first { 1/4 0 } >>value drop
  1array validate-events [ kind>> ] map
  "invalid-metronome" swap member?
  "ritardando-start" mark-note
  dup marks>> first 0 >>value drop
  1array validate-events [ kind>> ] map
  "invalid-tempo-target" swap member?
  { "ritardando-start" "a-tempo" }
  [ <mark> ] map marks-span-balanced? ] unit-test

! lyric text conventions parse and format as inverses
{ { "a" "begin" f } { "a" "middle" t } { "la" "single" t }
  "-a-_" }
[ "a-" parse-lyric-text 3array
  "-a-_" parse-lyric-text 3array
  "la_" parse-lyric-text 3array
  1 "a" "middle" t lyric-syllable boa lyric-syllable>text ]
unit-test

! lyric validation: rest, chord head, duplicate verse and
! invalid syllable are errors; grace lyric is a warning
{ t t t t t }
[ 1/4 1 "a" "single" f make-lyric-mark 1array rest-event boa
  1array validate-events [ kind>> ] map
  "lyric-on-rest" swap member?
  28 0 1 pitch boa
  1 "a" "single" f make-lyric-mark 1array note-head boa 1array
  1/4 { } chord-event boa 1array validate-events
  [ kind>> ] map "lyric-on-chord-head" swap member?
  28 0 1 pitch boa 1/4
  1 "a" "single" f make-lyric-mark
  1 "b" "single" f make-lyric-mark 2array
  note-event boa 1array validate-events [ kind>> ] map
  "duplicate-lyric-verse" swap member?
  28 0 1 pitch boa 1/4
  "lyric" "bogus" <mark-value> 1array note-event boa
  1array validate-events [ kind>> ] map
  "invalid-lyric" swap member?
  28 0 1 pitch boa 1/4
  "grace" <mark> 1 "a" "single" f make-lyric-mark 2array
  note-event boa 1array validate-events
  dup [ kind>> ] map "lyric-on-grace" swap member?
  swap validation-ok? and ]
unit-test

! --- transposing instruments ---
! valid spellings with a ratio near the spelling; invalid:
! ratio an octave off, negative ratio, alter beyond -2,
! non-interval
{ t t t f f f f }
[ -1 -2 9/10 interval boa valid-transposition?
  -4 -7 2/3 interval boa valid-transposition?
  0 0 81/80 interval boa valid-transposition?
  0 0 2 interval boa valid-transposition?
  -1 -2 -9/10 interval boa valid-transposition?
  2 0 1 interval boa valid-transposition?
  f valid-transposition? ] unit-test

[ 0 0 2 interval boa check-transposition ] must-fail

! concert pitch/key: written D major on a B-flat staff is
! concert C, mode kept (D minor fifths -1 -> C minor -3)
{ 28 0 1 "c" -3 "minor" }
[ 29 2 10/9 pitch boa -1 -2 9/10 interval boa concert-pitch
  [ step>> ] [ semi>> ] [ ratio>> ] tri
  29 2 10/9 pitch boa "minor" key-signature boa
  -1 -2 9/10 interval boa concert-key
  dup tonic>> pitch-letter swap dup key-fifths swap mode>> ]
unit-test

! f interval is the identity for pitch and key
{ t t }
[ 29 2 10/9 pitch boa dup f concert-pitch =
  29 2 10/9 pitch boa "major" key-signature boa
  dup f concert-key = ] unit-test

! group declaration inherited, same redeclaration kept,
! different declaration conflicts in validation and in
! the effective-transposition resolution
:: transposing-score ( staff-iv group-iv -- score )
    { } f voice-part boa 1array "treble" swap staff-iv f
    staff boa 1array "StaffGroup" swap group-iv f
    staff-group boa 1array score-of ;
{ t t t }
[ f -1 -2 9/10 interval boa transposing-score
  score-staff-transpositions first second
  -1 -2 9/10 interval boa transposition=?
  -1 -2 9/10 interval boa -1 -2 9/10 interval boa
  transposing-score validate-score
  [ kind>> "conflicting-transposition" = ] any? not
  -4 -7 2/3 interval boa -1 -2 9/10 interval boa
  transposing-score validate-score
  [ kind>> "conflicting-transposition" = ] any? ] unit-test

[ -4 -7 2/3 interval boa -1 -2 9/10 interval boa
  transposing-score score-staff-transpositions ] must-fail

! invalid interval on a staff is a validation error
{ t }
[ 0 0 2 interval boa f transposing-score validate-score
  [ kind>> "invalid-transposition" = ] any? ] unit-test

! uniform-transposition: shared interval, mixed staves,
! no transposition at all
{ t f t }
[ f -1 -2 9/10 interval boa transposing-score
  uniform-transposition swap
  -1 -2 9/10 interval boa transposition=? and
  { } f voice-part boa 1array "treble" swap
  -1 -2 9/10 interval boa f staff boa
  { } f voice-part boa 1array "bass" swap f f staff boa
  2array score-of uniform-transposition nip
  f f transposing-score uniform-transposition
  swap f = and ] unit-test

! invalid part name / subtitle / compress flag are errors
{ t t t }
[ { } f voice-part boa 1array "treble" swap f 42 staff boa
  1array score-of validate-score issue-kinds
  "invalid-name" swap member?
  { } f voice-part boa 1array "treble" swap f f staff boa
  1array score-of 42 >>subtitle validate-score
  issue-kinds "invalid-name" swap member?
  { } f voice-part boa 1array "treble" swap f f staff boa
  1array score-of 42 >>compress-rests? validate-score
  issue-kinds "invalid-compress-rests" swap member? ] unit-test

! a span starting inside a tuplet and ending after it is
! balanced: container marks are not double-counted
{ { } }
[ 0 1 1/8 "slur-start" <mark> 1array pitched 1array
  2/3 "3/2" tuplet-group boa
  0 1 1/4 "slur-end" <mark> 1array pitched
  2array validate-events issue-kinds ] unit-test

! ensemble-group validation: delimiter, barline?, arity
{ { "invalid-ensemble-group" } }
[ "StaffGroup"
  "treble" { } f f staff boa
  "bass" { } f f staff boa 2array
  f f "line" t ensemble-group boa 1array
  score-of validate-score issue-kinds ] unit-test
{ { "invalid-ensemble-group" } }
[ "StaffGroup"
  "treble" { } f f staff boa 1array
  f f "bracket" t ensemble-group boa 1array
  score-of validate-score issue-kinds ] unit-test

! rehearsal values and the automatic label sequence
{ t t t f f f "A" "Z" "AA" "AB" "12" f }
[ f valid-rehearsal-value? "B" valid-rehearsal-value?
  12 valid-rehearsal-value? "" valid-rehearsal-value?
  0 valid-rehearsal-value? -1 valid-rehearsal-value?
  0 auto-rehearsal-label 25 auto-rehearsal-label
  26 auto-rehearsal-label 27 auto-rehearsal-label
  12 rehearsal-label f rehearsal-label ] unit-test

! notehead kinds
{ t t t t f }
[ "normal" valid-notehead? "x" valid-notehead?
  "diamond" valid-notehead? "harmonic" valid-notehead?
  "slash" valid-notehead? ] unit-test

! rehearsal/notehead/parenthesized validation: bad values
! and placements are errors, duplicates too
{ { "invalid-rehearsal" } { "duplicate-rehearsal" }
  { "invalid-notehead" } { "duplicate-notehead" }
  { "notehead-on-rest" } { "parenthesized-on-rest" }
  { } }
[ 0 1 1/4 "rehearsal" "" <mark-value> 1array pitched
  1array validate-events issue-kinds
  0 1 1/4 "rehearsal" <mark> "rehearsal" "B" <mark-value>
  2array pitched 1array validate-events issue-kinds
  0 1 1/4 "notehead" "slash" <mark-value> 1array pitched
  1array validate-events issue-kinds
  0 1 1/4 "notehead" "x" <mark-value>
  "notehead" "diamond" <mark-value> 2array pitched 1array validate-events issue-kinds
  1/4 "notehead" "x" <mark-value> 1array rest-event boa
  1array validate-events issue-kinds
  1/4 "parenthesized-accidental" <mark> 1array
  rest-event boa 1array validate-events issue-kinds
  0 1 1/4 "rehearsal" <mark>
  "notehead" "harmonic" <mark-value>
  "parenthesized-accidental" <mark> 3array pitched 1array validate-events issue-kinds ] unit-test

! rehearsal on a chord head, notehead/parenthesized on
! the chord event: errors; on heads they are clean
{ { "rehearsal-on-chord-head" } { "notehead-on-chord" }
  { "parenthesized-on-chord" } { } }
[ 28 0 1 pitch boa "rehearsal" <mark> 1array note-head boa
  1array 1/4 { } chord-event boa 1array
  validate-events issue-kinds
  28 0 1 pitch boa { } note-head boa 1array 1/4
  "notehead" "x" <mark-value> 1array chord-event boa
  1array validate-events issue-kinds
  28 0 1 pitch boa { } note-head boa 1array 1/4
  "parenthesized-accidental" <mark> 1array chord-event boa
  1array validate-events issue-kinds
  28 0 1 pitch boa
  "notehead" "x" <mark-value>
  "parenthesized-accidental" <mark> 2array
  note-head boa 1array 1/4 "rehearsal" <mark> 1array
  chord-event boa 1array validate-events issue-kinds ]
unit-test
