! Factor Music Words -- rests, delayed entries and canon.
!
! Split out of music.forms: these words touch rests, and a rest is
! a note whose pitch is f, which has no place in the Lean bridge's
! Note model (pitch : Rat). Keeping them in their own vocabulary
! lets music.forms carry bridge declarations, laws and cases that
! verify as a whole, while this vocabulary stays unverified --
! see docs/proof-companion/, chapter 7. If the bridge gains an
! Option Rat pitch model, the two vocabularies can merge again.
!
!   canon       strict imitation: the same phrase enters voice after
!               voice at a fixed delay, at the unison or at a fixed
!               transposition interval (fifth, octave, ...).
!               A round is a canon at the unison.
USING: arrays combinators kernel locals math math.functions music
    sequences ;
IN: music.forms.rest

! --- rests and delay: the phrase model gains silence ---
! A rest is a note whose pitch is f; renderers skip it, but its
! duration still advances the voice's clock.
: rest-note ( dur -- note ) f swap 2array ;
: rest-note? ( note -- ? ) pitch not ;

:: delay-by ( phrase beats -- phrase' )
    beats zero? [ phrase ] [ beats rest-note 1array phrase seq ] if ;

<PRIVATE
! Duplicated from music.forms (three lines) so this vocabulary
! does not depend on the verified one and its Lean declarations.
: (ratio^) ( ratio k -- ratio^k )
    swap <array> 1 [ * ] reduce ;

:: (canon-voice) ( phrase delay interval k -- voice )
    phrase interval k (ratio^) up delay k * delay-by ;
PRIVATE>

! canon: voice k is the phrase transposed by interval^k and delayed
! by k * delay beats. interval 1 gives a round (canon at the unison);
! 3/2 gives a canon at the fifth, 2 at the octave.
:: canon ( phrase delay interval n -- voices )
    n <iota> [ [ phrase delay interval ] dip (canon-voice) ] map ;
