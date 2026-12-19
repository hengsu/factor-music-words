USING: kernel music music.forms sequences tools.test ;
IN: music.forms.tests

! rondo: refrain A with episodes B and C gives ABACA
{ { 1 2 1 3 1 } }
[ { { 1 1 } } { { { 2 1 } } { { 3 1 } } } rondo [ pitch ] map ]
unit-test

! sonata rondo: episodes B C B give ABACABA
{ { 1 2 1 3 1 2 1 } }
[ { { 1 1 } } { { { 2 1 } } { { 3 1 } } { { 2 1 } } } rondo [ pitch ] map ]
unit-test

! ternary: ABA
{ { 1 2 1 } }
[ { { 1 1 } } { { 2 1 } } ternary [ pitch ] map ]
unit-test

! binary: AABB
{ { 1 1 2 2 } }
[ { { 1 1 } } { { 2 1 } } binary [ pitch ] map ]
unit-test

! rep: three copies in sequence
{ { 1 1 1 } }
[ { { 1 1 } } 3 rep [ pitch ] map ]
unit-test

! steps: a sequence transposed by 2, then 4
{ { 1 2 4 } }
[ { { 1 1 } } 2 3 steps [ pitch ] map ]
unit-test

! variations: theme, retrograde theme, theme up an octave
{ { 1 5/4 5/4 1 2 5/2 } }
[ { { 1 1 } { 5/4 1 } } { [ retro ] [ 2 up ] } variations [ pitch ] map ]
unit-test

! ostinato: a 2-beat bass under a 5-beat melody repeats 3 times
{ 6 }
[ { { 1 2 } } { { 1 5 } } ostinato first total-dur ]
unit-test
