USING: accessors arrays assocs combinators kernel locals math
       make music.notation music.notation.harmony
       music.notation.model music.notation.pitches
       sequences sorting tools.test ;
IN: music.notation.harmony.tests

:: satb ( s a t b -- score )
    s 1array treble-staff a 1array treble-staff
    t 1array bass-staff b 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;

:: kinds ( score -- kinds )
    score harmony-check [ kind>> ] map sort >array ;

:: kind-count ( score kind -- n )
    score harmony-check [ kind>> kind = ] filter length ;

! Parallel fifths S-B (and T-B octaves) in the flawed
! progression; contrary motion into a fifth is clean.
: parallel-score ( -- score )
    [ g4 h , a4 h , ] voice
    [ e4 h , f4 h , ] voice
    [ c4 h , d4 h , ] voice
    [ c3 h , d3 h , ] voice satb ;

{ 2 } [ parallel-score "parallel-fifth" kind-count ]
unit-test
{ 1 } [ parallel-score "parallel-octave" kind-count ]
unit-test

: contrary-score ( -- score )
    [ g4 h , f4 h , ] voice
    [ e4 h , d4 h , ] voice
    [ c4 h , a3 h , ] voice
    [ c3 h , d3 h , ] voice satb ;

{ 0 } [ contrary-score "parallel-fifth" kind-count ]
unit-test
{ 0 } [ contrary-score "parallel-octave" kind-count ]
unit-test

! Direct fifth in outer voices: soprano leaps up to the
! fifth over a rising bass.
: direct-score ( -- score )
    [ c5 h , g5 h , ] voice
    [ e4 h , e4 h , ] voice
    [ g3 h , g3 h , ] voice
    [ c3 h , c4 h , ] voice satb ;

{ 1 } [ direct-score "direct-fifth" kind-count ] unit-test

! Stepwise soprano into the same fifth is not direct.
: direct-clean-score ( -- score )
    [ a4 h , g4 h , ] voice
    [ e4 h , e4 h , ] voice
    [ c4 h , b3 h , ] voice
    [ c3 h , c3 h , ] voice satb ;

{ 0 } [ direct-clean-score "direct-fifth" kind-count ]
unit-test

! Crossing and spacing: alto below tenor, soprano far
! above alto.
: crossing-score ( -- score )
    [ c6 w , ] voice
    [ c4 w , ] voice
    [ e4 w , ] voice
    [ c3 w , ] voice satb ;

{ 1 } [ crossing-score "voice-crossing" kind-count ]
unit-test
{ 1 } [ crossing-score "spacing-gap" kind-count ]
unit-test

! Overlap: alto rises above the soprano's previous pitch.
: overlap-score ( -- score )
    [ e5 h , d5 h , ] voice
    [ c5 h , f5 h , ] voice
    [ g3 h , g3 h , ] voice
    [ c3 h , c3 h , ] voice satb ;

{ 1 } [ overlap-score "voice-overlap" kind-count ]
unit-test

! Leading tone over a dominant bass, unresolved and
! resolved.
: leading-bad-score ( -- score )
    [ b4 h , a4 h , ] voice
    [ d4 h , d4 h , ] voice
    [ g3 h , g3 h , ] voice
    [ g2 h , g2 h , ] voice satb ;

{ 1 } [ leading-bad-score "unresolved-leading-tone"
        kind-count ] unit-test

: leading-good-score ( -- score )
    [ b4 h , c5 h , ] voice
    [ d4 h , e4 h , ] voice
    [ g3 h , g3 h , ] voice
    [ g2 h , c3 h , ] voice satb ;

{ 0 } [ leading-good-score "unresolved-leading-tone"
        kind-count ] unit-test

! Chordal seventh (F over G bass) resolving down by step
! or not.
: seventh-bad-score ( -- score )
    [ f4 h , g4 h , ] voice
    [ b3 h , b3 h , ] voice
    [ d3 h , d3 h , ] voice
    [ g2 h , g2 h , ] voice satb ;

{ 1 } [ seventh-bad-score "unresolved-seventh"
        kind-count ] unit-test

: seventh-good-score ( -- score )
    [ f4 h , e4 h , ] voice
    [ b3 h , c4 h , ] voice
    [ d3 h , d3 h , ] voice
    [ g2 h , c3 h , ] voice satb ;

{ 0 } [ seventh-good-score "unresolved-seventh"
        kind-count ] unit-test

! Augmented melodic interval: F to G# in the soprano.
: augmented-score ( -- score )
    [ f4 h , gis4 h , ] voice
    [ c4 h , e4 h , ] voice
    [ a3 h , b3 h , ] voice
    [ f2 h , e2 h , ] voice satb ;

{ 1 } [ augmented-score "augmented-melodic" kind-count ]
unit-test

! A clean four-part cadence: no voice-leading findings;
! the dominant chord still earns a comma-placement info
! (D at 10/9 under a C tonic).
: clean-score ( -- score )
    [ e5 h , d5 h , e5 h , ] voice
    [ g4 h , g4 h , g4 h , ] voice
    [ c4 h , b3 h , c4 h , ] voice
    [ c3 h , g2 h , c3 h , ] voice satb ;

{ { "comma-placement" } } [ clean-score kinds ]
unit-test

! Comma placement: the C-major chord with D a comma low
! (the chorale's beat-55 shape, here G below its just
! fifth) closes after comma-up on G.  Authored under the
! default C tonic triadic: G is 3/2 exact, so use the
! F-major chord whose C is 4/3 * 3/2 = 2 exact too;
! instead a D-minor chord under an F tonic is exact and
! a G-major chord there has D at 20/9, a comma below
! 9/4: comma-up on D closes it.
:: comma-score ( -- score )
    [ [ g4 , b4 , d5 , ] cmn-raw chord w , ] voice
    1array treble-staff 1array <score> f4 >>tonic ;

! The authored ratios are C-tonic triadic (G 3/2, B 15/8,
! D 10/9): the sonority {3/2, 15/8, 10/9} reduced is
! {3/2, 15/8, 10/9}; comma-up on D (10/9 * 81/80 = 9/8)
! gives {9/8, 3/2, 15/8} = G major exact.
{ 1 } [ comma-score "comma-placement" kind-count ]
unit-test

! An exact triad needs no comma.
:: exact-score ( -- score )
    [ [ c4 , e4 , g4 , ] cmn-raw chord w , ] voice
    1array treble-staff 1array <score> c4 >>tonic ;

{ 0 } [ exact-score "comma-placement" kind-count ]
unit-test

! Tuning summary: four tables, triadic closes the triad.
{ 4 } [ exact-score harmony-tuning-summary length ]
unit-test

! Verdict sentence counts severities.
{ "harmony check: 3 error(s), 0 warning(s), 0 info" }
[ parallel-score harmony-check harmony-verdict ]
unit-test

! Findings carry bar, beat, voices and pitches.
:: first-finding-check ( -- kind bar beat voices )
    parallel-score harmony-check first :> finding
    finding kind>> finding bar>> finding beat>>
    finding voices>> ;

{ "parallel-fifth" 1 2 { 0 2 } }
[ first-finding-check ] unit-test

! Unresolved suspension: F prepared over an F bass,
! held into an accented 4th over C, then leaping away.
! Resolving down to E is clean; so is retardation up.
: suspension-bad-score ( -- score )
    [ f4 h , f4 q , c5 q , ] voice
    [ a3 h , e4 h , ] voice
    [ c4 h , g3 h , ] voice
    [ f2 h , c3 h , ] voice satb ;

{ 1 } [ suspension-bad-score "unresolved-suspension"
        kind-count ] unit-test

: suspension-good-score ( -- score )
    [ f4 h , f4 q , e4 q , ] voice
    [ a3 h , e4 h , ] voice
    [ c4 h , g3 h , ] voice
    [ f2 h , c3 h , ] voice satb ;

{ 0 } [ suspension-good-score "unresolved-suspension"
        kind-count ] unit-test

! Unresolved appoggiatura: leap into an accented 4th
! over the bass, leap out again. Stepping down to the
! chord third resolves it.
: appoggiatura-bad-score ( -- score )
    [ a4 q , f5 q , c6 h , ] voice
    [ e4 w , ] voice
    [ g3 w , ] voice
    [ c3 w , ] voice satb ;

{ 1 } [ appoggiatura-bad-score
        "unresolved-appoggiatura" kind-count ] unit-test

: appoggiatura-good-score ( -- score )
    [ a4 q , f5 q , e5 h , ] voice
    [ e4 w , ] voice
    [ g3 w , ] voice
    [ c3 w , ] voice satb ;

{ 0 } [ appoggiatura-good-score
        "unresolved-appoggiatura" kind-count ] unit-test

! The severity table is the single definition the checkers
! and the Space sync dump read.
{ "error" "warning" "info" 18 }
[ "parallel-fifth" harmony-finding-severities at
  "direct-octave" harmony-finding-severities at
  "comma-placement" harmony-finding-severities at
  harmony-finding-severities assoc-size ] unit-test

! Ger+6 -> V direct parallels the flat-6/flat-3 fifth
! into 5/2 (tenor-bass here), and the finding names
! the context and the cadential-6/4 remedy. Inserting
! the cadential 6/4 (flat-3 held over the dominant
! bass) removes the parallel.
: ger6-direct-score ( -- score )
    [ fis4 w , barline , g4 w , barline , e4 w , ] voice
    [ c4 w , barline , b3 w , barline , c4 w , ] voice
    [ ees3 w , barline , d3 w , barline , e3 w , ] voice
    [ aes2 w , barline , g2 w , barline , c3 w , ] voice
    satb ;

{ 1 } [ ger6-direct-score "parallel-fifth" kind-count ]
unit-test

{ t }
[ ger6-direct-score harmony-check
  [ kind>> "parallel-fifth" = ] filter first message>>
  "Ger+6" swap subseq? ] unit-test

: ger6-cadential-score ( -- score )
    [ fis4 w , barline , g4 w , barline , g4 w , barline ,
      e4 w , ] voice
    [ c4 w , barline , c4 w , barline , b3 w , barline ,
      c4 w , ] voice
    [ ees3 w , barline , ees3 w , barline , d3 w , barline ,
      e3 w , ] voice
    [ aes2 w , barline , g2 w , barline , g2 w , barline ,
      c3 w , ] voice satb ;

{ 0 } [ ger6-cadential-score "parallel-fifth" kind-count ]
unit-test
! --- doubling, tendency catalog, fusion, V7 solutions ---

! The catalog covers leading, chordal seventh,
! augmented-sixth and borrowed tones, with doubling
! rules; pull is derived from the resolving ratio.
{ 18 "never" "never" "avoid" "free" }
[ tendency-tone-catalog length
  "leading-tone" tendency-tone-named doubling>>
  "augmented-sixth-sharp4" tendency-tone-named
  doubling>>
  "borrowed-flat6" tendency-tone-named doubling>>
  "minor-subtonic" tendency-tone-named doubling>> ]
unit-test

{ t 0 }
[ "leading-tone" tendency-tone-named tendency-strength
  "chordal-seventh" tendency-tone-named
  tendency-strength >
  "chordal-seventh" tendency-tone-named
  tendency-strength 0 >
  and
  "picardy-third" tendency-tone-named
  tendency-strength ] unit-test

! Fusion is re-derived from the ratio: octave strongest,
! just fifth over septimal fifth-like over wolf fifth.
{ 1 t }
[ 2 fusion-strength
  3/2 fusion-strength 7/5 fusion-strength >
  7/5 fusion-strength 40/27 fusion-strength >
  1.495 fusion-strength 7/5 fusion-strength >
  and and ] unit-test

! Doubled leading tone in V, doubled seventh in an
! incomplete V7, doubled major third, missing third.
: doubled-leading-score ( -- score )
    [ b4 w , ] voice [ d4 w , ] voice
    [ b3 w , ] voice [ g2 w , ] voice satb ;

{ 1 "never" }
[ doubled-leading-score "doubled-leading-tone"
  kind-count
  doubled-leading-score doubling-assessments first
  verdict>> ] unit-test

: doubled-seventh-score ( -- score )
    [ f5 w , ] voice [ b4 w , ] voice
    [ f4 w , ] voice [ g2 w , ] voice satb ;

{ 1 }
[ doubled-seventh-score "doubled-tendency" kind-count ]
unit-test

: doubled-third-score ( -- score )
    [ e5 w , ] voice [ e4 w , ] voice
    [ c4 w , ] voice [ c3 w , ] voice satb ;

{ 1 "incomplete-fifth-omitted" }
[ doubled-third-score "doubled-third" kind-count
  doubled-third-score doubling-assessments first
  completeness>> ] unit-test

: missing-third-score ( -- score )
    [ g4 w , ] voice [ g3 w , ] voice
    [ c4 w , ] voice [ c3 w , ] voice satb ;

{ 1 "incomplete" }
[ missing-third-score "incomplete-chord" kind-count
  missing-third-score doubling-assessments first
  verdict>> ] unit-test

! Clean cadence chords all double the root, preferred.
{ { "preferred" "preferred" "preferred" } }
[ clean-score doubling-assessments
  [ verdict>> ] map >array ] unit-test

! Neapolitan: the bass (degree 4) doubles, flat-2 never.
: n6-good-score ( -- score )
    [ aes4 w , ] voice [ f4 w , ] voice
    [ des4 w , ] voice [ f2 w , ] voice satb ;

{ 0 "preferred" }
[ n6-good-score "doubled-tendency" kind-count
  n6-good-score doubling-assessments first verdict>> ]
unit-test

: n6-bad-score ( -- score )
    [ des5 w , ] voice [ aes4 w , ] voice
    [ des4 w , ] voice [ f2 w , ] voice satb ;

{ 1 }
[ n6-bad-score "doubled-tendency" kind-count ]
unit-test

! Italian sixth doubles the tonic; doubling flat-6 is a
! doubled tendency, and a sharp-4 held into the next
! chord does not open to degree 5.
: it6-good-score ( -- score )
    [ c5 w , ] voice [ c4 w , ] voice
    [ fis3 w , ] voice [ aes2 w , ] voice satb ;

{ "italian-sixth" "preferred" 0 }
[ it6-good-score doubling-assessments first
  dup quality>> swap verdict>>
  it6-good-score "doubled-tendency" kind-count ]
unit-test

: it6-bad-score ( -- score )
    [ aes4 w , ] voice [ c4 w , ] voice
    [ fis3 w , ] voice [ aes2 w , ] voice satb ;

{ 1 }
[ it6-bad-score "doubled-tendency" kind-count ]
unit-test

: aug6-held-score ( -- score )
    [ c5 h , d5 h , ] voice
    [ c4 h , b4 h , ] voice
    [ fis3 h , fis3 h , ] voice
    [ aes2 h , g2 h , ] voice satb ;

{ 1 }
[ aug6-held-score "unresolved-tendency" kind-count ]
unit-test

! The three V7-I solutions, classified.
: v7-standard-score ( -- score )
    [ f4 h , e4 h , ] voice
    [ d4 h , c4 h , ] voice
    [ b3 h , c4 h , ] voice
    [ g2 h , c3 h , ] voice satb ;

: v7-incomplete-score ( -- score )
    [ f4 h , e4 h , ] voice
    [ b3 h , c4 h , ] voice
    [ g3 h , g3 h , ] voice
    [ g2 h , c3 h , ] voice satb ;

: v7-drop-score ( -- score )
    [ b4 h , g4 h , ] voice
    [ f4 h , e4 h , ] voice
    [ d4 h , c4 h , ] voice
    [ g2 h , c3 h , ] voice satb ;

{ { "standard" } { "incomplete-v7" }
  { "leading-tone-drop" } }
[ v7-standard-score v7-resolutions [ solution>> ] map
  >array
  v7-incomplete-score v7-resolutions [ solution>> ] map
  >array
  v7-drop-score v7-resolutions [ solution>> ] map
  >array ] unit-test

! A parallel fifth whose written ratio is the wolf
! fifth 40/27 fuses weakly and grades warning, where
! the just fifth grades error (parallel-score above).
: wolf-parallel-score ( -- score )
    [ a4 h , d5 h , ] voice
    [ f4 h , f4 h , ] voice
    [ d4 h , b3 h , ] voice
    [ d3 h , g3 h , ] voice satb ;

{ "warning" t }
[ wolf-parallel-score harmony-check
  [ kind>> "parallel-fifth" = ] filter first
  dup severity>> swap fusion>> 1/4 < ] unit-test

