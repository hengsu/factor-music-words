USING: accessors arrays kernel locals make math
       music.notation
       music.notation.analysis music.notation.model
       music.notation.pitches music.notation.sounding
       music.notation.tuning sequences sorting tools.test ;
IN: music.notation.analysis.tests

:: one-voice-score ( voice -- score )
    voice 1array treble-staff 1array <score> ;

: c-major-score ( -- score )
    [ [ c4 , e4 , g4 , ] cmn-raw chord w , ] voice
    one-voice-score ;

: d-minor-score ( -- score )
    [ [ d4 , f4 , a4 , ] cmn-raw chord w , ] voice
    one-voice-score ;

: seventh-score ( -- score )
    [ [ c4 , e4 , g4 , bes4 , ] cmn-raw chord w , ] voice
    one-voice-score ;

: d-note-score ( -- score )
    [ d4 w , ] voice one-voice-score ;

: sounding-ratios ( score -- seq )
    >sounding [ second ] map ;

:: analysis-summary ( analysis -- name sonorities triads
                      exact-triads sevenths exact-sevenths
                      worst )
    analysis name>>
    analysis sonorities>> length
    analysis triads>>
    analysis exact-triads>>
    analysis sevenths>>
    analysis exact-sevenths>>
    analysis worst>> length ;

! --- score-retune ---

! D is 10/9 triadic, 9/8 fifth-chain; the original score
! keeps its ratios and its tuning-name
:: retune-d-check ( -- retuned name original orig-name )
    d-note-score :> score
    score "fifth-chain" score-retune dup sounding-ratios
    swap tuning-name>>
    score sounding-ratios
    score tuning-name>> ;

{ { 9/8 } "fifth-chain" { 10/9 } "triadic" }
[ retune-d-check ] unit-test

! an explicit comma deviation is dropped: comma-up D
! sounds 9/8 as authored, retuning to the same table
! restores the table's 10/9
:: comma-drop-check ( -- authored retuned )
    [ d4 comma-up w , ] voice one-voice-score :> score
    score sounding-ratios
    score "triadic" score-retune sounding-ratios ;

{ { 9/8 } { 10/9 } } [ comma-drop-check ] unit-test

! a bar key signature's tonic re-resolves like a pitch,
! and the original bar is untouched
:: key-tonic-check ( -- retuned original )
    [ c4 q , barline , d4 "major" key-change , d4 q , ]
    voice one-voice-score :> score
    score "fifth-chain" score-retune score-voices first
    bars>> second bar-key tonic>> ratio>>
    score score-voices first bars>> second bar-key
    tonic>> ratio>> ;

{ 9/8 10/9 } [ key-tonic-check ] unit-test

! the copy shares no staves sequence with the original
{ f }
[ d-note-score dup "fifth-chain" score-retune staves>>
  swap staves>> eq? ]
unit-test

[ c-major-score "no-such-tuning" score-retune ] must-fail

! a transposing staff resolves under its written tonic:
! clarinet in A written C-G-Bb over concert A-E-G.  Under
! fifth-chain the written dominant still lands on
! the strings' E (5/2) while written Bb takes the fifth-
! chain minor seventh (concert G 3/2, not the harmonic
! seventh 35/24 triadic/septimal give).  Resolving the
! written pitches under the concert tonic would put the
! written G a septimal comma flat of E instead.
: clarinet-score ( -- score )
    [ a4 q , e5 , g5 , ] voice 1array treble-staff
    [ c5 q , g5 , bes4 , ] voice 1array treble-staff
    a-transposition transposing
    2array bracket-group 1array <score> a4 >>tonic ;

:: clarinet-check ( -- original triadic fifth septimal )
    clarinet-score :> score
    score sounding-ratios sort
    score "triadic" score-retune sounding-ratios sort
    score "fifth-chain" score-retune sounding-ratios sort
    score "septimal" score-retune sounding-ratios sort ;

{ { 35/24 5/3 5/3 5/2 5/2 3 }
  { 35/24 5/3 5/3 5/2 5/2 35/12 }
  { 3/2 5/3 5/3 5/2 5/2 3 }
  { 35/24 5/3 5/3 5/2 5/2 35/12 } }
[ clarinet-check ] unit-test

! --- score-sonorities ---

{ { { 0 4 { 1 5/4 3/2 } } } }
[ c-major-score score-sonorities
  [ [ onset>> ] [ duration>> ] [ ratios>> ] tri 3array ]
  map ]
unit-test

! inversions and octave doublings collapse to the same
! pitch classes
{ { 1 5/4 3/2 } t }
[ [ [ e4 , g4 , c5 , e5 , ] cmn-raw chord w , ] voice
  one-voice-score score-sonorities first
  dup ratios>> swap exact-triad? ]
unit-test

! a single line has no sonorities
{ { } }
[ [ c4 q , d4 q , ] voice one-voice-score
  score-sonorities ]
unit-test

! overlapping voices slice at each onset; a sonority lasts
! until the next onset or end
{ { { 0 1 { 1 5/4 } } { 1 1 { 1 3/2 } } } }
[ [ c4 h , ] voice [ e4 q , g4 , ] voice 2array
  treble-staff 1array <score> score-sonorities
  [ [ onset>> ] [ duration>> ] [ ratios>> ] tri 3array ]
  map ]
unit-test

! --- deviation ---

{ { 0.0 0.0 0.0 } 0.0 0.0 }
[ c-major-score score-sonorities first
  dup sonority-deviations swap
  dup sonority-max-deviation swap
  sonority-mean-deviation ]
unit-test

! D-F-A is an exact minor triad triadic (D 10/9) but a
! syntonic comma off fifth-chain (D 9/8, A 27/16): the
! D-F and F-A pairs each deviate by 81/80
:: d-minor-check ( -- triadic-exact fifth-exact max? mean?
                     comma? )
    d-minor-score "triadic" score-retune score-sonorities
    first exact-triad?
    d-minor-score "fifth-chain" score-retune
    score-sonorities first :> sonority
    sonority exact-triad?
    sonority sonority-max-deviation 21.506 - abs 0.001 <
    sonority sonority-mean-deviation 14.337 - abs 0.001 <
    sonority sonority-max-deviation comma-units 1 - abs
    0.001 < ;

{ t f t t t } [ d-minor-check ] unit-test

! the harmonic seventh is just in the deviation set, and
! the tritone 45/32 sits 7.71 cents from 7/5
{ { 0.0 } t }
[ 0 1 { 1 7/4 } sonority boa sonority-deviations
  0 1 { 1 45/32 } sonority boa sonority-max-deviation
  7.712 - abs 0.001 < ]
unit-test

! fewer than two pitch classes: no pairs, no deviation
:: single-class-check ( -- deviations max mean exact? )
    0 1 { 1 } sonority boa :> sonority
    sonority sonority-deviations
    sonority sonority-max-deviation
    sonority sonority-mean-deviation
    sonority exact-triad? ;

{ { } 0 0 f } [ single-class-check ] unit-test

{ t 0.0 }
[ 81/80 ratio-cents comma-units 1 - abs 0.001 <
  0 comma-units ]
unit-test

! --- exact septimal seventh ---

! C-E-G-Bb closes as 4:5:6:7 under triadic and septimal
! (Bb 7/4), but not fifth-chain (Bb 9/5)
{ { 1 5/4 3/2 7/4 } t t f }
[ seventh-score "triadic" score-retune score-sonorities
  first dup ratios>> swap exact-septimal-seventh?
  seventh-score "septimal" score-retune score-sonorities
  first exact-septimal-seventh?
  seventh-score "fifth-chain" score-retune
  score-sonorities first exact-septimal-seventh? ]
unit-test

! --- analyze-tuning ---

:: triadic-analysis-check ( -- name sonorities triads
                            exact-triads sevenths
                            exact-sevenths worst mean max )
    c-major-score "triadic" analyze-tuning :> analysis
    analysis analysis-summary
    analysis mean-deviation>>
    analysis max-deviation>> ;

{ "triadic" 1 1 1 0 0 1 0.0 0.0 }
[ triadic-analysis-check ] unit-test

{ "septimal" 1 0 0 1 1 1 }
[ seventh-score "septimal" analyze-tuning
  analysis-summary ]
unit-test

! meantone's third is a hair off 5/4 and its fifth 5.38
! cents narrow of 3/2: not exact, max deviation the fifth
:: meantone-check ( -- exact-triads max-in-range? )
    c-major-score "meantone" analyze-tuning :> analysis
    analysis exact-triads>>
    analysis max-deviation>> dup 5 > swap 6 < and ;

{ 0 t } [ meantone-check ] unit-test

! nothing sounds together: zeroed summary, empty worst
:: empty-analysis-check ( -- name sonorities triads
                            exact-triads sevenths
                            exact-sevenths worst mean max )
    [ c4 q , d4 q , ] voice one-voice-score
    "triadic" analyze-tuning :> analysis
    analysis analysis-summary
    analysis mean-deviation>>
    analysis max-deviation>> ;

{ "triadic" 0 0 0 0 0 0 0 0 }
[ empty-analysis-check ] unit-test

! worst ordering: C-C# (41.06 cents from 16/15) ahead of
! the comma-off D-F-A ahead of the exact C major, all one
! beat long, so the weighted mean is the plain mean of
! 0, 14.337 and 41.059
:: progression-check ( -- worst-onsets mean? max? triads
                         exact-triads )
    [ [ c4 , e4 , g4 , ] cmn-raw chord q ,
      [ d4 , f4 , a4 , ] cmn-raw chord q ,
      [ c4 , cis4 , ] cmn-raw chord q , ] voice
    one-voice-score "fifth-chain" analyze-tuning
    :> analysis
    analysis worst>> [ onset>> ] map
    analysis mean-deviation>> 18.465 - abs 0.001 <
    analysis max-deviation>> 41.059 - abs 0.001 <
    analysis triads>>
    analysis exact-triads>> ;

{ { 2 1 0 } t t 2 1 } [ progression-check ] unit-test

! worst is capped at five, ties broken by onset
{ 5 { 0 1 2 3 4 } }
[ [ [ [ c4 , cis4 , ] cmn-raw chord q , barline , ]
    6 repeat-times , ] voice one-voice-score
  "triadic" analyze-tuning worst>>
  dup length swap [ onset>> ] map ]
unit-test

! retuning reaches inside tuplets and repeat-sections
{ { 9/8 4/3 27/16 } { 9/8 9/8 } }
[ [ [ d4 e , f4 , a4 , ] cmn-raw triplet , ] voice
  one-voice-score "fifth-chain" score-retune
  sounding-ratios
  [ [ d4 q , ] repeat-twice , ] voice one-voice-score
  "fifth-chain" score-retune sounding-ratios ]
unit-test

! marks and lyric syllables are copied, not shared
:: lyric-check ( -- text shared? )
    [ c4 q "la" lyric , e4 q , ] voice one-voice-score
    :> score
    score "fifth-chain" score-retune score-voices first
    voice-events events-marks first :> mark
    mark value>> text>>
    mark score score-voices first voice-events
    events-marks first eq? ;

{ "la" f } [ lyric-check ] unit-test

! a transposing staff-group keeps its interval and resolves
! under its written tonic: written D is the written tonic
! over concert C, so it sounds concert C exactly under
! every table (the tonic anchor is preserved), not a comma
! sharp under fifth-chain as reading it as degree 2 of the
! concert key would give
:: transposing-check ( -- triadic fifth-chain )
    [ d4 w , ] voice 1array treble-staff 1array piano-staff
    b-flat-transposition transposing 1array <score>
    :> score
    score sounding-ratios
    score "fifth-chain" score-retune sounding-ratios ;

{ { 1 } { 1 } } [ transposing-check ] unit-test

! anchored retune: V7 on the dominant degree closes in
! septimal only when the anchor moves to the dominant
:: dominant-seventh-score ( -- score )
    [ [ c4 , e4 , g4 , ] cmn-raw chord w , barline ,
      [ g3 , b3 , d4 , f4 , ] cmn-raw chord w , barline ,
      [ c4 , e4 , g4 , ] cmn-raw chord w , ] voice
    one-voice-score ;

{ 0 1 }
[ dominant-seventh-score "septimal" analyze-tuning
  [ exact-sevenths>> ] [ sevenths>> ] bi ] unit-test

{ 1 1 }
[ dominant-seventh-score "septimal"
  1 g3 2array 1array >hashtable analyze-tuning/anchored
  [ exact-sevenths>> ] [ sevenths>> ] bi ] unit-test

! anchored ratios: G B D F = 3/4 15/16 9/8 21/16 (4:5:6:7)
{ { 3/4 15/16 9/8 21/16 } }
[ dominant-seventh-score "septimal"
  1 g3 2array 1array >hashtable score-retune/anchored
  >sounding [ first 4 = ] filter [ second ] map ] unit-test

! anchor before its bar does not apply; bad anchors throw
{ { 3/4 15/16 10/9 4/3 } }
[ dominant-seventh-score "septimal"
  5 g3 2array 1array >hashtable score-retune/anchored
  >sounding [ first 4 = ] filter [ second ] map ] unit-test

[ dominant-seventh-score "septimal"
  -1 g3 2array 1array >hashtable score-retune/anchored ]
must-fail
[ dominant-seventh-score "septimal"
  1 42 2array 1array >hashtable score-retune/anchored ]
must-fail

! a metronome mark's value { beat-duration bpm } holds a
! ratio; retuning must copy it, not crash cloning it
{ { 1/4 56 } }
[ [ c4 q 1/4 56 metronome , d4 q , ] voice one-voice-score
  "septimal" score-retune score-voices first voice-events
  events-marks first value>> ] unit-test

! Just intervals and exact patterns are public constants
! (Space sync reads them).
{ 15 { 1 5/4 3/2 7/4 } }
[ just-intervals length
  "septimal-seventh" exact-patterns at ] unit-test
