USING: accessors kernel music.notation.model
       music.notation.pitches sequences tools.test vocabs ;
IN: music.notation.pitches.tests

! 9 octaves x 7 letters x 5 alters
{ 315 }
[ "music.notation.pitches" lookup-vocab vocab-words length ]
unit-test

{ 31 6 45/32 }
[ fis4 [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test

{ 30 3 6/5 }
[ ees4 [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test

{ 27 -2 7/8 }
[ bes3 [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test

{ 28 2 }
[ cisis4 [ step>> ] [ semi>> ] bi ] unit-test

{ 32 5 }
[ geses4 [ step>> ] [ semi>> ] bi ] unit-test

{ 5 -39 }
[ a0 [ step>> ] [ semi>> ] bi ] unit-test

{ 56 48 }
[ c8 [ step>> ] [ semi>> ] bi ] unit-test

{ 28 0 1 }
[ c4 [ step>> ] [ semi>> ] [ ratio>> ] tri ] unit-test
