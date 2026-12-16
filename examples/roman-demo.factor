! Roman-numeral analysis demo (music.notation.roman):
! progression round trips, the night piece read in one
! key and with its D-minor middle section stated, the
! BWV 244 chorale read in D minor (its score tonic is
! the relative major F, for tuning reasons), and a
! generated I-V-vi-IV accompaniment read back.
!
! Run from the repo root:
!   factor -roots=$PWD examples/roman-demo.factor
USING: accessors arrays assocs io kernel locals make
       music.notation music.notation.accompaniment
       music.notation.harmony music.notation.model
       music.notation.pitches music.notation.roman
       music.notation.tuning parser sequences vocabs
       words ;
IN: roman-demo

<< "examples/night-piece.factor" run-file >>
<< "examples/bach-chorale-notation.factor" run-file >>

:: round-trip. ( string tonic mode -- )
    string " -> " append
    string tonic mode roman>skeleton tonic mode
    skeleton>roman-labels " " join append print ;

:: generated-score ( -- score )
    f4 [ septimal-tuning [
        "I V vi IV" f3 "major" roman>skeleton
        <accompaniment-options> { 4 4 } accompaniment-meter
        block-chord-voice 1array bass-staff 1array <score>
        f4 >>tonic "major" >>mode { 4 4 } >>time
    ] with-tuning ] with-tonic ;

:: main ( -- )
    "round trips:" print
    "I ii iii IV V vi vii° I" c4 "major" round-trip.
    "i ii° III iv V VI vii° i" a3 "minor" round-trip.
    "N6 V i" a3 "minor" round-trip.
    "V/V V I" c4 "major" round-trip.
    "ii7 V7 I" c4 "major" round-trip.
    "piece" "night-piece" lookup-word
    execute( -- score ) :> night
    "night piece, one key (F major):" print
    night roman-analysis roman>progression print
    night roman-analysis roman-cadences
    [ message>> print ] each
    "night piece, D minor bars 9-16 stated:" print
    night [ 9 d4 "minor" key-signature boa 2array ,
            17 f4 "major" key-signature boa 2array , ]
    { } make >hashtable roman-analysis/keys :> chords
    chords roman>progression print
    chords roman-cadences [ message>> print ] each
    "BWV 244 chorale in D minor:" print
    "piece" "bach-chorale.notation" lookup-word
    execute( -- score ) d4 "minor" roman-analysis/in-key
    :> chorale
    chorale roman>progression print
    chorale roman-cadences [ message>> print ] each
    "generated I-V-vi-IV accompaniment:" print
    generated-score :> generated
    generated roman-analysis roman>progression print
    generated validate-score
    [ severity>> "error" = ] count
    "validate errors: " swap number>string append print
    generated harmony-check harmony-verdict print ;
MAIN: main
