USING: accessors arrays kernel locals make math
       music.notation
       music.notation.model music.notation.nonchord
       music.notation.pitches sequences tools.test ;
IN: music.notation.nonchord.tests

! Motion classification, all eight kinds. Pitches are
! read as approach, decoration, departure.

! PT: step through, same direction; accented PT exists.
{ "PT" } [ e5 d5 c5 f classify-nonchord ] unit-test
{ "PT" } [ c5 d5 e5 t classify-nonchord ] unit-test
! Chromatic passing tone F F# G.
{ "PT" } [ f4 fis4 g4 f classify-nonchord ] unit-test

! NT: step out and back.
{ "NT" } [ e5 d5 e5 f classify-nonchord ] unit-test
{ "NT" } [ c5 d5 c5 f classify-nonchord ] unit-test

! APP: leap in, step out; unaccented is the incomplete
! neighbour shape, same label, accented? separates.
{ "APP" } [ g5 e5 d5 t classify-nonchord ] unit-test
{ "APP" } [ g5 e5 d5 f classify-nonchord ] unit-test
! Unresolved accented APP: leap in, no departure.
{ "APP" } [ g5 e5 f t classify-nonchord ] unit-test
{ f } [ g5 e5 f f classify-nonchord ] unit-test

! ESC: step in, leap out against the step.
{ "ESC" } [ e5 d5 g5 f classify-nonchord ] unit-test
! Step in, leap out the same way is no decoration.
{ f } [ c5 d5 g5 f classify-nonchord ] unit-test

! SUS: prepared, resolves down by step. RET: up.
{ "SUS" } [ f5 f5 e5 t classify-nonchord ] unit-test
{ "RET" } [ d5 d5 e5 t classify-nonchord ] unit-test
! Unresolved accented SUS: prepared, leaps away.
{ "SUS" } [ f5 f5 c5 t classify-nonchord ] unit-test
{ "SUS" } [ f5 f5 f t classify-nonchord ] unit-test

! ANT: arrives early, stays. PED: stays throughout.
{ "ANT" } [ d5 e5 e5 f classify-nonchord ] unit-test
{ "PED" } [ c3 c3 c3 t classify-nonchord ] unit-test
{ "PED" } [ c3 c3 g2 f classify-nonchord ] unit-test

! No approach, or leap in and leap out: unclassified.
{ f } [ f d5 c5 t classify-nonchord ] unit-test
{ f } [ g5 e5 c5 f classify-nonchord ] unit-test

! Accent: on a beat of the signature, not subdivision.
{ t f t f } [ 0 { 4 4 } accented-beat?
              1/2 { 4 4 } accented-beat?
              1 { 3 4 } accented-beat?
              1/4 { 6 8 } accented-beat? ] unit-test
{ t } [ 1/2 { 6 8 } accented-beat? ] unit-test

! Kind names.
{ "経過音" "掛留音" 8 } [ "PT" nonchord-kind-ja
    "SUS" nonchord-kind-ja nonchord-kinds length ]
unit-test

! Score level: a passing D over a C chord, classified
! from the voice's own neighbours, resolution ratio
! exact (D 9/8 to C 1 under the default tonic).
:: passing-score ( -- score )
    [ e5 h , d5 q , c5 q , ] voice 1array treble-staff
    [ c3 w , ] voice 1array bass-staff
    2array piano-staff 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;

{ { "PT" } } [ passing-score
    [ drop c4 e4 g4 3array ] score-decorations
    [ kind>> ] map ] unit-test

{ 9/10 } [ passing-score [ drop c4 e4 g4 3array ]
    score-decorations first resolution-ratio>> ]
unit-test

! A held F becoming non-chord when the stated harmony
! moves to C: reported once, at the harmony change,
! as a suspension resolving to E.
:: suspension-score ( -- score )
    [ f4 h tie , f4 q , e4 q , ] voice
    1array treble-staff
    [ f3 h , c3 h , ] voice 1array bass-staff
    2array piano-staff 1array <score> c4 >>tonic
    "major" >>mode { 4 4 } >>time ;

{ { { "SUS" 2 } } } [ suspension-score
    [ 2 < [ f4 a4 c5 3array ] [ c4 e4 g4 3array ] if ]
    score-decorations
    [ dup kind>> swap beat>> 2array ] map ] unit-test

! Decorates?: endpoints must be chord tones; an
! unresolved suspension earns no decoration credit.
:: tone-of ( prev pitch next accented? -- tone )
    prev pitch next accented? classify-nonchord
    accented? 0 1 0 0 1 pitch prev next
    next [ next ratio>> pitch ratio>> / ] [ f ] if
    nonchord-tone boa ;

{ t f t f } [
    e5 d5 c5 f tone-of c4 e4 g4 3array nonchord-decorates?
    e5 d5 c5 f tone-of g3 b3 d4 3array nonchord-decorates?
    f5 f5 e5 t tone-of c4 e4 g4 3array nonchord-decorates?
    f5 f5 c5 t tone-of c4 e4 g4 3array nonchord-decorates?
] unit-test

! Summary names pitch, kind, accent and ratio.
{ t } [ e5 d5 c5 f tone-of nonchord-tone-summary
    "経過音 PT" swap subseq? ] unit-test
