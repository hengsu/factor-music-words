USING: accessors arrays combinators factor.clp kernel
       locals math music.clp-voice sequences sorting
       tools.test ;
IN: music.clp-voice.tests

! The demo progression I V7 I IV V I in C generates
! movement-minimal voice leading (38 semitones total)
! whose only harmony-check finding is the JI
! comma-placement info: no parallels, no unresolved
! tendency tones, no doubling verdicts.  (The domain
! lower bound changed tie-breaking among optimal
! solutions: this voicing sits an octave higher in
! the soprano than the one the fixed-transitions-only
! bound found, at the same optimum.)
{ 38 { "comma-placement" }
  { { { 37 16 } { 38 17 } { 37 16 } { 38 17 }
      { 36 14 } { 37 16 } }
    { { 35 12 } { 34 11 } { 35 12 } { 35 12 }
      { 34 11 } { 35 12 } }
    { { 32 7 } { 32 7 } { 32 7 } { 33 9 }
      { 32 7 } { 32 7 } }
    { { 21 -12 } { 18 -17 } { 21 -12 } { 24 -7 }
      { 25 -5 } { 28 0 } } } } [
    vl-demo-progression voice-leading
    [ cost>> ] [ findings>> [ kind>> ] map ]
    [ voices>> ] tri
] unit-test

! The domain lower bound (per-voice cheapest line
! through the current domains) keeps the optimum at
! 38 while visiting far fewer nodes than the 5511
! the fixed-transitions-only bound needed.
{ t } [
    vl-demo-progression voice-leading nodes>> 1000 <
] unit-test

! A 12-chord progression (the demo extended by
! IV V7 I IV V I): the old bound did not finish in
! minutes; the domain bound solves it at cost 86
! with only comma-placement infos from harmony-check.
: long-progression ( -- progression tendencies no-double )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } { 3 5 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 3 5 } { 5 9 } { 0 0 } } { 3 5 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 3 5 } { 5 9 } { 0 0 } } { 3 5 } }
      { { { 4 7 } { 6 11 } { 1 2 } { 3 5 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 3 5 } { 5 9 } { 0 0 } } { 3 5 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 1 { 6 11 } 1 1 } { 1 { 3 5 } -1 -1 }
      { 4 { 6 11 } 1 1 } { 7 { 6 11 } 1 1 }
      { 7 { 3 5 } -1 -1 } { 10 { 6 11 } 1 1 } }
    { { 6 11 } } ;

{ 86 { "comma-placement" "comma-placement" } t } [
    long-progression voice-leading
    [ cost>> ] [ findings>> [ kind>> ] map ]
    [ nodes>> 10000 < ] tri
] unit-test

! A two-chord cadence with the leading tone forced to
! resolve: V I, soprano takes B4 C5 or the resolution
! happens in another voice, but some voice sounds B
! then C a semitone up, and no parallel findings.
:: cadence ( -- result )
    { { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 0 { 6 11 } 1 1 } } { { 6 11 } } voice-leading ;

{ t } [
    cadence voices>> [| line |
        line first second 12 floored-mod 11 =
        line second second line first second - 1 = and
    ] any?
] unit-test

{ { } } [
    cadence findings>>
    [ kind>> { "parallel-fifth" "parallel-octave"
                "unresolved-leading-tone" } member? ]
    filter
] unit-test

! Unsatisfiable: a chord whose root is outside every
! bass pitch of the chord pcs (root pc not in pcs).
{ f } [
    { { { { 0 0 } { 2 4 } } { 4 7 } } } { } { }
    voice-leading
] unit-test

! Inversions: I V6 I IV I64 V I.  The bass sounds
! C B C F G G C (figured bass "6" and "64" honored),
! the cadential 64 doubles its bass G and resolves
! 6-5 / 4-3, optimum 33, and harmony-check reports
! only comma-placement infos.
{ 33 { "comma-placement" "comma-placement" }
  { 0 11 0 5 7 7 0 } { 0 4 7 7 } t } [
    vl-inversion-progression voice-leading
    { [ cost>> ] [ findings>> [ kind>> ] map ]
      [ voices>> fourth
        [ second 12 floored-mod ] map ]
      [ voices>> [ 4 swap nth second
                    12 floored-mod ] map sort ]
      [ nodes>> 1000 < ] } cleave
] unit-test

! A seventh-chord inversion by figured bass: V65
! puts the third (B) in the bass, complete, and the
! tendency tones resolve; the complete V65 leaves a
! doubled third in the final tonic, which
! harmony-check reports as info (the standard
! complete-V7 tradeoff).
{ 8 { 0 11 0 } { "doubled-third" } } [
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } { 3 5 } }
        { 4 7 } "65" }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 1 { 6 11 } 1 1 } { 1 { 3 5 } -1 -1 } }
    { { 6 11 } } voice-leading
    [ cost>> ]
    [ voices>> fourth [ second 12 floored-mod ] map ]
    [ findings>> [ kind>> ] map ] tri
] unit-test

! Solver-chosen bass (f): I V I with free bass picks
! V6 on its own (bass C B C) at movement 6, against
! 16 with every chord pinned to root position.
{ 6 { 0 11 0 } 16 } [
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } f }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } f }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } f } }
    { { 1 { 6 11 } 1 1 } } { { 6 11 } } voice-leading
    [ cost>> ]
    [ voices>> fourth [ second 12 floored-mod ] map ]
    bi
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 1 { 6 11 } 1 1 } } { { 6 11 } } voice-leading
    cost>>
] unit-test

! The bass may also be a bare index into pcs:
! 1 is the third, as "6" is.
{ { 0 11 0 } } [
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } 1 }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 1 { 6 11 } 1 1 } } { { 6 11 } } voice-leading
    voices>> fourth [ second 12 floored-mod ] map
] unit-test

! Unknown figured bass is an error, not a silent
! root position.
[ { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } "9" } }
  { } { } voice-leading ] must-fail

! Non-chord tones.  The demo I V I IV V I carries a
! 4-3 suspension in the soprano over the first
! dominant (C5 prepared in I, held over V, resolving
! to B4, which then resolves as leading tone) and a
! passing tone in the alto into the final tonic
! (G4 F4 E4).  Total movement 43 including both
! embellishments (each replaces a direct move of
! the same length, so the embellishment extra over
! chord-to-chord movement is 0 here).
! harmony-check does not flag either non-chord tone:
! the suspension resolves by step and the passing
! slice makes no parallels; only the JI
! comma-placement infos remain.
{ 43 { { "SUS" 0 0 { 35 12 } } { "PT" 4 1 { 31 5 } } }
  { "comma-placement" "comma-placement" } t
  { { 35 12 } { 34 11 } { 35 12 }
    { 35 12 } { 34 11 } { 35 12 } } } [
    vl-nct-progression voice-leading/nct
    { [ cost>> ] [ embellishments>> ]
      [ findings>> [ kind>> ] map ]
      [ nodes>> 1000 < ]
      [ voices>> first ] } cleave
] unit-test

: i-v-i ( -- progression tendencies no-double )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 1 { 6 11 } 1 1 } } { { 6 11 } } ;

! Neighbour tone in the tenor: G3 F#3 G3, the
! chromatic lower neighbour being cheaper than the
! diatonic A3.  harmony-check reads the embellished
! slice (E4 C4 F#3 C3) as a half-diminished chord
! template and reports doubled-tendency for the
! doubled C; that is the checker reading a
! non-chord slice as a chord, not a voice-leading
! fault in the generated lines.
{ 18 { { "NT" 0 2 { 24 -6 } } }
  { "doubled-tendency" "comma-placement" } } [
    i-v-i { { "NT" 0 2 } } voice-leading/nct
    [ cost>> ] [ embellishments>> ]
    [ findings>> [ kind>> ] map ] tri
] unit-test

! Escape tone in the alto: E4 F4 D4 (step in, leap
! out against the step), no findings but comma info.
{ 18 { { "ESC" 0 1 { 31 5 } } }
  { "comma-placement" } } [
    i-v-i { { "ESC" 0 1 } } voice-leading/nct
    [ cost>> ] [ embellishments>> ]
    [ findings>> [ kind>> ] map ] tri
] unit-test

! Appoggiatura in the soprano: a leap into A4, the
! 9th above the dominant bass, resolving by step
! against the leap.  harmony-check's unresolved-
! appoggiatura finding does not fire.
{ 20 { { "APP" 0 0 { 33 9 } } }
  { "comma-placement" } } [
    i-v-i { { "APP" 0 0 } } voice-leading/nct
    [ cost>> ] [ embellishments>> ]
    [ findings>> [ kind>> ] map ] tri
] unit-test

! Retardation in the alto: the V7 seventh F4 held
! over I (4th above the bass) resolving up to G4.
! harmony-check flags unresolved-seventh (its
! chordal-seventh check expects the seventh to fall,
! which a retardation by definition does not) and
! incomplete-chord for the embellished slice; both
! are the checker reading the retardation as chord
! tones, stated here rather than hidden.
{ 10 { { "RET" 0 1 { 31 5 } } }
  { "unresolved-seventh" "incomplete-chord" } } [
    { { { { 4 7 } { 6 11 } { 1 2 } { 3 5 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 0 { 6 11 } 1 1 } } { { 6 11 } { 3 5 } }
    { { "RET" 0 1 } } voice-leading/nct
    [ cost>> ] [ embellishments>> ]
    [ findings>> [ kind>> ] map ] tri
] unit-test

! Solver-chosen embellishment: { f 0 f } on I V I
! enumerates kind and voice at transition 0 and
! picks the cheapest, a soprano 4-3 suspension at
! total movement 16 (against 18 for the neighbour /
! escape placements and 20 for the appoggiatura).
{ 16 { { "SUS" 0 0 { 35 12 } } }
  { "comma-placement" } } [
    i-v-i { { f 0 f } } voice-leading/nct
    [ cost>> ] [ embellishments>> ]
    [ findings>> [ kind>> ] map ] tri
] unit-test

! A suspension over an unchanged chord is no
! suspension: the held pitch is a chord tone of the
! chord it sounds against, so no placement exists.
! (C held over IV would not serve as the example:
! G held over IV is a genuine 9-8 suspension.)
{ f } [
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { } { } { { "SUS" 0 0 } } voice-leading/nct
] unit-test

! Bad specs are errors, not silent placements:
! unknown kind, two embellishments on one
! transition, an onset kind in the bass, and a
! transition past the end of the progression.
[ i-v-i { { "XX" 0 0 } } voice-leading/nct ]
must-fail

[ i-v-i { { "PT" 0 0 } { "NT" 0 1 } }
  voice-leading/nct ] must-fail

[ i-v-i { { "SUS" 0 3 } } voice-leading/nct ]
must-fail

[ i-v-i { { "PT" 2 0 } } voice-leading/nct ]
must-fail

! Failure explanation.  A root pitch class outside
! the chord pcs empties the bass domain before any
! rule applies: empty core, wiped bass variable.
{ 0 3 } [
    { { { { 0 0 } { 2 4 } } { 4 7 } } } { } { }
    voice-leading/explain
    [ core>> length ] [ wiped>> var>> ] bi
] unit-test

! First-inversion tonic, complete, bass not doubled,
! with C and G both forbidden to double: the core
! is exactly completeness/doubling plus the two
! no-double rules, subset-minimal by re-solving.
:: first-inversion-check ( -- core-names minimal? )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } "6" } }
    { } { { 0 0 } { 4 7 } } :> no-double :> tendencies
    :> progression
    progression tendencies no-double vl-problem
    :> problem
    progression tendencies no-double
    voice-leading/explain :> explanation
    explanation core>> [ name>> ] map sort
    problem explanation clp-core-minimal? ;

{ { "chord-1-completeness-doubling"
    "chord-1-no-double-C" "chord-1-no-double-G" } t }
[ first-inversion-check ] unit-test

! Leading tone in the bass (V6) required to resolve
! up while the next bass is pinned to G (I64): the
! core is the bass tendency rule alone, against the
! given bass domains.
:: tendency-bass-check ( -- core-names minimal? )
    { { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } "6" }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } "64" } }
    { { 0 { 6 11 } 1 1 } } { { 6 11 } }
    :> no-double :> tendencies :> progression
    progression tendencies no-double vl-problem
    :> problem
    progression tendencies no-double
    voice-leading/explain :> explanation
    explanation core>> [ name>> ] map
    problem explanation clp-core-minimal? ;

{ { "transition-1-tendency-B-bass" } t }
[ tendency-bass-check ] unit-test

! A suspension over an unchanged chord: the core is
! the non-chord-tone rule itself.  A satisfiable
! request explains to f, and solver-chosen nct
! specs are refused rather than explained.
{ { "nct-1-SUS-transition-1-soprano" } } [
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { } { } { { "SUS" 0 0 } }
    voice-leading/nct/explain core>> [ name>> ] map
] unit-test

{ f } [
    vl-demo-progression voice-leading/explain
] unit-test

[ i-v-i { { f 0 f } } voice-leading/nct/explain ]
must-fail

! Soft constraints by reification.  A contrary-motion
! reward of 5 on the demo progression trades 4 extra
! semitones of movement (42 against the hard optimum
! 38) for contrary outer voices at all five
! transitions (penalty -25, objective 17; the hard
! optimum under the same reward scores 38 - 15 =
! 23).  Hard rules stay hard: findings are still
! only the comma-placement info.
{ 17 42 -25 { "comma-placement" }
  { 0 -5 0 -7 -5 -12 } } [
    vl-demo-progression { { "contrary" 5 } }
    voice-leading/soft
    { [ cost>> ] [ movement>> ] [ penalty>> ]
      [ findings>> [ kind>> ] map ]
      [ voices>> fourth [ second ] map ] } cleave
] unit-test

! A leap penalty of 10 per upper-voice move over 2
! semitones removes the hard optimum's one such leap
! (soprano F5-D5) at 8 extra semitones of movement:
! objective 46 against 38 + 10 = 48.
{ 46 46 0 { "comma-placement" } } [
    vl-demo-progression { { "leap" 10 2 } }
    voice-leading/soft
    { [ cost>> ] [ movement>> ] [ penalty>> ]
      [ findings>> [ kind>> ] map ] } cleave
] unit-test

! A common-tone reward prices the hard optimum's
! four retained upper-voice pitches without moving
! it: movement unchanged, penalty -20 at weight 5.
{ 18 38 -20 } [
    vl-demo-progression { { "common-tone" 5 } }
    voice-leading/soft
    [ cost>> ] [ movement>> ] [ penalty>> ] tri
] unit-test

! The hard generators report penalty 0 and movement
! equal to cost, so the breakdown slots are uniform.
{ 0 38 } [
    vl-demo-progression voice-leading
    [ penalty>> ] [ movement>> ] bi
] unit-test

! Soft constraints are named, so they are visible to
! explanation machinery; and being satisfiable by
! construction, deletion drops them from an
! unsatisfiable core, which names the hard rule
! alone (leading tone in the bass against I64).
{ t } [
    vl-demo-progression { { "contrary" 5 } }
    vl-problem/soft drop constraints>>
    [ name>> "soft-contrary-1" = ] any?
] unit-test

{ { "transition-1-tendency-B-bass" } } [
    { { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } "6" }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } "64" } }
    { { 0 { 6 11 } 1 1 } } { { 6 11 } }
    { { "contrary" 5 } { "leap" 3 4 } }
    voice-leading/soft/explain core>> [ name>> ] map
] unit-test

{ f } [
    vl-demo-progression { { "contrary" 5 } }
    voice-leading/soft/explain
] unit-test

! Bad soft specs are errors: unknown kind, negative
! weight, leap without a threshold.
[ vl-demo-progression { { "wide" 5 } }
  voice-leading/soft ] must-fail

[ vl-demo-progression { { "contrary" -5 } }
  voice-leading/soft ] must-fail

[ vl-demo-progression { { "leap" 5 } }
  voice-leading/soft ] must-fail
