USING: accessors arrays assocs continuations eval
       hashtables kernel locals make math music.notation
       music.notation.accompaniment music.notation.model
       music.notation.nonchord music.notation.pitches
       music.notation.roman music.notation.tuning
       sequences tools.test ;
IN: music.notation.roman.tests

! Round trip helper: parse in a key, read back.
:: round-trip ( string tonic mode -- labels )
    string tonic mode roman>skeleton tonic mode
    skeleton>roman-labels ;

! Diatonic major, all degrees.
{ { "I" "ii" "iii" "IV" "V" "vi" "vii°" "I" } }
[ "I ii iii IV V vi vii° I" c4 "major" round-trip ]
unit-test

! Diatonic minor (harmonic convention).
{ { "i" "ii°" "III" "iv" "V" "VI" "vii°" "i" } }
[ "i ii° III iv V VI vii° i" a3 "minor" round-trip ]
unit-test

! Inversions and figured bass.
{ { "I6" "I64" "V65" "V43" "V42" "ii6" "vii°6" } }
[ "I6 I64 V65 V43 V42 ii6 vii°6" c4 "major" round-trip ]
unit-test

! Seventh qualities.
{ { "IM7" "ii7" "iii7" "IVM7" "V7" "vi7" "viiø7" } }
[ "IM7 ii7 iii7 IVM7 V7 vi7 viiø7" c4 "major"
  round-trip ] unit-test

{ { "iM7" "iiø7" "V7" "vii°7" "i" } }
[ "iM7 iiø7 V7 vii°7 i" a3 "minor" round-trip ]
unit-test

! Borrowed chords and the Neapolitan.
{ { "i" "iv" "♭VI" "♭III" "I" } }
[ "i iv ♭VI ♭III I" c4 "major" round-trip ] unit-test

{ { "N6" "V" "i" } }
[ "N6 V i" a3 "minor" round-trip ] unit-test

{ { "N6" "V" "I" } }
[ "♭II6 V I" c4 "major" round-trip ] unit-test

! Secondary dominants and applied diminished.
{ { "V/V" "V" "I" } }
[ "V/V V I" c4 "major" round-trip ] unit-test

{ { "V7/ii" "ii" "V" "I" } }
[ "V7/ii ii V I" c4 "major" round-trip ] unit-test

{ { "vii°/V" "V" "I" } }
[ "vii°/V V I" c4 "major" round-trip ] unit-test

{ { "V/vi" "vi" "ii" "V" "I" } }
[ "V/vi vi ii V I" c4 "major" round-trip ] unit-test

! Augmented and sus.
{ { "V+" "I" "Vsus4" "V" "I" } }
[ "V+ I Vsus4 V I" c4 "major" round-trip ] unit-test

{ { "III+" "VI" } }
[ "III+ VI" a3 "minor" round-trip ] unit-test

! Beats in the string, barlines ignored.
{ { 2 2 4 } }
[ "I:2 V:2 | I" c4 "major" roman>skeleton
  [ beats>> ] map ] unit-test

! A chromatic chord without resolution is not called
! secondary: D major in C going to D minor stays II.
{ { "II" "ii" } }
[ "II ii" c4 "major" round-trip ] unit-test

! --- score analysis ---

:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;

! Perfect authentic cadence: V-I, soprano tonic.
{ { "perfect" } }
[ [ d5 w , c5 w , ] voice
  [ b4 w , e4 w , ] voice
  [ g3 w , c4 w , ] voice
  [ g2 w , c3 w , ] voice satb
  roman-analysis roman-cadences [ kind>> ] map ]
unit-test

! Imperfect: soprano third at the tonic.
{ { "imperfect" } }
[ [ d5 w , e5 w , ] voice
  [ b4 w , g4 w , ] voice
  [ g3 w , c4 w , ] voice
  [ g2 w , c3 w , ] voice satb
  roman-analysis roman-cadences [ kind>> ] map ]
unit-test

! Half cadence: the piece ends on V.
{ { "half" } }
[ [ e5 w , d5 w , ] voice
  [ g4 w , b4 w , ] voice
  [ c4 w , g3 w , ] voice
  [ c3 w , g2 w , ] voice satb
  roman-analysis roman-cadences [ kind>> ] map ]
unit-test

! Deceptive V-vi and plagal IV-I.
{ { "deceptive" } }
[ [ d5 w , e5 w , ] voice
  [ b4 w , c5 w , ] voice
  [ g3 w , a3 w , ] voice
  [ g2 w , a2 w , ] voice satb
  roman-analysis roman-cadences [ kind>> ] map ]
unit-test

{ { "plagal" } }
[ [ f5 w , e5 w , ] voice
  [ a4 w , g4 w , ] voice
  [ c4 w , c4 w , ] voice
  [ f3 w , c3 w , ] voice satb
  roman-analysis roman-cadences [ kind>> ] map ]
unit-test

! Phrygian half in A minor: iv6-V at the end.
{ { "phrygian-half" } }
[ [ a4 w , b4 w , ] voice
  [ f4 w , e4 w , ] voice
  [ d4 w , gis3 w , ] voice
  [ f3 w , e3 w , ] voice
  4array [ 1array treble-staff ] map
  choir-group 1array <score> a3 >>tonic
  "minor" >>mode { 4 4 } >>time
  roman-analysis roman-cadences [ kind>> ] map ]
unit-test

! Non-chord tone: D passing over a C-major chord is
! named as residue, the label stays I.
{ { 0 1 } }
[ [ e5 h , d5 h , ] voice
  [ e4 w , ] voice
  [ c4 w , ] voice
  [ c3 w , ] voice satb roman-analysis
  [ non-chord>> length ] map ]
unit-test

! Incomplete chord: root and fifth only, diatonic
! quality chosen, third named missing.
{ { { "I" 1 } } }
[ [ g4 w , ] voice [ c4 w , ] voice
  [ c3 w , ] voice [ c2 w , ] voice satb
  roman-analysis
  [ dup label>> swap missing>> length 2array ] map ]
unit-test

! Key change followed bar by bar: F major, then a
! declared change to D minor at bar 2.
{ { "I" "i" } }
[ [ a4 w , barline , d4 "minor" key-change ,
    f4 w , ] voice 1array treble-staff
  [ f3 w , barline , d3 w , ] voice 1array bass-staff
  2array piano-staff 1array <score> f4 >>tonic
  "major" >>mode { 4 4 } >>time
  roman-analysis roman-labels ]
unit-test

! Explicit key segments over a score whose signature
! does not state the modulation.
{ { "I" "i" "I" } }
[ [ a4 w , barline , f4 w , barline , a4 w , ] voice
  1array treble-staff
  [ f3 w , barline , d3 w , barline , f3 w , ] voice
  1array bass-staff
  2array piano-staff 1array <score> f4 >>tonic
  "major" >>mode { 4 4 } >>time
  [ 2 d4 "minor" key-signature boa 2array ,
    3 f4 "major" key-signature boa 2array , ]
  { } make >hashtable roman-analysis/keys
  roman-labels ]
unit-test

! Picardy third: final major tonic in minor is I and
! the message names it.
{ t }
[ [ e5 w , ] voice [ a4 w , ] voice
  [ cis4 w , ] voice [ a2 w , ] voice
  4array [ 1array treble-staff ] map
  choir-group 1array <score> a3 >>tonic
  "minor" >>mode { 4 4 } >>time
  roman-analysis last message>>
  "ピカルディ" swap subseq? ]
unit-test

! Progression string groups by bar.
{ "I | V | I" }
[ [ e5 w , barline , d5 w , barline , c5 w , ] voice
  [ g4 w , barline , b4 w , barline , e4 w , ] voice
  [ c4 w , barline , g3 w , barline , c4 w , ] voice
  [ c3 w , barline , g2 w , barline , c3 w , ] voice
  satb roman-analysis roman>progression ]
unit-test

! Classified residue: the passing D is named as a
! passing tone with its resolution ratio, in the
! decorations slot and in the message, label stays I.
{ { { "I" { "PT" } } } }
[ [ e5 q , d5 q , c5 h , ] voice
  [ e4 w , ] voice
  [ c4 w , ] voice
  [ c3 w , ] voice satb roman-analysis
  [ non-chord>> empty? not ] filter
  [ dup label>> swap decorations>> [ kind>> ] map
    2array ] map ] unit-test

{ t }
[ [ e5 q , d5 q , c5 h , ] voice
  [ e4 w , ] voice
  [ c4 w , ] voice
  [ c3 w , ] voice satb roman-analysis
  [ non-chord>> empty? not ] filter first message>>
  "経過音 PT" swap subseq? ] unit-test

! Rootless tonic row: three A-C slices between full
! F-major slices read as I, not iii. One smoothing
! pass reaches only the outer two; the middle follows
! on the second pass, and smoothed slices are not
! claimed back by the other neighbour.
{ { "I" "I6" "I6" "I6" "I" } }
[ [ a4 w , barline , a4 w , barline , a4 w , barline ,
    a4 w , barline , a4 w , ] voice
  1array treble-staff
  [ f2 w , barline , [ a2 , c3 , ] cmn-raw chord w ,
    barline , [ a2 , c3 , ] cmn-raw chord w , barline ,
    [ a2 , c3 , ] cmn-raw chord w , barline ,
    f2 w , ] voice
  1array bass-staff
  2array piano-staff 1array <score> f4 >>tonic
  "major" >>mode { 4 4 } >>time
  roman-analysis roman-labels ] unit-test

! Parse errors throw.
[ "I X9 I" c4 "major" roman>skeleton ]
[ ] must-fail-with

[ "Q" c4 "major" roman>skeleton ]
[ ] must-fail-with

! --- augmented-sixth and common-tone chords ---

! The synthetic cadence progression round-trips:
! Neapolitan, german sixth, cadential 6/4, V, I.
{ { "N6" "Ger+6" "I64" "V" "I" } }
[ "N6 Ger+6 I64 V I" c4 "major" round-trip ] unit-test

{ { "It+6" "V" "I" } }
[ "It+6 V I" c4 "major" round-trip ] unit-test

{ { "Fr+6" "V" "I" } }
[ "Fr+6 V I" c4 "major" round-trip ] unit-test

! Direct Ger+6 -> V also reads as german (the parallel
! fifth that invites is harmony's finding, not a
! reason to refuse the label).
{ { "Ger+6" "V" "I" } }
[ "Ger+6 V I" c4 "major" round-trip ] unit-test

! Minor: flat-6 and flat-3 are diatonic, same pattern.
{ { "i" "Ger+6" "V" "i" } }
[ "i Ger+6 V i" a3 "minor" round-trip ] unit-test

! Common-tone chords between two statements of the
! chord they decorate.
{ { "I" "CT°7" "I" } }
[ "I CT°7 I" c4 "major" round-trip ] unit-test

{ { "I" "CT+6" "I" } }
[ "I CT+6 I" c4 "major" round-trip ] unit-test

{ { "V" "CT°7" "V" } }
[ "V CT°7/V V" c4 "major" round-trip ] unit-test

! Spelling distinguishes Ger+6 from the enharmonic
! dominant seventh: flat-VI7 spelled with G-flat is
! not read as Ger+6 even resolving to V.
{ { "♭VI7" "V" "I" } }
[ "♭VI7 V I" c4 "major" round-trip ] unit-test

! A german shape without its context (here resolving
! to I from iv, neighbours unlike) keeps an ordinary
! numeral, and the message says why.
{ f }
[ "iv Ger+6 I" c4 "major" round-trip second
  "Ger+6" = ] unit-test

! A common-tone shape without same neighbours likewise.
{ f }
[ "I CT°7 V" c4 "major" round-trip second
  "CT°7" = ] unit-test

! A plain I64 that does not move to V is not cadential
! and does not license Ger+6 before it.
{ f }
[ "Ger+6 I64 I" c4 "major" round-trip first
  "Ger+6" = ] unit-test

! Score analysis: SATB N6-Ger+6-I64-V-I, with the
! german quality and the triadic cents in the message.
:: ger-score ( -- score )
    [ f4 w , barline , fis4 w , barline , e4 w , barline ,
      g4 w , barline , c5 w , ] voice
    [ des4 w , barline , c4 w , barline , c4 w , barline ,
      d4 w , barline , e4 w , ] voice
    [ aes2 w , barline , ees3 w , barline , g3 w , barline ,
      b2 w , barline , g3 w , ] voice
    [ f2 w , barline , aes2 w , barline , g2 w , barline ,
      g2 w , barline , c3 w , ] voice satb ;

{ { "N6" "Ger+6" "I64" "V" "I" } }
[ ger-score roman-analysis roman-labels ] unit-test

{ "german-sixth" }
[ ger-score roman-analysis second quality>> ] unit-test

{ t }
[ ger-score roman-analysis second message>>
  "225/128" swap subseq? ] unit-test

{ t }
[ ger-score roman-analysis second message>>
  "977" swap subseq? ] unit-test

! The score's tuning-name decides the reported cents:
! septimal Ger+6 is 7/4, 969 cents.
{ t }
[ ger-score "septimal" >>tuning-name roman-analysis
  second message>> "7/4" swap subseq? ] unit-test

{ t }
[ ger-score "septimal" >>tuning-name roman-analysis
  second message>> "969" swap subseq? ] unit-test

! Common-tone diminished seventh in a score.
{ { "I" "CT°7" "I" } }
[ [ c4 w , barline , a3 w , barline , c4 w , ] voice
  [ g3 w , barline , ges3 w , barline , g3 w , ] voice
  [ e3 w , barline , ees3 w , barline , e3 w , ] voice
  [ c3 w , barline , c3 w , barline , c3 w , ] voice satb
  roman-analysis roman-labels ] unit-test

! Common-tone augmented sixth in a score: the german
! pitch set between tonic chords, quality distinct.
{ { { "I" "CT+6" "I" }
    "common-tone-augmented-sixth" } }
[ [ c4 w , barline , fis4 w , barline , c4 w , ] voice
  [ g3 w , barline , ees4 w , barline , g3 w , ] voice
  [ e3 w , barline , c4 w , barline , e3 w , ] voice
  [ c3 w , barline , aes2 w , barline , c3 w , ] voice satb
  roman-analysis dup roman-labels
  swap second quality>> 2array ] unit-test

! Just-intonation distinction, exact ratios and cents
! bands: triadic aug6 225/128 (976-977c) against the
! seventh reading 16/9 (996-997c); septimal 7/4
! (968-969c) against 25/14 (1003-1005c); meantone
! narrower still (965-966c). Equal temperament: both
! 1000c.
{ 225/128 }
[ c4 triadic-tuning augmented-sixth-ratio ] unit-test

{ 16/9 }
[ c4 triadic-tuning enharmonic-seventh-ratio ] unit-test

{ 7/4 }
[ c4 septimal-tuning augmented-sixth-ratio ] unit-test

{ 25/14 }
[ c4 septimal-tuning enharmonic-seventh-ratio ]
unit-test

{ t }
[ c4 triadic-tuning augmented-sixth-ratio ratio-cents
  dup 976 > swap 977 < and ] unit-test

{ t }
[ c4 triadic-tuning enharmonic-seventh-ratio
  ratio-cents dup 996 > swap 997 < and ] unit-test

{ t }
[ c4 septimal-tuning augmented-sixth-ratio ratio-cents
  dup 968 > swap 969 < and ] unit-test

{ t }
[ c4 septimal-tuning enharmonic-seventh-ratio
  ratio-cents dup 1003 > swap 1005 < and ] unit-test

{ t }
[ c4 meantone-tuning augmented-sixth-ratio ratio-cents
  dup 965 > swap 966 < and ] unit-test

{ t }
[ c4 meantone-tuning enharmonic-seventh-ratio
  ratio-cents dup 1006 > swap 1007 < and ] unit-test

! CT°7 over a non-tonic, non-dominant target throws.
[ "CT°7/ii" c4 "major" roman>skeleton ]
[ ] must-fail-with
