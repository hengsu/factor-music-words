USING: accessors kernel math music.notation
       music.notation.lilypond music.notation.microtonal
       music.notation.model music.notation.pitches
       music.notation.tuning sequences tools.test vocabs ;
IN: music.notation.microtonal.tests

! 9 octaves x 7 letters x 4 quarter-tone alters
{ 252 }
[ "music.notation.microtonal" lookup-vocab vocab-words length ]
unit-test

! step/semi/ratio: semi is a half-integer, ratio is the
! spelled natural times quarter-tone-factor^(2*alter)
{ 28 1/2 35/34 }
[ cih4 [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test

{ 28 -1/2 34/35 }
[ ceh4 [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test

{ 28 3/2 42875/39304 }
[ cisih4 [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test

{ 28 -3/2 39304/42875 }
[ ceseh4 [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test

{ 30 7/2 }
[ eeh4 [ step>> ] [ semi>> ] bi ] unit-test

{ 175/136 } [ eih4 ratio>> ] unit-test
{ 525/544 } [ bih3 ratio>> ] unit-test
{ 1/2 } [ cih4 pitch-alter ] unit-test
{ -3/2 } [ ceseh4 pitch-alter ] unit-test

! the factor itself: 35/34 = 50.184 cents, +0.184 from the
! 50-cent equal quarter tone; a quarter-tone spelling's
! deviation from its 24-TET position is that same +0.184
{ t } [ quarter-tone-factor ratio-cents 50.184 - abs 0.001 < ]
unit-test

{ t } [ cih4 pitch-cents-deviation 0.184 - abs 0.001 < ]
unit-test

{ t } [ ceh4 pitch-cents-deviation 0.184 + abs 0.001 < ]
unit-test

! the natural resolves in the tuning context: D half-sharp
! follows D (10/9 triadic, 9/8 fifth-chain)
{ 175/153 } [ dih4 ratio>> ] unit-test

{ 315/272 }
[ fifth-chain-tuning [ dih4 ratio>> ] with-tuning ] unit-test

! and under another tonic (G tonic: D resolves to 9/8)
{ 315/272 }
[ g4 [ dih4 ratio>> ] with-tonic ] unit-test

! sharp/flat move between quarter-tone spellings exactly,
! and deviation from the table survives
{ 42875/39304 } [ cih4 sharp ratio>> ] unit-test
{ 39304/42875 } [ ceh4 flat ratio>> ] unit-test
{ 81/80 } [ cih4 comma-up ratio>> cih4 ratio>> / ] unit-test

! LilyPond spells the same names the words are named by
{ "cih'4 ceh'4 cisih'4 ceseh'4 eeh'4 aeseh'4 bih4" }
[ [ cih4 q , ceh4 , cisih4 , ceseh4 , eeh4 , aeseh4 ,
    bih3 , ] cmn >lilypond ]
unit-test

! a quarter-tone note validates clean: alter in range and
! a multiple of 1/2, cents deviation far under 50
{ { } } [ [ cih4 q , ceh4 , ] cmn validate-events ] unit-test
