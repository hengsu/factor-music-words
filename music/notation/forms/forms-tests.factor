USING: accessors arrays kernel locals make math music.notation
       music.notation.forms music.notation.lilypond
       music.notation.model music.notation.pitches
       music.notation.sounding music.notation.tuning sequences
       tools.test ;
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
