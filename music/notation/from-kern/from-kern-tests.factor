USING: accessors arrays assocs kernel locals math
       music.notation.from-kern music.notation.model
       sequences sorting strings tools.test ;
IN: music.notation.from-kern.tests

:: kern ( lines -- score report )
    lines "\n" join kern>notation-score/report ;

:: voices-of ( score -- voices )
    score staves>> [ dup staff-group? [ staves>> ]
                      [ 1array ] if ]
    map concat [ voices>> ] map concat ;

:: events-of ( score -- events )
    score voices-of [ bars>> [ events>> ] map concat ]
    map concat
    [ dup tuplet-group? [ events>> ] [ 1array ] if ]
    map concat ;

:: semis-of ( score -- semis )
    score events-of
    [ dup note-event? [ pitch>> semi>> 1array ]
      [ dup chord-event?
        [ heads>> [ pitch>> semi>> ] map ]
        [ drop { } ] if ] if ] map concat ;

:: mark-kinds ( score -- kinds )
    score events-of
    [ dup chord-event?
      [ [ marks>> ] [ heads>> [ marks>> ] map concat ]
        bi append ]
      [ dup tuplet-group? [ drop { } ]
        [ marks>> ] if ] if ]
    map concat [ kind>> ] map sort ;

:: report-at ( report key -- n ) key report at 0 or ;

! --- pitch spelling, octave by letter repetition, chord,
! tie (end absorbed), dynamics and hairpin from **dynam
:: basic-check ( -- a b c d e f )
    { "**kern\t**dynam"
      "*staff1\t*staff1/2"
      "*M3/4\t*"
      "4c\tpp"
      "4e 4g\t<"
      "4cc\t["
      "=1\t="
      "2c[\t."
      "4c]\tf"
      "==\t=="
      "*-\t*-" } kern :> report :> score
    score validate-score empty?
    score semis-of { 0 4 7 12 0 0 } =
    score mark-kinds
    { "cresc-end" "cresc-start" "f" "pp" "tie" } =
    report "note-heads" report-at 6 =
    report "chord-events" report-at 1 =
    score time>> { 3 4 } = ;
{ t t t t t t } [ basic-check ] unit-test

! --- accidentals: sharp, flat, explicit natural forced,
! double sharp; rest position dropped and counted
:: accidental-check ( -- a b c d )
    { "**kern"
      "*M4/4"
      "4c#"
      "4d-"
      "4en"
      "4f##"
      "=1"
      "4rff"
      "2.cc"
      "=="
      "*-" } kern :> report :> score
    score semis-of { 1 1 4 7 12 } =
    score mark-kinds { "forced-accidental" } =
    report "explicit-naturals" report-at 1 =
    report "rest-positions-dropped" report-at 1 = ;
{ t t t t } [ accidental-check ] unit-test

! --- key signature and designation set the tonic anchor,
! clef and tempo interpretation
:: key-check ( -- a b c d )
    { "**kern"
      "*staff1"
      "*clefF4"
      "*k[f#]"
      "*G:"
      "*M3/4"
      "*MM120"
      "4f#"
      "4g"
      "4b"
      "=="
      "*-" } kern :> report :> score
    score tonic>> step>> 32 =
    score staves>> first clef>> "bass" =
    score mark-kinds { "metronome" } =
    score validate-score empty? ;
{ t t t t } [ key-check ] unit-test

! --- spine split and merge become two voices on one
! staff; a second staff makes a PianoStaff group
:: split-check ( -- a b c )
    { "**kern\t**kern"
      "*staff1\t*staff2"
      "*M2/4\t*M2/4"
      "2c\t2C"
      "=1\t=1"
      "*^\t*"
      "4e\t4g\t."
      "4f\t4a\t."
      "*v\t*v\t*"
      "=2\t=2"
      "2c\t2C"
      "==\t=="
      "*-\t*-" } kern :> report :> score
    score staves>> first staff-group?
    score voices-of length 3 =
    score validate-score empty? ;
{ t t t } [ split-check ] unit-test

! --- grace note and grace chord split, invisible rest
! as spacer, 24th notes as triplet sixteenths, pickup
:: grace-check ( -- a b c d e )
    { "**kern"
      "*M9/8"
      "8c"
      "=1"
      "16qd 16qf"
      "4.e"
      "24f#"
      "24g"
      "24a"
      "4ryy"
      "4.g"
      "=="
      "*-" } kern :> report :> score
    score partial>> 1/8 =
    report "grace-notes" report-at 2 =
    report "grace-chords-split" report-at 1 =
    report "invisible-rests" report-at 1 =
    score mark-kinds { "grace" "grace" "spacer" } = ;
{ t t t t t } [ grace-check ] unit-test

! --- a whole-bar 9/8 rest splits into standard rests;
! a dashed barline merges into the surrounding bar
:: bar-check ( -- a b c )
    { "**kern"
      "*M9/8"
      "8%9r"
      "=1"
      "4.c"
      "=-"
      "4.d"
      "4.e"
      "=="
      "*-" } kern :> report :> score
    report "bars" report-at 2 =
    report "dashed-barlines-merged" report-at 1 =
    report "rests-split" report-at 1 = ;
{ t t t } [ bar-check ] unit-test

! --- ottava span, tremolo span and stem direction are
! counted; the tremolo notes themselves sound
:: span-check ( -- a b c d )
    { "**kern"
      "*M2/4"
      "*8va"
      "4cc/"
      "*X8va"
      "4c"
      "=1"
      "*tremolo"
      "32c"
      "32e"
      "32c"
      "32e"
      "*Xtremolo"
      "4.g"
      "=="
      "*-" } kern :> report :> score
    score mark-kinds { "ottava-end" "ottava-start" } =
    report "tremolo-spans-dropped" report-at 1 =
    report "stem-directions-dropped" report-at 1 =
    score validate-score empty? ;
{ t t t t } [ span-check ] unit-test

! --- a tie whose next slot has another pitch is dropped
! and counted; unknown interpretations and reference
! records are counted, the header reaches the score
:: drop-check ( -- a b c d e )
    { "!!!COM: A. Composer"
      "!!!OTL: A Title"
      "!!!ENC: someone"
      "**kern"
      "*M2/4"
      "*ZZunknown"
      "4c["
      "4d]"
      "=="
      "*-" } kern :> report :> score
    score title>> "A Title" =
    score composer>> "A. Composer" =
    report "tie-marks-dropped" report-at 2 =
    report "unknown-interpretations" report-at 1 =
    score validate-score empty? ;
{ t t t t t } [ drop-check ] unit-test
