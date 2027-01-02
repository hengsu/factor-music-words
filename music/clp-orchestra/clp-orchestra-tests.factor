USING: accessors arrays assocs combinators factor.clp
       kernel locals math music.clp-orchestra
       music.notation.harmony sequences sets sorting
       tools.test ;
IN: music.clp-orchestra.tests

: pc-of ( pitch -- pc )
    [ first 7 floored-mod ] [ second 12 floored-mod ] bi 2array ;

! The demo: flute, Bb clarinet and string quartet
! over I V7 I IV in C.  Objective 14 = movement
! 26 plus soft penalty -12 (root doubled at every
! chord, no third doubling, nobody outside the
! comfortable range, no wide spacing).
{ 14 26 -12 } [
    orch-demo-progression orchestrate
    [ cost>> ] [ movement>> ] [ penalty>> ] tri
] unit-test

! Every part sounds chord tones in range, adjacent
! parts do not cross, the cello sounds the bass
! tone, and root/third/seventh are covered.
:: demo-ok? ( -- ? )
    orch-demo-progression :> options :> ensemble
    :> prog
    prog ensemble options orchestrate parts>> :> parts
    prog [| chord t |
        parts [| line i |
            t line nth second
            i ensemble nth second
            i ensemble nth third between?
            t line nth pc-of chord first member? and
        ] map-index [ ] all?
        chord first [| pc index |
            index 2 = [ t ] [
                parts [ t swap nth pc-of pc = ] any?
            ] if
        ] map-index [ ] all? and
        t parts last nth pc-of chord second = and
    ] map-index [ ] all?
    parts length 1 - <iota> [| i |
        prog length <iota> [| t |
            t i parts nth nth second
            t i 1 + parts nth nth second >=
        ] map [ ] all?
    ] map [ ] all? and ;

{ t } [ demo-ok? ] unit-test

! Written pitches: clarinet a major second above
! sounding, flute as sounding.  The named table
! resolves horn in F likewise.
:: written-ok? ( -- written flute-same? horn )
    orch-demo-progression orchestrate :> result
    2 result written>> nth
    0 result written>> nth
    0 result parts>> nth =
    "horn" orch-instrument ;

{ { { 33 9 } { 33 9 } { 33 9 } { 32 7 } }
  t { "horn" -19 12 { 4 7 } f } }
[ written-ok? ] unit-test

! Harmony-check on the sounding score reports one
! parallel octave (a doubling pair); no crossing
! or incomplete-chord findings.
{ { "parallel-octave" } } [
    orch-demo-progression orchestrate findings>>
    [ kind>> ] map sort >array
] unit-test

! A string quartet by name over the demo
! progression solves, written as sounding.
:: quartet-ok? ( -- solved? same? )
    orch-demo-progression drop drop :> prog
    prog { "violin" "violin" "viola" "cello" }
    H{ { "no-double" { { 6 11 } } } } orchestrate
    dup >boolean swap
    [ parts>> ] [ written>> ] bi = ;

{ t t } [ quartet-ok? ] unit-test

! No-crossing can be switched off: parts pinned
! in crossed order (a below b, c the bass root)
! solve only then.
:: crossing-ok? ( -- crossed? uncrossed? )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { "a" -12 -12 } { "b" 4 4 } { "c" -24 -24 } }
    H{ } orchestrate >boolean
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { "a" -12 -12 } { "b" 4 4 } { "c" -24 -24 } }
    H{ { "no-crossing" f } } orchestrate >boolean ;

{ f t } [ crossing-ok? ] unit-test

! Balance cap: at most two instruments per pitch
! class still solves the demo.
:: balance-ok? ( -- ? )
    orch-demo-progression drop drop :> prog
    prog
    { { "flute" 12 26 { 0 0 } { 12 24 } }
      { "violin-1" 7 21 { 0 0 } { 7 19 } }
      { "clarinet" 0 14 { 1 2 } { 0 12 } }
      { "violin-2" -2 12 { 0 0 } { -2 9 } }
      { "viola" -9 5 { 0 0 } { -9 2 } }
      { "cello" -19 -5 { 0 0 } { -17 -7 } } }
    H{ { "max-per-pc" 2 }
       { "no-double" { { 6 11 } } }
       { "tendencies"
         { { 1 { 6 11 } 1 1 } { 1 { 3 5 } -1 -1 } } } }
    orchestrate >boolean ;

{ t } [ balance-ok? ] unit-test

! Soft weights move the tradeoff: pricing the
! third-doubling penalty at zero cannot raise
! the objective, and the breakdown always sums.
:: weights-ok? ( -- cheaper? sums? )
    orch-demo-progression orchestrate :> base
    orch-demo-progression drop :> ensemble :> prog
    prog ensemble
    H{ { "no-double" { { 6 11 } } }
       { "tendencies"
         { { 1 { 6 11 } 1 1 } { 1 { 3 5 } -1 -1 } } }
       { "weights" H{ { "double-third" 0 } } } }
    orchestrate :> free
    free cost>> base cost>> <=
    base movement>> base penalty>> + base cost>> = ;

{ t t } [ weights-ok? ] unit-test

! Explanation: an unsatisfiable request answers
! a subset-minimal core naming the conflicting
! rules; a satisfiable one answers f.
:: explain-ok? ( -- minimal? satisfiable )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { "a" 0 0 } { "b" -12 -12 } }
    H{ { "no-double" { { 0 0 } } } } :> options
    :> ensemble :> prog
    prog ensemble options orch-problem 2drop
    prog ensemble options orchestrate/explain
    clp-core-minimal?
    orch-demo-progression orchestrate/explain ;

{ t f } [ explain-ok? ] unit-test

! Bad input is an error, not a silent coercion.
[ "kazoo" orch-instrument ] must-fail
[ { "x" 12 0 } orch-instrument ] must-fail
[ { } { } H{ } orchestrate ] must-fail
