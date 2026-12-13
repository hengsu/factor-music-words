USING: accessors arrays combinators kernel locals math music.notation.model sequences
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
