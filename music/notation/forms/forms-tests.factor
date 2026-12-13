USING: accessors arrays kernel math music.notation
       music.notation.forms music.notation.lilypond
       music.notation.model music.notation.pitches
       music.notation.sounding music.notation.tuning sequences
       tools.test ;
IN: music.notation.forms.tests

: theme ( -- voice ) [ c4 q , d4 q , e4 h , ] voice ;

! canon at the fifth (design example): second voice is the theme
! strict-transposed, entering after a half rest in its own bar
{ { "c'4 d'4 e'2" "r2 | g'4 a'4 b'2" } }
[ theme 2 fifth-interval 2 canon-notation [ >lilypond ] map ]
unit-test

! sounding of that voice: onsets shifted, ratios x 3/2
! (d is 10/9 in the default triadic tuning, so a is 5/3)
{ { { 2 3/2 1 } { 3 5/3 1 } { 4 15/8 2 } } }
[ theme 2 fifth-interval 2 canon-notation second >sounding ]
unit-test

! round: identity interval, three voices
{ 3 "r1 | c'4 d'4 e'2" }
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
{ "r2 | g'4 a'4 b'2" }
[ theme 2 4 2 canon-diatonic second >lilypond ] unit-test

! transpose maps chord heads and marks, original untouched
{ "<g' b'~ d''>4" "<c' e'~ g'>4" }
[ [ [ c4 , e4 tie , g4 , ] cmn-raw chord q , ] voice :> v
  v fifth-interval transpose-voice >lilypond
  v >lilypond ] unit-test

! transpose recurses into tuplets and repeats
{ "\\tuplet 3/2 { g'8 a'8 b'8 } \\repeat volta 2 { g'4 }" }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    [ [ c4 q , ] ] repeat-twice , ] voice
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
{ 4 }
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
{ 3 }
[ theme theme voice-append bars>> length ] unit-test
