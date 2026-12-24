USING: accessors arrays continuations kernel locals math
       music.notation.accompaniment music.notation.pitches
       music.notation.reharmonize music.notation.roman
       music.notation.tuning sequences tools.test ;
IN: music.notation.reharmonize.tests

:: labels ( skeleton -- labels )
    skeleton c4 "major" skeleton>roman-labels ;

:: total-beats ( skeleton -- beats )
    skeleton [ beats>> ] map sum ;

! Secondary dominant insertion tonicizes the target and
! preserves total length.
{ { "I" "V7/vi" "vi" "ii" "V" } 16 }
[ "I vi ii V" c4 "major" roman>skeleton
  1 insert-secondary-dominant dup labels swap total-beats ]
unit-test

! ii-V before the tonic.
{ { "V" "ii7" "V7" "I" } }
[ "V I" c4 "major" roman>skeleton 1 ii-v-ize labels ]
unit-test

! ii-V before the dominant tonicizes the dominant.
{ { "ii" "vi7" "V7/V" "V" "I" } }
[ "ii V I" c4 "major" roman>skeleton 1 ii-v-ize labels ]
unit-test

! Tritone substitute: V7 -> flat-II7, beats preserved.
{ { "♭II7" "I" } 8 }
[ "V7 I" c4 "major" roman>skeleton
  0 tritone-substitute dup labels swap total-beats ]
unit-test

! The substitute keeps a tension quality.
{ "dominant9" }
[ [ g3 dominant9-chord , c4 major-chord , ] progression
  0 tritone-substitute first quality>> ] unit-test

! Substitution cost: the enharmonic pair B/C-flat differs
! by 125/128, about 41 cents, in both triadic and
! septimal tables under a C anchor. Not zero: the
! symmetry is equal temperament's, not just intonation's.
{ t }
[ g3 dominant7-chord substitution-cost 41 - abs 1 < ]
unit-test
{ t }
[ [ g3 dominant7-chord substitution-cost ]
  septimal-tuning swap with-tuning 41 - abs 1 < ]
unit-test

! Borrowed parallel quality, both ways.
{ { "iv" "I" } }
[ "IV I" c4 "major" roman>skeleton
  0 borrow-substitute labels ] unit-test
{ { "IV" "I" } }
[ "iv I" c4 "major" roman>skeleton
  0 borrow-substitute labels ] unit-test

! Shuttles read back as their modal pair.
{ { "i" "IV" } { "I" "♭VII" } { "i" "♭VI" } { "I" "II" } }
[ c4 "dorian" 4 shuttle labels
  c4 "mixolydian" 4 shuttle labels
  c4 "aeolian" 4 shuttle labels
  c4 "lydian" 4 shuttle labels ] unit-test
{ 4 }
[ shuttle-modes length ] unit-test

! The mixolydian flat-VII root is 7/4 in the septimal
! table (against the tonic), 9/5 in fifth-chain: the
! shuttle's colour degree is the table's choice.
{ 7/4 9/5 }
[ [ c4 "mixolydian" 4 shuttle second root>> ratio>> ]
  septimal-tuning swap with-tuning
  [ c4 "mixolydian" 4 shuttle second root>> ratio>> ]
  fifth-chain-tuning swap with-tuning ] unit-test

! Tension qualities spell compound degrees; anchored at
! the root in the triadic table flat-9 is 25/12 (the
! chromatic semitone 25/24, not 16/15) and sharp-11
! is 45/16.
{ { 1/2 5/8 3/4 7/8 25/24 } }
[ c3 dominant-flat9-chord chord-tones [ ratio>> ] map ]
unit-test
{ 45/32 }
[ c3 dominant-sharp11-chord chord-tones last ratio>> ]
unit-test
{ 5 }
[ c3 dominant13-chord chord-tones length ] unit-test

! Errors: out-of-range index, non-dominant substitute,
! unborrowable quality, unknown shuttle mode.
{ t }
[ [ "I" c4 "major" roman>skeleton 5 ii-v-ize ]
  [ drop t ] recover ] unit-test
{ t }
[ [ "I" c4 "major" roman>skeleton 0 tritone-substitute ]
  [ drop t ] recover ] unit-test
{ t }
[ [ "V7 I" c4 "major" roman>skeleton 0 borrow-substitute ]
  [ drop t ] recover ] unit-test
{ t }
[ [ c4 "phrygian" 4 shuttle ] [ drop t ] recover ]
unit-test
