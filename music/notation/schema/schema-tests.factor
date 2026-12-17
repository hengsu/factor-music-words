USING: accessors arrays continuations kernel locals math
       math.functions
       music.notation.accompaniment
       music.notation.harmony music.notation.model
       music.notation.pitches music.notation.roman
       music.notation.schema sequences
       sequences.generalizations strings tools.test ;
IN: music.notation.schema.tests

! The table: 22 schemata, OMT2 order, every function
! represented, stage counts consistent across beats,
! melody, bass and both progressions.
{ 22 } [ galant-schemas length ] unit-test
{ "romanesca" "quiescenza" }
[ schema-names first schema-names last ] unit-test
{ { 7 1 4 5 4 1 } }
[ schema-functions [ schemas-by-function length ] map ]
unit-test
{ t } [ galant-schemas [| schema |
    schema beats>> length schema melody>> length =
    schema beats>> length schema bass>> length = and
    schema beats>> length schema major>> length = and
    schema beats>> length schema minor>> length = and
] all? ] unit-test

! Lookup and function filter; unknown names throw.
{ "Prinner" } [ "prinner" schema-by-name title>> ]
unit-test
{ { "cadenza-semplice" "cadenza-composta"
    "cadenza-doppia" "deceptive-cadence" } }
[ "cadential" schemas-by-function [ name>> ] map ]
unit-test
{ t t t }
[ [ "no-such" schema-by-name ] [ drop t ] recover
  [ "middle" schemas-by-function ] [ drop t ] recover
  [ "prinner" schema-by-name c4 "dorian"
    schema-realize ] [ drop t ] recover ] unit-test

! Degree specs: minor flattens diatonic 3/6, the
! leading tone stays natural, flat/sharp are absolute.
! Prinner in C minor: melody Ab G F Eb, bass F Eb D C
! (semis 8 7 5 3 over -7 -9 -10 -12).
{ { { 8 7 5 3 } { -7 -9 -10 -12 } } }
[ "prinner" schema-by-name c4 "minor"
  schema-stage-pitches
  dup [ first first semi>> ] map
  swap [ second semi>> ] map 2array ] unit-test
{ { { 7 5 5 3 } { -11 -10 -1 -12 } } }
[ "fonte" schema-by-name c4 "minor"
  schema-stage-pitches
  dup [ first first semi>> ] map
  swap [ second semi>> ] map 2array ] unit-test

! Every schema in both modes: validates clean, harmony
! error 0, and the skeleton reads back as the intended
! progression.
{ 0 } [ galant-schemas [| schema |
    { "major" "minor" } [| mode |
        schema c4 mode schema-score validate-score
        [ severity>> "error" = ] count
    ] map sum
] map sum ] unit-test
{ 0 } [ galant-schemas [| schema |
    { "major" "minor" } [| mode |
        schema c4 mode schema-score harmony-check
        [ severity>> "error" = ] count
    ] map sum
] map sum ] unit-test
{ t } [ galant-schemas [| schema |
    { "major" "minor" } [| mode |
        schema c4 mode schema>skeleton c4 mode
        skeleton>roman-labels
        schema mode schema-progression =
    ] map [ ] all?
] map [ ] all? ] unit-test

! Realization shape: Romanesca two bars of half notes;
! Meyer a half-bar pickup completed by the final stage;
! Do-Re-Mi three stages with the last lengthened.
{ { 2 2 } }
[ "romanesca" schema-by-name c4 "major" schema-realize
  [ bars>> length ] map ] unit-test
{ { 3 1/2 } }
[ "meyer" schema-by-name c4 "major" schema-score
  dup staves>> first staves>> first voices>> first
  bars>> length swap partial>> 2array ] unit-test
{ 8 } [ "do-re-mi" schema-by-name c4 "major"
  schema-realize first bars>> [ events>> ] map concat
  [ duration>> 4 * ] map sum ] unit-test

! Skeleton feeds accompaniment: Prinner block chords
! in C major, 8 beats over two bars.
{ { 2 8 } }
[ "prinner" schema-by-name c4 "major" schema>skeleton
  <accompaniment-options> block-chord-voice
  dup bars>> length swap
  bars>> [ events>> ] map concat
  [ duration>> 4 * ] map sum 2array ] unit-test

! The textbook chain: Romanesca-Prinner-Monte-Ponte-
! Cadenza Semplice, 19 stages lengthened to 10 bars,
! validates and harmony-checks clean in both modes,
! skeleton progression is the concatenated intention.
:: chain-names ( -- names )
    { "romanesca" "prinner" "monte" "ponte"
      "cadenza-semplice" } ;
{ { 10 0 0 } }
[ chain-names c4 "major" schema-chain-score
  dup staves>> first staves>> first voices>> first
  bars>> length
  over validate-score [ severity>> "error" = ] count
  rot harmony-check [ severity>> "error" = ] count
  3array ] unit-test
{ 0 } [ chain-names c4 "minor" schema-chain-score
  harmony-check [ severity>> "error" = ] count ]
unit-test
{ t } [ chain-names c4 "major" schema-chain-skeleton
  c4 "major" skeleton>roman-labels
  chain-names [ schema-by-name "major"
                schema-progression ] map concat = ]
unit-test
{ t } [ [ { } c4 "major" schema-chain ]
  [ drop t ] recover ] unit-test

! JI deviation report, measured values (cents, one
! decimal by rounding to tenths): the chain in C major
! under triadic, fifth-chain, septimal and meantone;
! anchored absorption and the meantone comparison.
:: tenths ( x -- n ) x 10 * round >integer ;
{ { 36 215 14 22 36 380 } }
[ [let chain-names c4 "major" "triadic"
      schema-chain-ji-report :> report
      report mean-deviation>> tenths
      report max-deviation>> tenths
      report anchored-mean-deviation>> tenths
      report absorbed>> tenths
      report meantone-mean-deviation>> tenths
      report meantone-max-deviation>> tenths 6 narray ] ]
unit-test
{ { 71 31 36 } }
[ chain-names c4 "major" "fifth-chain"
  schema-chain-ji-report mean-deviation>> tenths
  chain-names c4 "major" "septimal"
  schema-chain-ji-report mean-deviation>> tenths
  chain-names c4 "major" "meantone"
  schema-chain-ji-report mean-deviation>> tenths
  3array ] unit-test
{ { 51 7 44 } }
[ [let chain-names c4 "minor" "triadic"
      schema-chain-ji-report :> report
      report mean-deviation>> tenths
      report anchored-mean-deviation>> tenths
      report absorbed>> tenths 3array ] ] unit-test

! Single-schema extremes: Romanesca and Prinner close
! exactly under triadic; Aprile sits a comma out on
! every stage and anchoring absorbs all of it; Ponte's
! dominant pedal likewise.
{ { 0 0 215 0 143 0 } }
[ "romanesca" schema-by-name c4 "major" "triadic"
  schema-ji-report-of mean-deviation>> tenths
  "prinner" schema-by-name c4 "major" "triadic"
  schema-ji-report-of mean-deviation>> tenths
  "aprile" schema-by-name c4 "major" "triadic"
  schema-ji-report-of dup mean-deviation>> tenths
  swap anchored-mean-deviation>> tenths
  "ponte" schema-by-name c4 "major" "triadic"
  schema-ji-report-of dup mean-deviation>> tenths
  swap anchored-mean-deviation>> tenths 6 narray ]
unit-test

! Summary lines name degrees, beats and progression.
{ t } [ "monte" schema-by-name "major" schema-summary
  "♭7" swap subseq? ] unit-test
{ t } [ chain-names c4 "major" "triadic"
  schema-chain-ji-report schema-ji-summary
  "平均偏差 3.6" swap subseq? ] unit-test
