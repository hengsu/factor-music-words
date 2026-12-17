USING: accessors arrays continuations kernel locals math
       music.notation music.notation.accompaniment
       music.notation.form-plan music.notation.forms
       music.notation.harmony music.notation.model
       music.notation.pitches music.notation.roman
       music.notation.sounding
       music.notation.tuning sequences sequences.generalizations tools.test ;
IN: music.notation.form-plan.tests

! The night piece's opening motive, 4 bars of 3/4 in F.
: motive ( -- voice )
    [ a4 q , c5 h , barline ,
      bes4 q , a4 q , g4 q , barline ,
      a4 q , f4 q , a4 q , barline ,
      c5 h. , ] voice ;

:: in-f-septimal ( quot: ( -- result ) -- result )
    f4 [ septimal-tuning quot with-tuning ] with-tonic ;
    inline

:: ternary ( -- plan )
    f4 "major" { 4 4 4 } ternary-plan
    { 3 4 } plan-meter 56 plan-tempo "septimal" plan-tuning ;

! ternary listing: roles, bars, relations, keys,
! cadences, phrases, start bars
{ { { "A" 4 "I" "f4 major" "perfect" "theme" 1 }
    { "B" 4 "vi" "d5 minor" "half" "episode" 5 }
    { "A'" 4 "I" "f4 major" "perfect" "theme" 9 } } }
[ ternary plan>sections ] unit-test

{ 12 } [ ternary plan-total-bars ] unit-test
{ { 1 5 9 } } [ ternary plan-section-starts ] unit-test
{ t } [ ternary valid-form-plan? ] unit-test

! binary in minor contrasts on III; period antecedent /
! consequent; sentence four phrase parts
{ { "i" "III" } }
[ d4 "minor" { 4 4 } binary-plan sections>>
  [ relation>> ] map ] unit-test

{ { "half" "perfect" } }
[ c4 "major" { 4 4 } period-plan sections>>
  [ cadence>> ] map ] unit-test

{ { "presentation" "presentation" "continuation"
    "cadential" } }
[ c4 "major" { 2 2 2 2 } sentence-plan sections>>
  [ phrase>> ] map ] unit-test

! rondo ABACA: refrain home, episodes V then vi;
! 7-section rondo alternates to the end
{ { "I" "V" "I" "vi" "I" } }
[ c4 "major" { 4 4 4 4 4 } rondo-plan sections>>
  [ relation>> ] map ] unit-test

{ 7 }
[ c4 "major" { 2 2 2 2 2 2 2 } rondo-plan
  sections>> length ] unit-test

! sonata: secondary dominant side in exposition, home
! in recapitulation; development submediant side
{ { "I" "V" "vi" "I" "I" } }
[ c4 "major" { 8 8 8 8 8 } sonata-plan sections>>
  [ relation>> ] map ] unit-test

{ 6 }
[ c4 "major" { 8 8 8 8 8 4 } sonata-plan
  sections>> length ] unit-test

! minuet-trio: trio on IV in major, parallel major in
! minor; scherzo shares the plan under its own name
{ "IV" }
[ c4 "major" { 8 8 8 8 8 } minuet-trio-plan
  sections>> third relation>> ] unit-test

{ "parallel-major" }
[ d4 "minor" { 8 8 8 8 8 } minuet-trio-plan
  sections>> third relation>> ] unit-test

{ "scherzo" }
[ c4 "major" { 8 8 8 8 8 } scherzo-plan form>> ]
unit-test

! variations: theme plus numbered variations, all home
{ { "theme" "variation-1" "variation-2" } }
[ c4 "major" { 4 4 4 } variations-plan sections>>
  [ role>> ] map ] unit-test

! /total distribution: even, remainder to last sections
{ { 8 8 8 } }
[ c4 "major" 24 ternary-plan/total sections>>
  [ bars>> ] map ] unit-test

{ { 3 3 4 } }
[ c4 "major" 10 ternary-plan/total sections>>
  [ bars>> ] map ] unit-test

{ 40 }
[ c4 "major" 40 rondo-plan/total plan-total-bars ]
unit-test

! custom plan with a neapolitan episode
{ "db4 major" }
[ c4 "major" "ternary"
  { { "A" 4 "I" "perfect" "theme" }
    { "B" 4 "neapolitan" "half" "episode" }
    { "A'" 4 "I" "perfect" "theme" } }
  form-plan-of plan>sections second fourth ] unit-test

! section skeleton: one chord per bar, cadence pair last.
! Ternary A in F (perfect): F Dm Bb F qualities
! major minor major major; B in D minor (half):
! Dm Bb Gm A -> minor major minor major
{ { "major" "minor" "major" "major" } }
[ [ ternary dup sections>> first section-skeleton
    [ quality>> ] map ] in-f-septimal ] unit-test

{ { "minor" "major" "minor" "major" } }
[ [ ternary dup sections>> second section-skeleton
    [ quality>> ] map ] in-f-septimal ] unit-test

! cadence finals: deceptive lands on vi, plagal on I
! from IV, half on V
:: cadence-final ( cadence -- quality )
    c4 "major" "period"
    "A" 2 "I" cadence "antecedent" 5 narray 1array
    form-plan-of dup sections>> first section-skeleton
    last quality>> ;

{ "minor" } [ "deceptive" cadence-final ] unit-test
{ "major" } [ "plagal" cadence-final ] unit-test
{ "major" } [ "half" cadence-final ] unit-test

! plan skeleton: 12 chords, 3 beats each in 3/4
{ { 12 36 } }
[ [ ternary plan-skeleton
    dup length swap [ beats>> ] map sum 2array ]
  in-f-septimal ] unit-test

! motive fill: refrain is the motive itself; the vi
! episode is the strict major-sixth transposition
! (a4 -> fis5, step +5 semi +9)
{ { 33 9 } }
[ [ ternary dup sections>> first motive
    fill-section-motive bars>> first events>> first pitch>>
    dup step>> swap semi>> 2array ] in-f-septimal ]
unit-test

{ { 38 18 } }
[ [ ternary dup sections>> second motive
    fill-section-motive bars>> first events>> first pitch>>
    dup step>> swap semi>> 2array ] in-f-septimal ]
unit-test

! diatonic fill keeps the home collection: a4 up five
! steps is f5 natural, not fis5
{ { 38 17 } }
[ [ ternary dup sections>> second motive
    fill-section-motive/diatonic bars>> first events>> first pitch>>
    dup step>> swap semi>> 2array ] in-f-septimal ]
unit-test

! whole-form melody: 12 bars, key change at bar 5 (D
! minor) and bar 9 (F major), none at bar 1; rehearsal
! marks and the tempo mark ride along
{ { 12 f t t } }
[ [ [let ternary motive plan-fill-motive bars>> :> bars
    bars length
    bars first bar-key >boolean
    bars 4 swap nth bar-key >boolean
    bars 8 swap nth bar-key >boolean
    4 narray ] ] in-f-septimal ] unit-test

{ { "A" "B" "A'" } }
[ [ ternary motive plan-fill-motive bars>>
    [ events>> first marks>>
      [ kind>> "rehearsal" = ] filter ] map
    [ empty? not ] filter [ first value>> ] map ]
  in-f-septimal ] unit-test

{ { 1/4 56 } }
[ [ ternary motive plan-fill-motive bars>> first
    events>> first marks>>
    [ kind>> "metronome" = ] filter first value>> ]
  in-f-septimal ] unit-test

! accompaniment integration: 12 bars, 36 beats, key
! changes at the same section heads
{ { 12 36 } }
[ [ ternary "oom-pah" <accompaniment-options>
    plan-accompaniment-voice
    dup bars>> length swap voice-total-beats 2array ]
  in-f-septimal ] unit-test

! realized grand-staff score: validates clean, sounds
! 12 bars, harmony check finds no errors
{ 0 }
[ [ ternary motive "oom-pah" plan-realize
    validate-score [ severity>> "error" = ] count ]
  in-f-septimal ] unit-test

{ 0 }
[ [ ternary motive "oom-pah" plan-realize
    harmony-check
    [ severity>> "error" = ] count ] in-f-septimal ]
unit-test

{ "septimal" }
[ [ ternary motive "oom-pah" plan-realize
    tuning-name>> ] in-f-septimal ] unit-test

! single-staff realization: one staff, two voices
{ { 1 2 } }
[ [ ternary motive "alberti" plan-realize/single
    staves>> dup length swap first voices>> length
    2array ] in-f-septimal ] unit-test

! variations fill: theme plus a retrograde variation
{ 8 }
[ [ f4 "major" { 4 4 } variations-plan
    { 3 4 } plan-meter motive
    { [ retrograde-voice ] } plan-fill-variations
    bars>> length ] in-f-septimal ] unit-test

! issues: a plan ending half is flagged; constructors
! throw on bad counts, relations, cadences, modes and
! motive lengths that do not divide the section
{ 1 }
[ c4 "major" "binary"
  { { "A" 4 "I" "half" "antecedent" }
    { "B" 4 "V" "half" "consequent" } }
  form-plan-of form-plan-issues length ] unit-test

{ t t t t t t }
[ [ [ c4 "major" { 4 4 } ternary-plan ]
    [ drop t ] recover
    [ c4 "major" "binary"
      { { "A" 4 "flat-II" "half" "antecedent" } }
      form-plan-of ] [ drop t ] recover
    [ c4 "major" "binary"
      { { "A" 4 "I" "authentic" "antecedent" } }
      form-plan-of ] [ drop t ] recover
    [ c4 "dorian" { 4 4 } binary-plan ]
    [ drop t ] recover
    [ ternary dup sections>> first
      [ a4 q , barline , a4 q , barline , a4 q , ] voice fill-section-motive ]
    [ drop t ] recover
    [ c4 "major" 2 ternary-plan/total ]
    [ drop t ] recover ] in-f-septimal ] unit-test

! schema fill: head schemata cycle before the cadential
! schema the section cadence selects; one-bar sections
! close with Comma / Passo Indietro
{ { { "prinner" "cadenza-semplice" }
    { "prinner" "prinner-modulating" }
    { "prinner" "cadenza-semplice" } } }
[ ternary dup sections>>
  [ over swap section-schema-names ] map nip ] unit-test

{ { { "comma" } { "prinner-modulating" }
    { "prinner" "cadenza-semplice" } } }
[ c4 "major" "custom"
  { { "A" 1 "I" "perfect" "x" }
    { "B" 2 "V" "half" "x" }
    { "C" 3 "I" "perfect" "x" }
    { "D" 4 "I" "deceptive" "x" } }
  form-plan-of dup sections>> 3 head
  [ over swap section-schema-names ] map nip ] unit-test

! schema realization: ternary in F 3/4 septimal, rondo
! and minor sonata in C -- bars, validate and harmony
! error 0 (Prinner leads the head cycle so a tonic-octave
! close does not parallel the next section's opening)
{ { 12 0 0 } }
[ [ ternary plan-realize/schema
    dup staves>> first staves>> first voices>> first
    bars>> length
    over validate-score [ severity>> "error" = ] count
    rot harmony-check [ severity>> "error" = ] count
    3array ] in-f-septimal ] unit-test

{ { 40 0 } }
[ c4 "major" { 8 8 8 8 8 } rondo-plan plan-realize/schema
  dup staves>> first staves>> first voices>> first
  bars>> length
  swap harmony-check [ severity>> "error" = ] count
  2array ] unit-test

{ 0 }
[ c4 "minor" { 8 8 8 8 8 } sonata-plan plan-realize/schema
  harmony-check [ severity>> "error" = ] count ]
unit-test

! section fill alone: melody and bass, section bars each
{ { 4 4 } }
[ ternary dup sections>> first fill-section-schema
  [ bars>> length ] map ] unit-test

! hypermeter roles: 1 begins, last ends, 3 of 4 drives
{ { "beginning" "ending" } } [ 2 hyperbeat-roles ]
unit-test
{ { "beginning" "middle" "ending" } }
[ 3 hyperbeat-roles ] unit-test
{ { "beginning" "middle" "drive" "ending" } }
[ 4 hyperbeat-roles ] unit-test
{ 4 } [ 4 4 0 hyperbeat-of-bar ] unit-test
{ 1 } [ 5 4 0 hyperbeat-of-bar ] unit-test
{ 4 } [ 5 4 3 hyperbeat-of-bar ] unit-test

! default four-bar cycle: phases propagate through
! subphrase sections (sentence 2+2+2+2 is one cycle
! twice, no cadence-placement findings)
{ { { 1 2 3 4 } { 1 2 3 4 } { 1 2 3 4 } } }
[ ternary plan-hyperbeats ] unit-test
{ { { 1 2 } { 3 4 } { 1 2 } { 3 4 } } }
[ c4 "major" { 2 2 2 2 } sentence-plan plan-hyperbeats ]
unit-test
{ { } }
[ c4 "major" { 2 2 2 2 } sentence-plan form-plan-issues ]
unit-test
{ { } }
[ c4 "major" { 8 8 8 8 8 } rondo-plan form-plan-issues ]
unit-test
{ { } }
[ c4 "major" { 8 8 8 8 8 } sonata-plan form-plan-issues ]
unit-test

! two- and three-bar cycles
{ { { 1 2 1 2 } { 1 2 1 2 } } }
[ c4 "major" { 4 4 } period-plan 2 plan-hypermeter
  plan-hyperbeats ] unit-test
{ { } }
[ c4 "major" { 3 3 } period-plan 3 plan-hypermeter
  form-plan-issues ] unit-test

! a phase-3 entry puts both cadences on hyperbeat 3
{ 2 }
[ c4 "major" { 4 4 } period-plan 3 plan-hyper-phase
  form-plan-issues length ] unit-test

! elision 4=1 between two home perfect sections:
! 8 allocated bars sound as 7, the shared bar is
! hyperbeat 4 ending A and hyperbeat 1 beginning A2
:: elided ( -- plan )
    c4 "major" "custom"
    { { "A" 4 "I" "perfect" "theme" }
      { "A2" 4 "I" "perfect" "theme" } }
    form-plan-of 0 plan-extend/elision ;

{ { 8 7 { 1 4 } } }
[ elided dup plan-allocated-bars
  over plan-total-bars rot plan-section-starts 3array ]
unit-test
{ { { 1 2 3 4 } { 1 2 3 4 } } }
[ elided plan-hyperbeats ] unit-test
{ { } } [ elided form-plan-issues ] unit-test
{ { { 4 "ending" } { 1 "beginning" } } }
[ elided plan-hypermeter-map [ first 4 = ] filter
  [ dup fourth swap 4 swap nth 2array ] map ] unit-test
{ { "I" "vi" "V" "I" "vi" "V" "I" } }
[ elided plan-skeleton c4 "major" skeleton>roman-labels ]
unit-test
{ { 7 0 } }
[ elided plan-realize/schema
  dup staves>> first staves>> first voices>> first
  bars>> length
  swap harmony-check [ severity>> "error" = ] count
  2array ] unit-test
{ { 7 0 0 } }
[ [ f4 "major" "custom"
    { { "A" 4 "I" "perfect" "theme" }
      { "A2" 4 "I" "perfect" "theme" } }
    form-plan-of { 3 4 } plan-meter 56 plan-tempo
    "septimal" plan-tuning 0 plan-extend/elision
    motive "oom-pah" plan-realize
    dup staves>> first staves>> first voices>> first
    bars>> length
    over validate-score [ severity>> "error" = ] count
    rot harmony-check [ severity>> "error" = ] count
    3array ] in-f-septimal ] unit-test

! elision where the shared chord disagrees is flagged:
! a half cadence's V is not the consequent's opening I,
! and a ternary A close is not the vi episode's opening
{ 1 }
[ c4 "major" { 4 4 } period-plan 0 plan-extend/elision
  form-plan-issues length ] unit-test
{ 1 }
[ ternary 0 plan-extend/elision form-plan-issues length ]
unit-test

! repetition: hyperbeats 3-4 restated, cadence pair
! sounds twice, what follows keeps its phase
:: repeated ( -- plan )
    c4 "major" { 4 4 } period-plan
    1 plan-extend/repeat-tail ;

{ { 10 { { 1 2 3 4 } { 1 2 3 4 3 4 } } } }
[ repeated dup plan-total-bars
  swap plan-hyperbeats 2array ] unit-test
{ { } } [ repeated form-plan-issues ] unit-test
{ { "I" "vi" "I" "V" "I" "vi" "V" "I" "V" "I" } }
[ repeated plan-skeleton c4 "major"
  skeleton>roman-labels ] unit-test
{ { "prinner" "cadenza-semplice" "repeat-tail" } }
[ repeated dup sections>> second section-schema-names ]
unit-test
{ { 10 0 } }
[ repeated plan-realize/schema
  dup staves>> first staves>> first voices>> first
  bars>> length
  swap harmony-check [ severity>> "error" = ] count
  2array ] unit-test

! an unexpanded 6+4 period misplaces both cadences;
! reading the 6 as a repetition expansion repairs it
{ 3 }
[ c4 "major" { 6 4 } period-plan form-plan-issues
  length ] unit-test
{ { } }
[ c4 "major" { 4 4 } period-plan 0 plan-extend/repeat-tail
  form-plan-issues ] unit-test
{ { { 1 2 3 4 3 4 } { 1 2 3 4 } } }
[ c4 "major" { 4 4 } period-plan 0 plan-extend/repeat-tail
  plan-hyperbeats ] unit-test

! repetition in a motive realization: ternary A grows
! to 6 bars, the whole sounds 14, checks clean
{ { 14 0 0 } }
[ [ ternary 0 plan-extend/repeat-tail
    motive "oom-pah" plan-realize
    dup staves>> first staves>> first voices>> first
    bars>> length
    over validate-score [ severity>> "error" = ] count
    rot harmony-check [ severity>> "error" = ] count
    3array ] in-f-septimal ] unit-test

! estimate from cadence bars: ties prefer 4 over 2;
! the night piece's cadence bars 5 and 21 read as a
! four-bar cycle ending there (phase 3), the elision
! reading the same bars begin phrases
{ { { 4 0 3 3 } { 2 0 3 3 } } }
[ { 4 8 12 } hypermeter-estimate 2 head ] unit-test
{ { 3 0 3 3 } }
[ { 3 6 9 } hypermeter-estimate first ] unit-test
{ { 4 3 2 2 } }
[ { 5 21 } hypermeter-estimate first ] unit-test

! invalid periods, phases and expansions throw
{ t t t t t t }
[ [ [ c4 "major" { 4 4 } period-plan 5 plan-hypermeter ]
    [ drop t ] recover
    [ c4 "major" { 4 4 } period-plan 4 plan-hyper-phase ]
    [ drop t ] recover
    [ elided 1 plan-extend/elision ] [ drop t ] recover
    [ elided 0 plan-extend/elision ] [ drop t ] recover
    [ repeated 1 plan-extend/repeat-tail ]
    [ drop t ] recover
    [ c4 "major" { 4 4 } period-plan 0 3 plan-extend/repeat ]
    [ drop t ] recover ] in-f-septimal ] unit-test
