USING: accessors arrays continuations kernel locals
       math music.notation.accompaniment
       music.notation.model music.notation.modulation
       music.notation.pitches sequences strings
       tools.test ;
IN: music.notation.modulation.tests

:: key ( tonic mode -- key )
    tonic mode key-signature boa ;

:: approx? ( x y -- ? ) x y - abs 0.05 < ;

:: ger ( tuning -- path )
    c4 "major" key des4 "major" key tuning
    german-sixth-modulation ;

:: quotients ( path -- seq )
    path tones>> [ quotient>> ] map ;

! Kinds, dispositions, comma decomposition.
{ { "pivot-chord" "common-tone"
    "german-sixth-dominant7"
    "dominant7-german-sixth" "diminished7" } }
[ modulation-kinds ] unit-test
{ { "hold" "comma" "retune" "anchored" } }
[ modulation-dispositions ] unit-test
{ 1 t } [ 2048/2025 comma-decomposition
          -1.96 approx? ] unit-test
{ 2 t } [ 128/125 comma-decomposition
          -1.95 approx? ] unit-test
{ 1 t } [ 81/80 comma-decomposition
          0 approx? ] unit-test
{ 0 t } [ 1 comma-decomposition 0 approx? ]
unit-test

! Ger+6 = V7, C to D-flat, triadic: the bass and
! tonic tone hold, flat-3 falls a syntonic comma
! (the new key's supertonic placement), sharp-4
! respelt flat-7 rises 2048/2025. Total movement
! 41.1 cents, net drift under two cents: the two
! figures must not be conflated.
{ "german-sixth-dominant7" "Ger+6 = V7" }
[ "triadic" ger dup kind>> swap label>> ]
unit-test
{ { 1 1 80/81 2048/2025 } }
[ "triadic" ger quotients ] unit-test
{ t t t }
[ "triadic" ger dup total-abs-cents>> 41.06 approx?
  swap dup max-abs-cents>> 21.51 approx?
  swap net-ratio>> 32768/32805 = ] unit-test
{ t } [ "triadic" ger modulation-total-comma-units
        1.91 approx? ] unit-test
{ t } [ [let "triadic" ger :> path
        path pivot-index>> path tones>> nth
        dup before>> ratio>> swap after>> ratio>> = ] ]
unit-test

! The same road in the other tables. Fifth-chain is
! cheapest (one tone moves: its supertonic placement
! already matches), meantone moves one tone by the
! diesis, septimal is dearest (flat-3 is the septimal
! 7/6 before and the supertonic after, a septimal
! comma 64/63, and the seventh tone another).
{ t t t t }
[ "fifth-chain" ger total-abs-cents>> 19.55 approx?
  "septimal" ger total-abs-cents>> 54.51 approx?
  "meantone" ger total-abs-cents>> 41.06 approx?
  "triadic" ger total-abs-cents>> 41.06 approx? ]
unit-test
{ { 1 1 64/63 64/63 } }
[ "septimal" ger quotients ] unit-test
{ { 1 1 1 2048/2025 } }
[ "fifth-chain" ger quotients ] unit-test
{ t } [ "meantone" ger tones>> last cents>>
        41.06 approx? ] unit-test

! Spelling is part of the road: C-sharp has no
! german road from C, D-flat minor does (the dominant
! seventh is the same), and the road only runs a
! semitone up.
{ f t f }
[ c4 "major" key cis4 "major" key "triadic"
  german-sixth-modulation
  c4 "major" key des4 "minor" key "triadic"
  german-sixth-modulation modulation-path?
  c4 "major" key d4 "major" key "triadic"
  german-sixth-modulation ] unit-test

! V7 = Ger+6 a semitone down, and the inverse law:
! tone quotients reciprocate exactly, concatenated
! net ratios multiply to one.
{ t { 1 1 81/80 2025/2048 } }
[ c4 "major" key b3 "major" key "triadic"
  dominant7-modulation dup total-abs-cents>>
  41.06 approx? swap quotients ] unit-test
{ t 1 t }
[ [let "triadic" ger :> fwd
  des4 "major" key c4 "major" key "triadic"
  dominant7-modulation :> inv
  fwd quotients inv quotients [ * ] 2map
  [ 1 = ] all?
  fwd inv 2array modulation-compose-cost
  0 approx? ] ] unit-test

! Diminished seventh: C to E-flat respells the
! leading tone to C-flat and moves flat-3/flat-6
! tones a comma each; C to A minor respells A-flat
! to G-sharp; the tritone road to F-sharp (or G-flat,
! spelling decides the respellings) moves 82.1.
{ t { 2048/2025 1 80/81 80/81 } 1 }
[ c4 "major" key ees4 "major" key "triadic"
  diminished7-modulation dup total-abs-cents>>
  62.57 approx? swap dup quotients
  swap pivot-index>> ] unit-test
{ t t f }
[ c4 "major" key a3 "minor" key "triadic"
  diminished7-modulation total-abs-cents>>
  62.57 approx?
  c4 "major" key fis4 "major" key "triadic"
  diminished7-modulation total-abs-cents>>
  82.12 approx?
  c4 "major" key g4 "major" key "triadic"
  diminished7-modulation ] unit-test

! Pivot chords: pure re-anchoring. C to G triadic
! charges the V = I pivot a comma (D is 10/9 in C,
! the fifth of G after) and the rest nothing;
! fifth-chain charges I = IV instead. C to A minor
! charges I = III the septimal flat-7 placement.
{ { "I = IV" "V = I" "iii = vi" "vi = ii" } }
[ c4 "major" key g4 "major" key "triadic"
  pivot-chord-modulations [ label>> ] map sort ]
unit-test
{ t t t }
[ c4 "major" key g4 "major" key "triadic"
  pivot-chord-modulations
  [ label>> "V = I" = ] find nip
  total-abs-cents>> 21.51 approx?
  c4 "major" key g4 "major" key "fifth-chain"
  pivot-chord-modulations
  [ label>> "I = IV" = ] find nip
  total-abs-cents>> 21.51 approx?
  c4 "major" key a3 "minor" key "triadic"
  pivot-chord-modulations
  [ label>> "I = III" = ] find nip
  total-abs-cents>> 48.77 approx? ] unit-test

! Common tone: the Widmung road A-flat to G-sharp
! costs the diesis 128/125 in every table (the
! implied E tonic lands that far from its spelling);
! exact common tones can be free; septimal E-flat
! placement makes C to E-flat charge every common
! tone, cheapest through D at a septimal comma.
{ t 128/125 }
[ c4 "major" key e4 "major" key "triadic"
  common-tone-modulations
  [ label>> "共通音 A♭" head? ] find nip
  dup total-abs-cents>> 41.06 approx?
  swap net-ratio>> ] unit-test
{ t t }
[ c4 "major" key aes3 "major" key "triadic"
  common-tone-modulations first
  total-abs-cents>> 0 approx?
  c4 "major" key ees4 "major" key "septimal"
  common-tone-modulations first
  dup label>> "共通音 D" head?
  swap total-abs-cents>> 27.26 approx? and ]
unit-test
{ t } [ c4 "major" key des4 "major" key "triadic"
        common-tone-modulations
        [ label>> "共通音 B♯" head? ] any? not ]
unit-test

! Enumeration: ranked by total movement, cheapest
! first, the german road among them; same key, no
! roads; unknown tuning and mode throw.
{ t }
[ [let c4 "major" key des4 "major" key "triadic"
  modulation-paths :> paths
  paths [ total-abs-cents>> ] map dup sort =
  paths [ kind>> "german-sixth-dominant7" = ]
  any? and
  c4 "major" key des4 "major" key "triadic"
  cheapest-modulation-path total-abs-cents>>
  0 approx? and
  c4 "major" key c4 "major" key "triadic"
  modulation-paths empty? and ] ] unit-test
{ t t }
[ [ c4 "major" key des4 "major" key "nope"
    modulation-paths ] [ drop t ] recover
  [ c4 "dorian" key des4 "major" key "triadic"
    modulation-paths ] [ drop t ] recover ]
unit-test

! Dispositions on the german road. Hold leaves the
! whole cost as deviation, comma absorbs all but the
! 2-cent residual (septimal: all but 11.5, its comma
! being 64/63, not 81/80), retune is exact, anchored
! re-voices around the bass and is worse than hold
! triadic, exact in meantone.
{ t t t t }
[ "triadic" ger "hold" modulation-report-of
  total-abs-cents>> 41.06 approx?
  "triadic" ger "comma" modulation-report-of
  total-abs-cents>> 1.96 approx?
  "triadic" ger "retune" modulation-report-of
  total-abs-cents>> 0 approx?
  "triadic" ger "anchored" modulation-report-of
  total-abs-cents>> 48.77 approx? ] unit-test
{ t t }
[ "septimal" ger "comma" modulation-report-of
  total-abs-cents>> 11.52 approx?
  "meantone" ger "anchored" modulation-report-of
  total-abs-cents>> 0 approx? ] unit-test
{ t t }
[ "triadic" ger "hold" reinterpreted-pitches
  last dup semi>> 6 = swap ratio>>
  "triadic" ger tones>> last before>> ratio>> = and
  "triadic" ger "comma" reinterpreted-pitches
  last ratio>>
  "triadic" ger tones>> last before>> ratio>>
  81/80 * = ] unit-test
{ t } [ [ "triadic" ger "sideways"
          reinterpreted-pitches ]
        [ drop t ] recover ] unit-test

! Generation: skeleton append, demonstration
! skeleton and key-changing score.
{ 2 t }
[ [let { } "triadic" ger "comma" 4 modulate-via
  :> report :> skeleton
  skeleton length
  report total-abs-cents>> 1.96 approx? ] ] unit-test
{ 3 { "explicit" "explicit" "explicit" } }
[ "septimal" ger "hold" modulation-skeleton
  dup length swap [ quality>> ] map ] unit-test
{ t "triadic" t }
[ "triadic" ger "retune" modulation-score
  drop dup validate-score
  [ severity>> "error" = ] any? not
  swap dup tuning-name>>
  swap staves>> first voices>> first bars>>
  second bar-key mode>> "major" = ] unit-test

! Summary names the road and the movement.
{ t t }
[ "triadic" ger modulation-summary
  dup "Ger+6 = V7" swap subseq?
  swap "総移動 41.1" swap subseq? ]
unit-test
