! Turkish March (Rondo alla Turca, K. 331 iii), first phrase:
! 8 bars including the 1-beat pickup, authored in the notation
! DSL and verified against the existing verified event data in
! turkish-march.factor (rh-1 = bar-1..7 with bar-6 twice,
! lh-1 = bar-72..76 pattern; event = { start midi dur } ticks,
! 384/quarter, pickup offset 0, bar k offset 768k-384).
!
! Ornament discrepancy, explicit: the MIDI data realizes the
! grace notes before bars 6, 7 and 8 as 10-tick notes at ticks
! 746/757 of bars 5 and 6 (g5, a5). Here they are authored as
! grace notes, which the sounding projection excludes, so they
! are excluded from the comparison data below as well. A spacer
! rest after each grace pair repays the stolen 16th, so bars
! are full and cumulative onsets match the data exactly.
!
! Run from the repo root:
!   factor -roots=$PWD examples/turkish-march-notation.factor
USING: accessors arrays combinators io kernel locals make math
       math.parser music.notation music.notation.lilypond
       music.notation.model music.notation.pitches prettyprint
       sequences sets sorting ;
IN: turkish-march.notation

! --- right hand (A minor spelling: gis, dis, fis) ---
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

! --- left hand (Alberti figures; pickup bar is a quarter rest) ---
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

: piece ( -- score )
    rh 1array treble-staff
    lh 1array bass-staff 2array piano-staff 1array <score>
    a3 >>tonic "minor" >>mode { 2 4 } >>time 1/4 pickup ;

! --- comparison: model -> { onset-ticks midi dur-ticks } ---
! MIDI comes from spelling (semi, C4 = 0 = midi 60), not from
! the just-intonation ratio. Grace notes are skipped, as in
! the sounding projection.
:: event-midi-events ( event onset -- events )
    event grace-event? [ { } ] [
        event note-event? [
            onset 384 * event pitch>> semi>> 60 +
            event duration>> 4 * 384 * 3array 1array
        ] [
            event chord-event? [
                event heads>> [| head |
                    onset 384 * head pitch>> semi>> 60 +
                    event duration>> 4 * 384 * 3array
                ] map
            ] [ { } ] if
        ] if
    ] if ;

! Onsets accumulate through the whole voice: grace notes do
! not advance the clock, spacer rests repay their time, so
! absolute onsets must match the data with no per-bar drift.
:: voice-midi-events ( voice -- events )
    0 :> onset!
    voice voice-events [
        dup onset event-midi-events
        swap dup grace-event? [ drop ] [
            duration>> 4 * onset + onset!
        ] if
    ] map concat ;

: by-onset-midi ( events -- events' )
    [ [ first ] [ second ] bi 2array ] sort-by ;

! Expected data: turkish-march.factor rh-1 / lh-1 expanded to
! absolute ticks, grace realizations (dur 10) excluded.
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
        "  only in notation: " write got want diff .
        "  only in expected: " write want got diff .
    ] if ;

piece >lilypond print
"RH" rh voice-midi-events expected-rh compare
"LH" lh voice-midi-events expected-lh compare
