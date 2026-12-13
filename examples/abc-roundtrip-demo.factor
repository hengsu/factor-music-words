! ABC round-trip verification.
!
! 1. Turkish March first phrase (authoring copied from
!    turkish-march-notation.factor, which verifies the model
!    against the verified event data): score -> ABC ->
!    music.abc importer -> events, compared per voice
!    against the known 46 + 46 right/left-hand events.
!    Grace notes are skipped by the importer and spacer
!    rests advance its clock, so onsets must match exactly.
!    Documented losses: the exact just-intonation ratios,
!    the pickup declaration and the piano staff grouping do
!    not survive ABC; pitches, durations and bars do.
! 2. A synthetic score with pickup, two voices, chord, tie
!    across the barline, triplet and repeat-volta. Unlike
!    the MusicXML importer, the ABC importer expands the
!    repeat, so the expected events are the sounding order
!    (body, ending 1, body, ending 2); ties merge.
!
! Run from the repo root:
!   factor -roots=$PWD examples/abc-roundtrip-demo.factor
USING: accessors arrays assocs io kernel locals make math
       math.parser music.abc music.notation music.notation.abc
       music.notation.model music.notation.pitches prettyprint
       sequences sets sorting ;
IN: abc-roundtrip-demo

! --- Turkish March, first phrase (see turkish-march-notation) ---
: rh ( -- voice )
    [ b4 s , a4 , gis4 , a4 , barline ,
      c5 , r e. , d5 s , c5 , b4 , c5 , barline ,
      e5 , r e. , f5 s , e5 , dis5 , e5 , barline ,
      b5 , a5 , gis5 , a5 , b5 , a5 , gis5 , a5 , barline ,
      c6 q , a5 s , r , c6 , g5 grace , a5 grace , spacer , barline ,
      b5 , r , [ fis5 , a5 , ] cmn-raw chord , r ,
      [ e5 , g5 , ] cmn-raw chord , r ,
      [ fis5 , a5 , ] cmn-raw chord , g5 grace , a5 grace , spacer ,
      barline ,
      b5 , r , [ fis5 , a5 , ] cmn-raw chord , r ,
      [ e5 , g5 , ] cmn-raw chord , r ,
      [ fis5 , a5 , ] cmn-raw chord , g5 grace , a5 grace , spacer ,
      barline ,
      b5 , r , [ fis5 , a5 , ] cmn-raw chord , r ,
      [ e5 , g5 , ] cmn-raw chord , r ,
      [ dis5 , fis5 , ] cmn-raw chord , r , ] voice ;

: lh ( -- voice )
    [ r q , barline ,
      a3 e , [ c4 , e4 , ] cmn-raw chord s , r ,
      [ c4 , e4 , ] cmn-raw chord , r ,
      [ c4 , e4 , ] cmn-raw chord , r , barline ,
      a3 e , [ c4 , e4 , ] cmn-raw chord s , r ,
      [ c4 , e4 , ] cmn-raw chord , r ,
      [ c4 , e4 , ] cmn-raw chord , r , barline ,
      a3 s , r , [ c4 , e4 , ] cmn-raw chord , r ,
      a3 , r , [ c4 , e4 , ] cmn-raw chord , r , barline ,
      a3 e , [ c4 , e4 , ] cmn-raw chord s , r ,
      [ c4 , e4 , ] cmn-raw chord , r ,
      [ c4 , e4 , ] cmn-raw chord , r , barline ,
      e3 s , r , [ b3 , e4 , ] cmn-raw chord , r ,
      [ b3 , e4 , ] cmn-raw chord , r ,
      [ b3 , e4 , ] cmn-raw chord , r , barline ,
      e3 s , r , [ b3 , e4 , ] cmn-raw chord , r ,
      [ b3 , e4 , ] cmn-raw chord , r ,
      [ b3 , e4 , ] cmn-raw chord , r , barline ,
      e3 s , r , [ b3 , e4 , ] cmn-raw chord , r ,
      b2 , r , b3 , r , ] voice ;

: turkish ( -- score )
    rh 1array treble-staff
    lh 1array bass-staff 2array piano-staff 1array <score>
    a3 >>tonic "minor" >>mode { 2 4 } >>time 1/4 pickup ;

: expected-rh ( -- events )
    { { 0 71 96 } { 96 69 96 } { 192 68 96 } { 288 69 96 }
      { 384 72 96 } { 768 74 96 } { 864 72 96 } { 960 71 96 }
      { 1056 72 96 } { 1152 76 96 } { 1536 77 96 } { 1632 76 96 }
      { 1728 75 96 } { 1824 76 96 } { 1920 83 96 } { 2016 81 96 }
      { 2112 80 96 } { 2208 81 96 } { 2304 83 96 } { 2400 81 96 }
      { 2496 80 96 } { 2592 81 96 } { 2688 84 384 } { 3072 81 96 }
      { 3264 84 96 } { 3456 83 96 } { 3648 78 96 } { 3648 81 96 }
      { 3840 76 96 } { 3840 79 96 } { 4032 78 96 } { 4032 81 96 }
      { 4224 83 96 } { 4416 78 96 } { 4416 81 96 } { 4608 76 96 }
      { 4608 79 96 } { 4800 78 96 } { 4800 81 96 } { 4992 83 96 }
      { 5184 78 96 } { 5184 81 96 } { 5376 76 96 } { 5376 79 96 }
      { 5568 75 96 } { 5568 78 96 } } ;

: expected-lh ( -- events )
    { { 384 57 192 } { 576 60 96 } { 576 64 96 } { 768 60 96 }
      { 768 64 96 } { 960 60 96 } { 960 64 96 } { 1152 57 192 }
      { 1344 60 96 } { 1344 64 96 } { 1536 60 96 } { 1536 64 96 }
      { 1728 60 96 } { 1728 64 96 } { 1920 57 96 } { 2112 60 96 }
      { 2112 64 96 } { 2304 57 96 } { 2496 60 96 } { 2496 64 96 }
      { 2688 57 192 } { 2880 60 96 } { 2880 64 96 } { 3072 60 96 }
      { 3072 64 96 } { 3264 60 96 } { 3264 64 96 } { 3456 52 96 }
      { 3648 59 96 } { 3648 64 96 } { 3840 59 96 } { 3840 64 96 }
      { 4032 59 96 } { 4032 64 96 } { 4224 52 96 } { 4416 59 96 }
      { 4416 64 96 } { 4608 59 96 } { 4608 64 96 } { 4800 59 96 }
      { 4800 64 96 } { 4992 52 96 } { 5184 59 96 } { 5184 64 96 }
      { 5376 47 96 } { 5568 59 96 } } ;

! --- synthetic: pickup, two voices, chord, tie, triplet, volta ---
: synthetic ( -- score )
    [ c4 q tie , barline ,
      c4 q , [ e4 , g4 , ] cmn-raw chord q , barline ,
      [ c5 e , d5 e , e5 e , ] cmn-raw triplet , g4 q , barline ,
      [ a4 q , b4 q , ] [ c5 h , ] [ d5 h , ] repeat-volta , ]
    voice
    [ e3 q , barline , g3 h , barline , g3 h , barline ,
      a3 h , barline , e3 h , barline , f3 h , ] voice
    2array treble-staff 1array <score>
    { 2 4 } >>time 1/4 pickup ;

! Importer view, absolute ticks: tie merged (c4 = 768),
! triplet eighths 128 each, repeat expanded to body +
! ending 1 + body + ending 2. Voice 2 bars align with the
! written bars; voice 1's repeat bars are body, ending 1,
! body, ending 2 after the pickup and three written bars.
: expected-synthetic-1 ( -- events )
    { { 0 60 768 } { 768 64 384 } { 768 67 384 }
      { 1152 72 128 } { 1280 74 128 } { 1408 76 128 }
      { 1536 67 384 } { 1920 69 384 } { 2304 71 384 }
      { 2688 72 768 } { 3456 69 384 } { 3840 71 384 }
      { 4224 74 768 } } ;

: expected-synthetic-2 ( -- events )
    { { 0 52 384 } { 384 55 768 } { 1152 55 768 }
      { 1920 57 768 } { 2688 52 768 } { 3456 53 768 } } ;

: by-onset-midi ( events -- events' )
    [ [ first ] [ second ] bi 2array ] sort-by ;

:: compare ( name actual expected -- )
    actual by-onset-midi :> got
    expected by-onset-midi :> want
    got want = [
        name write ": MATCH (" write got length number>string write
        " events)" print
    ] [
        name write ": MISMATCH got " write
        got length number>string write " want " write
        want length number>string print
        "  only in round-trip: " write got want diff .
        "  only in expected: " write want got diff .
    ] if ;

! Absolute onsets: importer bars are bar-relative, so offset
! each bar by the cumulative known measure lengths (rests are
! invisible to the importer, so lengths come from the score).
:: absolute-events ( bars lengths -- events )
    0 :> offset!
    bars lengths zip [| pair |
        pair first [| ev |
            ev first offset + ev second ev third 3array
        ] map
        offset pair second + offset!
    ] map concat ;

:: run ( -- )
    "Turkish March ABC:" print
turkish >abc print
turkish >abc abc>score :> voices
"RH" voices first { 384 768 768 768 768 768 768 768 }
absolute-events expected-rh compare
"LH" voices second { 384 768 768 768 768 768 768 768 }
absolute-events expected-lh compare

synthetic >abc abc>score :> synthetic-voices
"Synthetic voice 1" synthetic-voices first
{ 384 768 768 768 768 768 768 } absolute-events
expected-synthetic-1 compare
"Synthetic voice 2" synthetic-voices second
{ 384 768 768 768 768 768 } absolute-events
expected-synthetic-2 compare
    ;

run
