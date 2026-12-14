USING: accessors arrays kernel locals make math music.notation
       music.notation.forms music.notation.lilypond
       music.notation.microtonal music.notation.model
       music.notation.pitches
       music.notation.sounding music.notation.tuning sequences
       sorting strings tools.test ;
IN: music.notation.forms.tests

: theme ( -- voice ) [ c4 q , d4 q , e4 h , ] voice ;

! canon at the fifth (design example): second voice is the theme
! strict-transposed, entering after a half rest in its own bar
{ { "c'4 d'4 e'2" "s2 | g'4 a'4 b'2" } }
[ theme 2 fifth-interval 2 canon-notation [ >lilypond ] map ]
unit-test

! sounding of that voice: onsets shifted, ratios x 3/2
! (d is 10/9 in the default triadic tuning, so a is 5/3)
{ { { 2 3/2 1 } { 3 5/3 1 } { 4 15/8 2 } } }
[ theme 2 fifth-interval 2 canon-notation second >sounding ]
unit-test

! round: identity interval, three voices
{ 3 "s1 | s1 | c'4 d'4 e'2" }
[ theme 4 0 0 1 interval boa 3 canon-notation
  [ length ] [ third >lilypond ] bi ] unit-test

! strict vs diatonic: a fifth above B is F# (45/16); four steps
! above B stays in key as F natural (8/3)
{ "fis''4" 45/16 }
[ [ b4 q , ] voice fifth-interval transpose-voice
  [ >lilypond ] [ >sounding first second ] bi ] unit-test

{ "f''4" 8/3 }
[ [ b4 q , ] voice 4 diatonic-transpose-voice
  [ >lilypond ] [ >sounding first second ] bi ] unit-test

! diatonic shift preserves comma deviation: d comma-up is 9/8,
! shifted four steps it lands on a at 5/3 x 81/80 = 27/16,
! not the table's 5/3
{ 27/16 }
[ [ d4 comma-up q , ] voice 4 diatonic-transpose-voice
  >sounding first second ] unit-test

! canon-diatonic at four steps
{ "s2 | g'4 a'4 b'2" }
[ theme 2 4 2 canon-diatonic second >lilypond ] unit-test

! transpose maps chord heads and marks, original untouched
{ "<g' b'~ d''>4" "<c' e'~ g'>4" }
[| | [ [ c4 , e4 tie , g4 , ] cmn-raw chord q , ] voice :> v
  v fifth-interval transpose-voice >lilypond
  v >lilypond ] unit-test

! transpose recurses into tuplets and repeats
{ "\\tuplet 3/2 { g'8 a'8 b'8 } \\repeat volta 2 { g'4 }" }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    [ c4 q , ] repeat-twice , ] voice
  fifth-interval transpose-voice >lilypond ] unit-test

! transpose-events: flat stream with rest, barline and chord;
! spliced back into a voice it engraves transposed, and the
! original sequence is not mutated
{ "g'4 r4 | <g' b' d''>4" "c'4 r4 | <c' e' g'>4" }
[| | [ c4 q , r q , barline ,
       [ c4 , e4 , g4 , ] cmn-raw chord q , ] cmn :> seq
  [ seq fifth-interval transpose-events % ] voice >lilypond
  [ seq % ] voice >lilypond ] unit-test

! transpose-events moves a key-change marker's tonic too
{ 30 4 5/4 }
[ [ a3 "major" key-change , c4 q , ] cmn
  fifth-interval transpose-events first tonic>>
  [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test

! diatonic-transpose-events: alter travels, ratio re-resolves,
! comma deviation preserved (d5 comma-up at 9/4, four steps
! up is a5 at 10/3 x 81/80 = 27/8)
{ "f''4 a''4" 27/8 }
[| | [ b4 q , d5 comma-up q , ] cmn
  4 diatonic-transpose-events :> seq
  [ seq % ] voice >lilypond
  seq second pitch>> ratio>> ] unit-test

! delay decomposition: 3 beats = half + quarter spacer rests,
! own bar; zero delay is the identity
{ "s2 s4 | c'4 d'4 e'2" "c'4 d'4 e'2" "s1 | s1 | c'4 d'4 e'2" }
[ theme 3 delay-voice >lilypond theme 0 delay-voice >lilypond
  theme 8 delay-voice >lilypond ]
unit-test

{ 5/2 }
[ theme 5/2 delay-voice voice-total-beats theme
  voice-total-beats - ] unit-test

! voice-total-beats expands repeats and scales tuplets
{ 8 }
[ [ [ c4 q , d4 q , ] [ e4 h , ] [ f4 h , ] repeat-volta , ]
  voice voice-total-beats ] unit-test

! rondo ABACA: bar sequence and content
{ 5 "c'4 | d'4 | c'4 | e'4 | c'4" }
[ [ c4 q , ] voice
  { [ [ d4 q , ] voice ] [ [ e4 q , ] voice ] }
  [ call( -- v ) ] map rondo-notation
  [ bars>> length ] [ >lilypond ] bi ] unit-test

! ternary and binary
{ "c'4 | d'4 | c'4" "c'4 | c'4 | d'4 | d'4" }
[ [ c4 q , ] voice [ d4 q , ] voice ternary-notation >lilypond
  [ c4 q , ] voice [ d4 q , ] voice binary-notation >lilypond ]
unit-test

! variations: theme, then each transformation
{ "c'4 d'4 e'2 | g'4 a'4 b'2 | c'4 d'4 e'2" }
[ theme { [ fifth-interval transpose-voice ]
          [ 0 diatonic-transpose-voice ] }
  variations-notation >lilypond ] unit-test

! ostinato: one-beat bass repeated to cover eight beats
{ 8 8 }
[ [ c3 q , ] voice [ c4 w , c4 w , ] voice ostinato-notation
  [ first voice-total-beats ] [ second voice-total-beats ] bi ]
unit-test

! steps: strict sequence up a fifth each time
{ "c'4 d'4 | g'4 a'4 | d''4 e''4" }
[ [ c4 q , d4 q , ] voice fifth-interval 3 steps-notation
  >lilypond ] unit-test

! steps-diatonic: tonal sequence up two steps each time
{ "c'4 | e'4 | g'4" }
[ [ c4 q , ] voice 2 3 steps-diatonic-notation >lilypond ]
unit-test

! seq-voices / voice-append concatenate bars
{ 2 }
[ theme theme voice-append bars>> length ] unit-test

! --- repeat folding ---

! single bar three times: plain repeat, sounding unchanged
{ "\\repeat volta 3 { c'4 }" t { { 0 1 1 } { 1 1 1 } { 2 1 1 } } }
[| | [ c4 q , barline , c4 q , barline , c4 q , ] voice :> v
  v fold-repeats >lilypond
  v fold-repeats >sounding v >sounding =
  v fold-repeats >sounding ] unit-test

! two-bar block twice, with prefix and suffix bars kept
{ "e'4 | \\repeat volta 2 { c'4 | d'4 } | f'4" t }
[| | [ e4 q , barline , c4 q , barline , d4 q , barline ,
    c4 q , barline , d4 q , barline , f4 q , ] voice :> v
  v fold-repeats >lilypond
  v fold-repeats >sounding v >sounding = ] unit-test

! four identical bars prefer one volta 4 over volta 2 of pairs;
! two separate pairs fold in successive passes to a fixpoint
{ "\\repeat volta 4 { c'4 }"
  "\\repeat volta 2 { c'4 } | \\repeat volta 2 { d'4 }" }
[ [ c4 q , barline , c4 q , barline , c4 q , barline , c4 q , ]
  voice fold-repeats >lilypond
  [ c4 q , barline , c4 q , barline , d4 q , barline , d4 q , ]
  voice fold-repeats >lilypond ] unit-test

! volta: body with two endings, then three endings
{ "\\repeat volta 2 { c'4 | d'4 } \\alternative { { e'4 } { f'4 } }" t
  "\\repeat volta 3 { c'4 } \\alternative { { d'4 } { e'4 } { f'4 } }" }
[| | [ c4 q , barline , d4 q , barline , e4 q , barline ,
    c4 q , barline , d4 q , barline , f4 q , ] voice :> v
  v fold-repeats >lilypond
  v fold-repeats >sounding v >sounding =
  [ c4 q , barline , d4 q , barline , c4 q , barline , e4 q ,
    barline , c4 q , barline , f4 q , ]
  voice fold-repeats >lilypond ] unit-test

! nested: a bar already containing a repeat, itself repeated
{ "\\repeat volta 2 { \\repeat volta 2 { c'4 } }" t }
[| | [ [ c4 q , ] repeat-twice , barline ,
    [ c4 q , ] repeat-twice , ] voice :> v
  v fold-repeats >lilypond
  v fold-repeats >sounding v >sounding = ] unit-test

! chords, tuplets, rests, and spacers fold when identical
{ "\\repeat volta 2 { <c' e' g'>4 \\tuplet 3/2 { c'8 d'8 e'8 } r4 s4 }" t }
[| | [ [ c4 , e4 , g4 , ] cmn-raw chord q ,
    [ c4 e , d4 e , e4 e , ] cmn-raw triplet , r q , spacer q ,
    barline ,
    [ c4 , e4 , g4 , ] cmn-raw chord q ,
    [ c4 e , d4 e , e4 e , ] cmn-raw triplet , r q , spacer q , ]
  voice :> v
  v fold-repeats >lilypond
  v fold-repeats >sounding v >sounding = ] unit-test

! no adjacent repetition: unchanged
{ "c'4 | d'4 | e'4" 3 }
[ [ c4 q , barline , d4 q , barline , e4 q , ] voice
  fold-repeats [ >lilypond ] [ bars>> length ] bi ] unit-test

! differing marks or ratio prevent folding
{ "c'4\\mf | c'4\\f | c'4\\mf" "c'4 | c'4 | c'4" }
[ [ c4 q mf , barline , c4 q forte , barline , c4 q mf , ]
  voice fold-repeats >lilypond
  [ c4 comma-up q , barline , c4 q , barline ,
    c4 comma-up q , ] voice fold-repeats >lilypond ] unit-test

! structural equality: marks and ratio count, spelling counts
{ t f f }
[ [ c4 q mf , ] voice bars>> first
  [ c4 q mf , ] voice bars>> first bar=
  [ c4 q mf , ] voice bars>> first
  [ c4 q forte , ] voice bars>> first bar=
  [ c4 comma-up q , ] voice bars>> first
  [ c4 q , ] voice bars>> first bar= ] unit-test

! original voice unmutated by folding
{ "c'4 | c'4 | c'4" 3 }
[| | [ c4 q , barline , c4 q , barline , c4 q , ] voice :> v
  v fold-repeats drop v [ >lilypond ] [ bars>> length ] bi ]
unit-test

! binary form output folds back to two repeats
{ "\\repeat volta 2 { c'4 } | \\repeat volta 2 { d'4 }" }
[ [ c4 q , ] voice [ d4 q , ] voice binary-notation
  fold-repeats >lilypond ] unit-test

! score wrapper folds every staff in a piano grand staff
{ "\\new PianoStaff << \\new Staff { \\clef treble \\key c \\major \\time 4/4 { \\repeat volta 2 { c'4 } } } \\new Staff { \\clef bass \\key c \\major \\time 4/4 { \\repeat volta 2 { c4 } } } >>" }
[ [ [ c4 q , barline , c4 q , ] voice 1array treble-staff
    [ c3 q , barline , c3 q , ] voice 1array bass-staff
    2array piano-staff 1array <score> ]
  call fold-repeats-score >lilypond ] unit-test

! key signatures transpose with the voice (strict: A major up
! a fifth is E major; diatonic shift keeps the mode)
{ "e" "major" }
[ [ a3 "major" key-change , a4 q , ] voice
  fifth-interval transpose-voice bars>> first bar-key
  [ tonic>> pitch-letter ] [ mode>> ] bi ]
unit-test

! bars differing only in key signature do not fold together
{ 2 }
[ [ a4 q , barline , a3 "major" key-change , a4 q , ] voice
  fold-repeats bars>> length ]
unit-test

! meter/clef attributes carry through transposition
! unchanged (only the key tonic is a pitch), original intact
{ { 3 4 } "bass" { 3 4 } "bass" }
[| | [ 3 4 time-change , "bass" clef-change , a4 q , ] voice
  :> v v fifth-interval transpose-voice bars>> first
  [ bar-time ] [ bar-clef ] bi
  v 2 diatonic-transpose-voice bars>> first
  [ bar-time ] [ bar-clef ] bi ] unit-test

! bars differing only in meter or clef do not fold;
! identical attributed bars compare equal with bar= but
! still do not fold (folding would drop the change);
! plain bars after a change bar fold among themselves
{ 2 2 t 2 2 }
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  fold-repeats bars>> length
  [ c4 q , barline , "bass" clef-change , c4 q , ] voice
  fold-repeats bars>> length
  [ 3 4 time-change , c4 q , barline ,
    3 4 time-change , c4 q , ] voice
  dup bars>> first2 bar=
  swap fold-repeats bars>> length
  [ 3 4 time-change , c4 q , barline , c4 q ,
    barline , c4 q , ] voice fold-repeats bars>> length ]
unit-test

! span-boundary check: a span crossing the fold boundary
! skips that candidate (no error); balanced inside, wholly
! outside, and enclosing spans still fold
{ "c'4( | c'4( | d'4))" 3
  "\\repeat volta 2 { c'4( d'4) }" t
  "c'4( | \\repeat volta 2 { d'4 } | e'4)" }
[| | [ c4 q slur-start , barline , c4 q slur-start , barline ,
    d4 q slur-end slur-end , ] voice fold-repeats
  [ >lilypond ] [ bars>> length ] bi
  [ c4 q slur-start , d4 q slur-end , barline ,
    c4 q slur-start , d4 q slur-end , ] voice :> v
  v fold-repeats >lilypond
  v fold-repeats >sounding v >sounding =
  [ c4 q slur-start , barline , d4 q , barline , d4 q ,
    barline , e4 q slur-end , ] voice fold-repeats >lilypond ]
unit-test

! hairpin opened before the block, dynamic inside it: the
! dynamic would close the hairpin on the first playing, so
! no fold; hairpin balanced inside folds
{ "c'4\\< | d'4\\f | d'4\\f | e'4"
  "\\repeat volta 2 { c'4\\< d'4\\f }" }
[ [ c4 q cresc-start , barline , d4 q forte , barline ,
    d4 q forte , barline , e4 q , ]
  voice fold-repeats >lilypond
  [ c4 q cresc-start , d4 q forte , barline ,
    c4 q cresc-start , d4 q forte , ]
  voice fold-repeats >lilypond ]
unit-test

! ottava, beam and pedal spans follow the same rule;
! an unbalanced volta ending does not fold
{ "c'4 | d'4( | c'4 | e'4 | f'4)"
  "\\repeat volta 2 { c'4\\sustainOn d'4\\sustainOff }"
  "c'8[ d'8 | c'8[ d'8 | e'4]]" 3 }
[ [ c4 q , barline , d4 q slur-start , barline , c4 q ,
    barline , e4 q , barline , f4 q slur-end , ]
  voice fold-repeats >lilypond
  [ c4 q pedal-start , d4 q pedal-end , barline ,
    c4 q pedal-start , d4 q pedal-end , ]
  voice fold-repeats >lilypond
  [ c4 e beam-start , d4 e , barline , c4 e beam-start ,
    d4 e , barline , e4 q beam-end beam-end , ]
  voice fold-repeats [ >lilypond ] [ bars>> length ] bi ]
unit-test

{ 3 }
[ [ c6 q ottava-up , barline , c6 q ottava-up , barline ,
    c5 q ottava-end ottava-end , ]
  voice fold-repeats bars>> length ] unit-test

! voice-total-beats follows the jump plan
{ 4 5 }
[ [ c4 q , fine , barline , d4 q , barline , e4 q ,
    dc-al-fine , ] voice voice-total-beats
  [ c4 q , barline , segno , d4 q , to-coda , barline ,
    e4 q , ds-al-coda , barline , coda , f4 q , ] voice
  voice-total-beats ] unit-test

! fold-repeats does not fold a voice with a jump
! instruction (folding would change the jumped-back
! pass), but inert signs do not block it
{ 3 "\\repeat volta 2 { c'4 }" }
[ [ c4 q , fine , barline , c4 q , barline , c4 q ,
    dc-al-fine , ] voice fold-repeats bars>> length
  [ c4 q , barline , c4 q , ] voice fold-repeats
  >lilypond ] unit-test

! transposition preserves jump signs on their bars
{ { { "fine" } { "dc-al-fine" } } }
[ [ c4 q , fine , barline , d4 q , dc-al-fine , ] voice
  fifth-interval transpose-voice
  bars>> [ bar-jump-markers ] map ] unit-test

! diatonic shift carries a quarter-tone alter with it and
! re-resolves the natural: C half-sharp up two steps is
! E half-sharp (5/4 * 35/34)
{ "eih'4" }
[ [ cih4 q , ] voice 2 diatonic-transpose-voice >lilypond ]
unit-test

! --- re-notation: retrograde, augmentation, inversion ---

! Property helpers: the sounding a transform must produce,
! computed from the original sounding alone.
:: mirror-sounding ( voice -- sounding )
    voice voice-total-beats :> total
    voice >sounding [ first3 :> dur :> ratio :> onset
        total onset dur + - ratio dur 3array ] map sort ;

:: scaled-sounding ( voice factor -- sounding )
    voice >sounding [ first3 :> dur :> ratio :> onset
        onset factor * ratio dur factor * 3array ] map ;

:: errors-of ( voice -- errors )
    voice 1array treble-staff 1array <score>
    validate-score validation-errors ;

: renot-theme ( -- voice )
    [ c4 q mf slur-start tie , c4 q , d4 q , e4 q , barline ,
      f4 h cresc-start , g4 h forte slur-end , ] voice ;

! decompose-duration: fewest writable pieces, larger first;
! exact or an error, never an approximation
{ { 3/4 } { 1/4 1/16 } { 7/4 1/4 } { 3/128 1/64 } { 7/8 } }
[ 3/4 decompose-duration 5/16 decompose-duration
  2 decompose-duration 5/128 decompose-duration
  7/8 decompose-duration ] unit-test

[ 1/12 decompose-duration ] must-fail
[ 5/256 decompose-duration ] must-fail
[ 0 decompose-duration ] must-fail

! decompose-duration-at: show the beat and the bar middle.
! A half note on beat 2 of 4/4 splits at the middle, on
! beats 1 and 3 it stays whole; a dotted quarter on beat 2
! splits, on beat 1 it stays; an offbeat quarter splits at
! the beat; a half note on beat 2 of 3/4 stays whole
{ { 1/4 1/4 } { 1/2 } { 1/2 } { 3/4 } { 1/4 1/8 } { 3/8 }
  { 1/8 1/8 } { 1/8 1/8 } { 1/2 } { 1/4 1/2 } }
[ 1/2 1/4 { 4 4 } decompose-duration-at
  1/2 0 { 4 4 } decompose-duration-at
  1/2 1/2 { 4 4 } decompose-duration-at
  3/4 0 { 4 4 } decompose-duration-at
  3/8 1/4 { 4 4 } decompose-duration-at
  3/8 0 { 4 4 } decompose-duration-at
  1/4 3/8 { 4 4 } decompose-duration-at
  1/4 1/8 { 4 4 } decompose-duration-at
  1/2 1/4 { 3 4 } decompose-duration-at
  3/4 1/4 { 4 4 } decompose-duration-at ] unit-test

! compound groups: a half note in 6/8 splits at the second
! dotted beat, the whole bar stays dotted-half, 9/8 splits
! into dotted quarters, 12/8 likewise; a quarter crossing
! a group boundary splits into eighths
{ { 3/8 1/8 } { 3/4 } { 3/8 } { 3/8 3/8 } { 3/8 1/8 }
  { 1/8 1/8 } { 1/8 1/8 } }
[ 1/2 0 { 6 8 } decompose-duration-at
  3/4 0 { 6 8 } decompose-duration-at
  3/8 3/8 { 6 8 } decompose-duration-at
  3/4 0 { 9 8 } decompose-duration-at
  1/2 3/8 { 12 8 } decompose-duration-at
  1/4 1/4 { 6 8 } decompose-duration-at
  1/4 1/8 { 6 8 } decompose-duration-at ] unit-test

! pickup positions and barline crossing: a quarter pickup
! sits at 3/4 in 4/4 and stays whole; longer values split
! at the barline, then decompose in the next bar
{ { 1/4 } { 1/4 1/4 } { 1/4 1/2 } { 1/2 1/2 } }
[ 1/4 3/4 { 4 4 } decompose-duration-at
  1/2 3/4 { 4 4 } decompose-duration-at
  3/4 3/4 { 4 4 } decompose-duration-at
  1 1/2 { 2 2 } decompose-duration-at ] unit-test

! subdivision alignment: an eighth starting on a sixteenth
! splits at the eighth boundary, a dotted eighth starting
! on an eighth splits at the beat
{ { 1/16 1/16 } { 1/8 1/16 } { 1/16 1/8 1/16 } }
[ 1/8 1/16 { 4 4 } decompose-duration-at
  3/16 1/8 { 4 4 } decompose-duration-at
  1/4 1/16 { 4 4 } decompose-duration-at ] unit-test

! exactness: every decomposition sums to the duration,
! across meters and positions (including unwritable-in-
! place starts, which fall back to fewest rule breaks)
{ t }
[ { { 4 4 } { 3 4 } { 6 8 } { 9 8 } { 12 8 } { 5 8 } }
  [| meter |
      { 0 1/16 1/8 1/4 3/8 1/2 } [| position |
          { 1/16 1/8 3/16 1/4 3/8 1/2 5/8 3/4 1 }
          [| duration |
              duration position meter decompose-duration-at
              sum duration =
          ] all?
      ] all?
  ] all? ] unit-test

[ 1/2 0 { 4 3 } decompose-duration-at ] must-fail
[ 1/2 -1/4 { 4 4 } decompose-duration-at ] must-fail
[ 1/12 0 { 4 4 } decompose-duration-at ] must-fail

! rebar-events: tie-split at the barline, pickup first bar
{ "c'1~ | c'2 d'4" { 1/4 1 } }
[ [ c4 w. , d4 q , ] cmn 1 1 rebar-events
  f voice-part boa >lilypond
  [ c4 q , d4 q , e4 q , f4 q , g4 q , ] cmn 1 1/4 rebar-events [ bar-total ] map ] unit-test

! rebar-events is beat-aware: a syncopated half note ties
! across the bar middle as two quarters, a rest splits the
! same way, and compound time stated exactly splits at
! the dotted beat (the duration guess would read 3/4)
{ "c'4 d'4~ d'4 e'4" "c'4 r4 r4 e'4" "d'4.~ d'8 e'8" }
[ [ c4 q , d4 h , e4 q , ] cmn 1 1 rebar-events
  f voice-part boa >lilypond
  [ c4 q , r h , e4 q , ] cmn 1 1 rebar-events
  f voice-part boa >lilypond
  [ d4 h , e4 e , ] cmn { 6 8 } 3/4 rebar-events/time
  f voice-part boa >lilypond ] unit-test

! pickup re-barring: the pickup quarter sits at the end of
! the meter; the following half note on beat 2 of the full
! bar still splits at the middle
{ "c'4 | d'4 e'4~ e'4 f'4" { 1/4 1 } }
[ [ c4 q , d4 q , e4 h , f4 q , ] cmn 1 1/4 rebar-events
  [ f voice-part boa >lilypond ]
  [ [ bar-total ] map ] bi ] unit-test

! retrograde and augmentation inherit beat-aware splits:
! the reversed half note lands on beat 2 and ties across
! the middle; a declared 6/8 voice augmented by 2 splits
! its half note at the dotted beat. Sounding is invariant
! and both validate clean
{ "e'4 d'4~ d'4 c'4" t { }
  "\\time 6/8 c'2. | d'4.~ d'8 e'4" t { } }
[ [ c4 q , d4 h , e4 q , ] voice
  [ retrograde-voice >lilypond ]
  [ dup retrograde-voice >sounding
    swap mirror-sounding = ]
  [ retrograde-voice errors-of ] tri
  [ 6 8 time-change , c4 q. , d4 q , e4 e , ] voice
  [ 2 augment-voice >lilypond ]
  [ dup 2 augment-voice >sounding
    swap 2 scaled-sounding = ]
  [ 2 augment-voice errors-of ] tri ] unit-test

! retrograde sounding is the mirror of the original
! (ties merged, onsets mirrored), bars mirror, no errors
{ t { 1 1 } { } }
[ renot-theme retrograde-voice >sounding
  renot-theme mirror-sounding =
  renot-theme retrograde-voice voice-bar-totals
  renot-theme retrograde-voice errors-of ] unit-test

! ties reverse: the merged duration survives, on the
! reversed pair; chord head ties reverse per head
{ "d'2 c'4~ c'4" { { 0 10/9 2 } { 2 1 2 } }
  "d'2 <c' e'~ g'>4 <c' e' g'>4" }
[ [ c4 q tie , c4 q , d4 h , ] voice retrograde-voice
  [ >lilypond ] [ >sounding ] bi
  [ [ c4 , e4 tie , g4 , ] cmn-raw chord q ,
    [ c4 , e4 , g4 , ] cmn-raw chord q , d4 h , ] voice
  retrograde-voice >lilypond ] unit-test

! span marks swap, hairpins flip (including one closed by
! a dynamic), dynamics move with their note
{ "e'2\\f(\\> d'4 c'4\\mf)\\!" }
[ [ c4 q mf slur-start cresc-start , d4 q ,
    e4 h forte slur-end , ] voice
  retrograde-voice >lilypond ] unit-test

! grace notes stay with the main note they precede
{ "e'2 d'4 \\grace { d''8 } c'4" t }
[ [ d5 grace e , c4 q , d4 q , e4 h , ] voice
  dup retrograde-voice >lilypond
  swap dup retrograde-voice >sounding
  swap mirror-sounding = ] unit-test

! tuplets reverse inside and mirror in sounding
{ "e'2 d'4 \\tuplet 3/2 { e'8 d'8 c'8 }" t }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    d4 q , e4 h , ] voice
  dup retrograde-voice >lilypond
  swap dup retrograde-voice >sounding
  swap mirror-sounding = ] unit-test

! repeat-sections expand before reversal (volta included)
{ t t }
[ [ [ c4 q , d4 q , ] repeat-twice , e4 h , ] voice
  dup retrograde-voice >sounding swap mirror-sounding =
  [ [ c4 q , d4 q , ] [ e4 h , ] [ f4 h , ] repeat-volta , ]
  voice dup retrograde-voice >sounding
  swap mirror-sounding = ] unit-test

! a pickup mirrors to a final short bar
{ { 1 1 1/4 } t }
[ [ c4 q , barline , d4 q , e4 q , f4 q , g4 q , barline ,
    a4 h , b4 h , ] voice
  dup retrograde-voice voice-bar-totals
  swap dup retrograde-voice >sounding
  swap mirror-sounding = ] unit-test

! ottava intervals mirror; the end mark lands on the
! first event after the reversed span
{ "c''4 \\ottava #1 d'''4 c'''4 \\ottava #0 c'4" { } }
[ [ c4 q , c6 q ottava-up , d6 q , c5 q ottava-end , ] voice
  retrograde-voice [ >lilypond ] [ errors-of ] bi ]
unit-test

! retrograde of retrograde sounds as the original;
! rests and spacers mirror as silence
{ t t }
[ renot-theme dup retrograde-voice retrograde-voice
  >sounding swap >sounding =
  [ c4 q , r q , spacer q , d4 h , ] voice
  dup retrograde-voice >sounding swap mirror-sounding = ]
unit-test

! jump instructions are an error for re-barring transforms
! but inversion preserves them; mid-voice key changes drop,
! the first bar's declaration is kept
[ [ c4 q , fine , barline , d4 q , dc-al-fine , ] voice
  retrograde-voice ] must-fail
[ [ c4 q , fine , barline , d4 q , dc-al-fine , ] voice
  2 augment-voice ] must-fail

{ "c'4 \\textEndMark \"Fine\" | bes4 \\textEndMark \"D.C. al Fine\""
  { "major" f } }
[ [ c4 q , fine , barline , d4 q , dc-al-fine , ] voice
  c4 invert-voice >lilypond
  [ a3 "major" key-change , a4 q , b4 q , cis5 h , barline ,
    a3 "minor" key-change , a4 q , b4 q , c5 h , ] voice
  retrograde-voice bars>>
  [ bar-key [ mode>> ] [ f ] if* ] map ] unit-test

! augmentation scales sounding exactly, bars fill the
! meter, and the result validates
{ t { 1 1 1 1 } { } }
[ renot-theme dup 2 augment-voice >sounding
  swap 2 scaled-sounding =
  renot-theme 2 augment-voice voice-bar-totals
  renot-theme 2 augment-voice errors-of ] unit-test

! augmentation tie-splits across barlines; chord heads
! all tie between pieces
{ "c'1~ | c'2 d'2" "<c'~ e'~ g'~>1 | <c' e' g'>2 d'2 | e'1~ | e'1" }
[ [ c4 h. , d4 q , ] voice 2 augment-voice >lilypond
  [ [ c4 , e4 , g4 , ] cmn-raw chord h. , d4 q , barline ,
    e4 w , ] voice 2 augment-voice >lilypond ] unit-test

! rational factors and inferred meter (3/4 by bar totals);
! a scaled total off the meter leaves a short final bar
{ { 3/4 3/4 3/4 } t { 1 1/2 } }
[ [ c4 q , d4 q , e4 q , barline , f4 q , g4 q , a4 q , ]
  voice 3/2 augment-voice voice-bar-totals
  renot-theme dup 3/2 augment-voice >sounding
  swap 3/2 scaled-sounding =
  [ c4 w , ] voice 3/2 augment-voice voice-bar-totals ]
unit-test

! diminution scales sounding; bad factors are errors
{ t "c'4 d'4 e'2" }
[ renot-theme dup 1/2 diminish-voice >sounding
  swap 1/2 scaled-sounding =
  [ c4 h , d4 h , barline , e4 w , ] voice
  1/2 diminish-voice >lilypond ] unit-test

[ renot-theme 1 diminish-voice ] must-fail
[ renot-theme 0 augment-voice ] must-fail
[ renot-theme -2 augment-voice ] must-fail
[ [ c4 s , d4 s , e4 s , f4 s , ] voice
  1/16 diminish-voice ] must-fail

! tuplets keep scale with inner durations scaled; one
! crossing a re-barred barline is an error; grace
! durations do not scale
{ "\\tuplet 3/2 { c'4 d'4 e'4 } d'2 | e'1" }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    d4 q , e4 h , ] voice
  2 augment-voice >lilypond ] unit-test

{ t }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    d4 q , e4 h , ] voice
  dup 2 augment-voice >sounding
  swap 2 scaled-sounding = ] unit-test

{ "\\grace { d''8 } c'2 d'2 | e'1" }
[ [ d5 grace e , c4 q , d4 q , e4 h , ] voice
  2 augment-voice >lilypond ] unit-test

[ [ d4 q. , [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    e4 q. , ] voice
  2 augment-voice ] must-fail

! a pickup scales with the music; augment then diminish
! sounds as the original
{ { 1/2 1 1 1 1 } t }
[ [ c4 q , barline , d4 q , e4 q , f4 q , g4 q , barline ,
    a4 h , b4 h , ] voice
  2 augment-voice voice-bar-totals
  renot-theme dup 2 augment-voice 1/2 diminish-voice
  >sounding swap >sounding = ] unit-test

! strict inversion negates the interval from the axis in
! step, semi, and ratio (reciprocal about the axis)
{ -2 -4 4/5 { { 0 4/5 1 } } }
[ [ e4 q , ] voice c4 invert-voice
  bars>> first events>> first pitch>> c4 pitch-interval
  [ dstep>> ] [ dsemi>> ] [ ratio>> ] tri
  [ e4 q , ] voice c4 invert-voice >sounding ] unit-test

! diatonic inversion reflects steps, alter accompanies,
! comma deviation is preserved (d comma-up about C lands
! on B at 15/16 x 81/80)
{ { { 0 5/6 2 } } { { 0 243/256 1 } } "c'4 b4 a2" }
[ [ e4 h , ] voice 28 diatonic-invert-voice >sounding
  [ d4 comma-up q , ] voice 28 diatonic-invert-voice
  >sounding
  [ c4 q , d4 q , e4 h , ] voice
  28 diatonic-invert-voice >lilypond ] unit-test

! inversion preserves bars, repeats, and meter/clef
! attributes; key tonics invert with the notes
{ t "e" "major" { } }
[ [ [ c4 q , d4 q , ] repeat-twice , e4 h , ] voice
  dup c4 invert-voice bars>> length
  swap bars>> length =
  [ a3 "major" key-change , a4 q , b4 q , cis5 h , ] voice
  c4 invert-voice bars>> first bar-key
  [ tonic>> pitch-letter ] [ mode>> ] bi
  renot-theme c4 invert-voice errors-of ] unit-test

! retrograde inversion composes, and the two operations
! commute in sounding
{ t t }
[ renot-theme dup c4 retrograde-invert-voice >sounding
  swap c4 invert-voice mirror-sounding =
  renot-theme dup c4 retrograde-invert-voice >sounding
  swap retrograde-voice c4 invert-voice >sounding = ]
unit-test

! score wrappers: pickup/complement mirror re-derives
! partial, augmentation scales it, inversion inverts the
! tonic; all validate without errors
{ 3/4 { } 1/2 { } "g" "g" }
[ [ c4 q , barline , d4 q , e4 q , f4 q , g4 q , barline ,
    a4 h. , ] voice 1array treble-staff 1array <score>
  1/4 pickup retrograde-score
  [ partial>> ] [ validate-score validation-errors ] bi
  [ c4 q , barline , d4 q , e4 q , f4 q , g4 q , barline ,
    a4 q , b4 q , c5 q , d5 q , ] voice
  1array treble-staff 1array <score> 1/4 pickup
  2 augment-score
  [ partial>> ] [ validate-score validation-errors ] bi
  theme 1array treble-staff 1array <score>
  e4 invert-score tonic>> pitch-letter
  theme 1array treble-staff 1array <score>
  30 diatonic-invert-score tonic>> pitch-letter ] unit-test

! originals are not mutated by any transform; the empty
! voice is its own transform
{ t t t 0 }
[ renot-theme dup >lilypond
  swap dup retrograde-voice drop >lilypond =
  renot-theme dup >lilypond
  swap dup 2 augment-voice drop >lilypond =
  renot-theme dup >lilypond
  swap dup c4 invert-voice drop >lilypond =
  { } f voice-part boa retrograde-voice bars>> length ]
unit-test

! markers: transpose/invert preserve them, retrograde
! drops them (re-notation contract), event= compares
! the staff target
{ t t t f }
[ [ c4 q , "bass" clef-change , d4 q , ]
  voice fifth-interval transpose-voice >lilypond
  "\\clef bass" swap subseq?
  [ c4 q , 1 staff-change , d4 q , ] voice
  retrograde-voice >lilypond "change Staff" swap subseq? not
  1 staff-change-marker boa 1 staff-change-marker boa event=
  1 staff-change-marker boa 0 staff-change-marker boa event= ]
unit-test

! lyrics travel with their notes: transpose and augment
! keep them, retrograde reverses hyphenation and drops
! the extender, fold-repeats compares syllables
{ t t t t }
[ [ c4 q "a-" lyric , d4 "-men_" lyric , ] voice
  fifth-interval transpose-voice >lilypond
  "a -- men __" swap subseq?
  [ c4 q "a-" lyric , d4 "-men_" lyric , ] voice
  2 augment-voice >lilypond "a -- men __" swap subseq?
  [ c4 q "a-" lyric , d4 "-men_" lyric , ] voice
  retrograde-voice >lilypond "men -- a" swap subseq?
  [ c4 q "la" lyric , barline , c4 q "la" lyric , barline ,
    c4 q "la" lyric , barline , ] voice fold-repeats
  bars>> first events>> first repeat-section? ]
unit-test

! transpose-voice on a transposing staff moves the written
! pitch; the staff interval is unchanged, so concert
! pitch moves by the same interval (written D -> E sounds
! C -> D at 9/8 under the B-flat staff)
{ t t { { 0 9/8 1 } } }
[| | [ d4 q , ] voice 1array treble-staff
  b-flat-transposition transposing :> staff
  staff voices>> first fifth-interval transpose-voice
  1array staff clone swap >>voices :> moved
  moved transposition>> b-flat-transposition
  transposition=?
  moved voices>> first bars>> first events>> first
  pitch>> pitch-letter "a" =
  [ d4 q , ] voice major-tone-interval transpose-voice
  1array treble-staff b-flat-transposition transposing
  >sounding ] unit-test

! score wrappers preserve staff transpositions
{ t }
[ [ d4 q , ] voice 1array treble-staff
  b-flat-transposition transposing 1array <score>
  d4 invert-score staves>> first transposition>>
  b-flat-transposition transposition=? ] unit-test
