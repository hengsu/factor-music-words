USING: kernel music music.forms.rest sequences tools.test ;
IN: music.forms.rest.tests

! canon at the unison: two voices; the follower is delayed by
! 2 beats, so its total duration grows by the delay
{ 2 }
[ { { 1 1 } { 5/4 1 } } 2 1 2 canon length ]
unit-test

{ 4 }
[ { { 1 1 } { 5/4 1 } } 2 1 2 canon second total-dur ]
unit-test

! canon at the fifth: the follower's first sounding note is the
! leader's first note transposed by 3/2
{ 3/2 }
[ { { 1 1 } { 5/4 1 } } 2 3/2 2 canon second second pitch ]
unit-test

! delay-by prepends a rest (pitch f)
{ f }
[ { { 1 1 } } 3 delay-by first pitch ]
unit-test
