USING: accessors arrays continuations eval kernel locals
       make math
       music.notation music.notation.accompaniment
       music.notation.emit music.notation.forms
       music.notation.model music.notation.musicxml
       music.notation.from-musicxml music.notation.pitches
       music.notation.sounding music.notation.tuning
       sequences sequences.generalizations tools.test
       vocabs words ;
IN: music.notation.accompaniment.tests

! F major I-IV-vi-V7, one 3/4 bar each, authored under an
! F tonic in the septimal table (the night piece's world).
: skeleton ( -- seq )
    [ f2 major-chord 3 chord-beats ,
      bes2 major-chord 3 chord-beats ,
      d3 minor-chord 3 chord-beats ,
      c3 dominant7-chord 3 chord-beats , ] progression ;

: opts ( -- options )
    <accompaniment-options> { 3 4 } accompaniment-meter ;

:: in-f-septimal ( quot: ( -- result ) -- result )
    f3 [ septimal-tuning quot with-tuning ] with-tonic ; inline

: ratios ( voice -- seq ) >sounding [ second ] map ;
: onsets ( voice -- seq ) >sounding [ first ] map ;

! every texture fills 4 bars of 3/4, 12 beats total
{ { { 4 12 } { 4 12 } { 4 12 } { 4 12 } { 4 12 } } }
[ [ [ skeleton opts oom-pah-voice ,
      skeleton opts alberti-voice ,
      skeleton opts block-chord-voice ,
      skeleton opts walking-bass-voice ,
      skeleton opts countermelody-voice , ] { } make
    [ dup bars>> length swap voice-total-beats
      2array ] map ] in-f-septimal ] unit-test

! oom-pah: bass root on beat 1 (f2 = 1/3 under f3 tonic),
! then upper-tone stabs a c; 1 + 4 eighths per bar, the
! stabs two pitches each: 9 sounding events per triad bar
{ { { 0 1/3 1 } } }
[ [ skeleton opts oom-pah-voice >sounding first
    1array ] in-f-septimal ] unit-test

{ 40 }
[ [ skeleton opts oom-pah-voice >sounding length ]
  in-f-septimal ] unit-test

! alberti / arpeggios / ostinato / countermelody: six
! eighth steps per bar, 24 notes; walking bass quarters, 12
{ { 24 24 24 24 24 12 } }
[ [ [ skeleton opts alberti-voice >sounding length ,
      skeleton opts arpeggio-up-voice >sounding length ,
      skeleton opts arpeggio-down-voice >sounding length ,
      skeleton opts arpeggio-up-down-voice >sounding length ,
      skeleton opts countermelody-voice >sounding length ,
      skeleton opts walking-bass-voice >sounding length , ]
    { } make ] in-f-septimal ] unit-test

! alberti pattern over the F triad: f c a c f c (ratios
! under f3 tonic: f2 1/3, a2 5/12, c3 1/2)
{ { 1/3 1/2 5/12 1/2 1/3 1/2 } }
[ [ skeleton opts alberti-voice ratios 6 head ]
  in-f-septimal ] unit-test

! arpeggio up climbs through the octave: f a c f' a' c'
{ { 1/3 5/12 1/2 2/3 5/6 1 } }
[ [ skeleton opts arpeggio-up-voice ratios 6 head ]
  in-f-septimal ] unit-test

! arpeggio down starts at the top: c a f c, a, f,
{ { 1/2 5/12 1/3 1/4 5/24 1/6 } }
[ [ skeleton opts arpeggio-down-voice ratios 6 head ]
  in-f-septimal ] unit-test

! block chords: six eighth chords per bar; first chord is
! the F triad in root position
{ { 1/3 5/12 1/2 } }
[ [ skeleton opts block-chord-voice ratios 3 head ]
  in-f-septimal ] unit-test

! voice leading: the Bb chord after F keeps the common
! tone f3 in place; root position bes2 d3 f3 is the
! minimal-movement rotation here (ratios 4/9, 5/9, 2/3).
{ { 4/9 5/9 2/3 } }
[ [ skeleton opts block-chord-voice >sounding
    [ first 3 >= ] filter [ second ] map 3 head ]
  in-f-septimal ] unit-test

! walking bass: root, fifth, third, then approach below
! the next root. Bar 1: f2 c3 a2, approach to bes2 is a2
! spelled a natural below (ratio 5/12); bar 4 (last)
! ends on the fifth g2.
{ 1/3 }
[ [ skeleton opts walking-bass-voice ratios first ]
  in-f-septimal ] unit-test

{ 5/12 }
[ [ skeleton opts walking-bass-voice ratios
    2 swap nth ] in-f-septimal ] unit-test

! pedal: one held f2 per segment, four notes
{ { 4 1/3 } }
[ [ skeleton f2 opts pedal-voice
    dup >sounding length swap ratios first 2array ]
  in-f-septimal ] unit-test

! septimal dominant seventh on the tonic closes 4:5:6:7
{ { 1 5/4 3/2 7/4 } }
[ c4 [ septimal-tuning
       [ c4 dominant7-chord chord-tones
         [ ratio>> ] map ] with-tuning ] with-tonic ]
unit-test

! the same chord on the dominant degree under an F anchor
! does not close: the fifth sits a syntonic comma low
! (40/27 against 3/2) and the seventh is 16/9, not 7/4
{ { 1 5/4 40/27 16/9 } }
[ [ c4 dominant7-chord chord-tones [ ratio>> ] map ]
  in-f-septimal ] unit-test

! anchored? re-anchors at the root and closes it, at the
! price of comma-shifted common tones between chords
{ { 1/2 5/8 3/4 7/8 } }
[ [ [ c3 dominant7-chord 3 chord-beats , ] progression
    opts t accompaniment-anchored block-chord-voice
    ratios 4 head ] in-f-septimal ] unit-test

! qualities spell the expected degrees: diminished7 on c
! is c ees ges beses; sus4 on f is f bes c
{ { 28 30 32 34 } }
[ c4 diminished7-chord chord-tones [ step>> ] map ]
unit-test

{ { 31 34 35 } }
[ f4 sus4-chord chord-tones [ step>> ] map ] unit-test

! explicit chord tones are used as given
{ { 1 5/4 3/2 } }
[ [ c4 , e4 , g4 , ] cmn-raw 4 explicit-chord
  chord-tones [ ratio>> ] map ] unit-test

! register shifts octaves; unit quarters halve the steps;
! dynamic lands on the first event
{ 2/3 }
[ [ skeleton opts 1 accompaniment-register
    alberti-voice ratios first ] in-f-septimal ] unit-test

{ 12 }
[ [ skeleton opts 1/4 accompaniment-unit
    alberti-voice >sounding length ] in-f-septimal ]
unit-test

{ "pp" }
[ [ skeleton opts "pp" accompaniment-dynamic
    oom-pah-voice bars>> first events>> first
    marks>> first kind>> ] in-f-septimal ] unit-test

! open voicing drops the second-highest tone an octave:
! F triad f a c becomes a, f c
{ { 5/24 1/3 1/2 } }
[ [ skeleton opts "open" accompaniment-voicing
    block-chord-voice ratios 3 head ] in-f-septimal ]
unit-test

! countermelody against a rising melody answers with a
! non-rising line over the first segment
:: counter-check ( -- ? )
    [ a4 q , c5 , e5 , barline ,
      d5 q , c5 , bes4 , barline ,
      a4 q , bes4 , c5 , barline ,
      bes4 q , a4 , g4 , ] voice :> melody
    skeleton opts melody accompaniment-melody
    countermelody-voice ratios :> line
    line 6 head last line first <= ;

{ t } [ [ counter-check ] in-f-septimal ] unit-test

! a skeleton crossing barlines tie-splits: one 5-beat
! chord in 3/4 bars as 3 + 2, still 5 beats
{ { 2 5 } }
[ [ [ f2 major-chord 5 chord-beats , ] progression
    f2 opts pedal-voice
    dup bars>> length swap voice-total-beats 2array ]
  in-f-septimal ] unit-test

! errors: empty skeleton, unknown texture, bad quality,
! non-positive beats
{ t t t t }
[ [ [ { } opts oom-pah-voice ] [ drop t ] recover
    [ skeleton "stride" opts accompaniment-voice ]
    [ drop t ] recover
    [ f2 "quartal" <harmony-chord> ] [ drop t ] recover
    [ f2 major-chord 0 chord-beats ] [ drop t ] recover ]
  in-f-septimal ] unit-test

! the generated voice round-trips: emit re-executes to
! the same sounding, MusicXML re-imports to the same
:: roundtrip-score ( -- score )
    skeleton opts oom-pah-voice 1array bass-staff
    1array <score> f3 >>tonic "septimal" >>tuning-name
    { 3 4 } >>time ;

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word execute( -- score ) ;

{ t }
[ [ roundtrip-score >sounding
    roundtrip-score score>factor-program
    run-emitted >sounding = ] in-f-septimal ]
unit-test

{ t }
[ [ roundtrip-score >sounding
    roundtrip-score >musicxml musicxml>notation-score
    >sounding = ] in-f-septimal ] unit-test

! validation is clean on a generated score
{ 0 }
[ [ roundtrip-score validate-score
    [ severity>> "error" = ] count ] in-f-septimal ]
unit-test

! special qualities spell from the bass tone: german
! sixth on A-flat is A-flat C E-flat F-sharp (steps and
! semis), the augmented sixth above the bass exactly
! 225/128 in the triadic table, where dominant7 on the
! same root would spell G-flat and 16/9
:: german-tones ( -- steps semis ratio )
    aes2 german-sixth-chord chord-tones :> tones
    tones [ step>> ] map tones [ semi>> ] map
    tones last ratio>> tones first ratio>> / ;

{ { 19 21 23 24 } { -16 -12 -9 -6 } 225/128 }
[ german-tones ] unit-test

{ { 19 21 24 } }
[ aes2 italian-sixth-chord chord-tones [ step>> ] map ]
unit-test

{ { 19 21 22 24 } }
[ aes2 french-sixth-chord chord-tones [ step>> ] map ]
unit-test

! common-tone diminished seventh on C is C E-flat
! G-flat A: the 6 above the root, not B-double-flat
{ { 28 30 32 33 } }
[ c4 common-tone-diminished7-chord chord-tones
  [ step>> ] map ] unit-test

{ t }
[ "german-sixth" chord-qualities member?
  "common-tone-augmented-sixth" chord-qualities member?
  and ] unit-test

! doubling penalty: root position free, first inversion
! a tie-breaking fraction, doubled chordal seventh dear
{ 0 1/2 10 }
[ c4 [ c4 , e4 , g4 , ] cmn-raw voicing-doubling-penalty
  c4 [ e4 , g4 , c5 , ] cmn-raw voicing-doubling-penalty
  g2 [ f4 , b4 , f5 , ] cmn-raw voicing-doubling-penalty ]
unit-test

! --- two-hand accompaniment ---

! every two-hand texture: both hands fill 4 bars of 3/4,
! 12 beats each, and the hands never cross (the lowest
! right-hand ratio stays above the highest left-hand one)
:: hands-shape ( texture -- shape )
    skeleton texture opts accompaniment-hands :> hands
    hands first bars>> length
    hands first voice-total-beats
    hands second bars>> length
    hands second voice-total-beats
    hands first ratios infimum
    hands second ratios supremum > 5 narray ;

{ { { 4 12 4 12 t } { 4 12 4 12 t } { 4 12 4 12 t }
    { 4 12 4 12 t } { 4 12 4 12 t } { 4 12 4 12 t } } }
[ [ two-hand-textures [ hands-shape ] map ]
  in-f-septimal ] unit-test

:: oom-pah-hands-shape ( -- shape )
    skeleton opts oom-pah-hands :> hands
    hands second >sounding length
    hands second ratios first
    hands first >sounding length 3array ;

! oom-pah hands: left hand one root per bar (4 notes,
! first f2 = 1/3), right hand stabs after beat 1:
! 4 eighths of upper tones per bar, 36 sounding events
{ { 4 1/3 36 } }
[ [ oom-pah-hands-shape ] in-f-septimal ] unit-test

:: alberti-arpeggio-shape ( -- shape )
    skeleton opts alberti-hands :> alberti
    skeleton opts arpeggio-hands :> arpeggio
    alberti first >sounding length
    alberti second >sounding length
    arpeggio first >sounding length
    arpeggio second >sounding length 4array ;

! alberti hands: held root under six eighths per bar;
! arpeggio hands: root then fifth in the left hand
{ { 24 4 24 8 } }
[ [ alberti-arpeggio-shape ] in-f-septimal ] unit-test

:: walking-hands-shape ( -- shape )
    skeleton opts walking-hands :> hands
    hands second >sounding length
    hands first >sounding length 2array ;

! walking hands: the left hand is the one-voice walking
! bass unchanged; the right hand stabs only on beat 2 of
! each 3/4 bar (upper tones 2+2+2+3 = 9 events)
{ { 12 9 } }
[ [ walking-hands-shape ] in-f-septimal ] unit-test

{ t }
[ [ skeleton opts walking-hands second >sounding
    skeleton opts walking-bass-voice >sounding = ]
  in-f-septimal ] unit-test

:: stride-hands-shape ( -- shape )
    skeleton opts stride-hands :> hands
    hands second >sounding length
    hands second ratios first
    hands second ratios second 3array ;

! stride hands: left hand root and fifth on beats 1 and
! 3 (8 notes), right hand stabs on beat 2; the first
! left-hand notes are f2 then c3 (1/3, 1/2)
{ { 8 1/3 1/2 } }
[ [ stride-hands-shape ] in-f-septimal ] unit-test

:: block-hands-shape ( -- shape )
    skeleton opts block-chord-hands :> hands
    hands first >sounding length
    hands second >sounding length 2array ;

! block-chord hands: held root, full voicings in the
! right hand (6 steps of 3, 3, 3 and 4 tones = 78)
{ { 78 4 } }
[ [ block-hands-shape ] in-f-septimal ] unit-test

! the right hand sits strictly above the left even when
! the skeleton roots span widely: here the shift is two
! octaves, so the lowest right-hand tone is f4 (4/3
! against the f3 tonic) in the alberti figure
{ 4/3 }
[ [ skeleton opts alberti-hands first ratios infimum ]
  in-f-septimal ] unit-test

:: narrow-hands-check ( -- ? )
    [ c3 major-chord 4 chord-beats ,
      g2 major-chord 4 chord-beats , ] progression
    <accompaniment-options> alberti-hands :> hands
    hands first ratios infimum 1 >=
    hands first ratios infimum
    hands second ratios supremum > and ;

! a narrow skeleton needs only one octave: roots around
! c3, right hand from c4 up
{ t }
[ [ narrow-hands-check ] in-f-septimal ] unit-test

! grand staff: one piano-staff group of two staves,
! treble over bass, meter from the options, and the
! score validates clean
:: grand-check ( -- shape )
    skeleton "stride" opts accompaniment-grand-staff
    :> score
    score staves>> length
    score staves>> first staves>> length
    score staves>> first staves>> first clef>>
    score staves>> first staves>> second clef>>
    score time>>
    score validate-score [ severity>> "error" = ] count
    6 narray ;

{ { 1 2 "treble" "bass" { 3 4 } 0 } }
[ [ grand-check ] in-f-septimal ] unit-test

! dynamic lands on the right hand's first event; an
! unknown two-hand texture throws
{ "pp" t }
[ [ skeleton opts "pp" accompaniment-dynamic
    oom-pah-hands first bars>> first events>>
    [ rest-event? not ] find nip marks>> first kind>>
    [ skeleton "ragtime" opts accompaniment-hands ]
    [ drop t ] recover ] in-f-septimal ] unit-test
