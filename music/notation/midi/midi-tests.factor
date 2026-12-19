USING: accessors arrays combinators generalizations kernel locals
       math math.order
       music.notation music.notation.midi music.notation.model
       music.notation.pitches music.notation.tuning
       sequences sets sorting tools.test vectors ;
IN: music.notation.midi.tests

! VLQ encoding
{ B{ 0 } } [ 0 >vlq ] unit-test
{ B{ 127 } } [ 127 >vlq ] unit-test
{ B{ 129 0 } } [ 128 >vlq ] unit-test
{ B{ 192 0 } } [ 8192 >vlq ] unit-test
{ B{ 255 255 255 127 } } [ 268435455 >vlq ] unit-test

! bend center and clamping
{ 8192 } [ 0 cents>bend ] unit-test
{ 16383 } [ 200 cents>bend ] unit-test
{ 0 } [ -200 cents>bend ] unit-test

! ratio to nearest note + bend, C4 exact: 5/4 is E -13.69
! cents, 3/2 is G +1.96 cents, 7/4 is Bb -31.17 cents
{ { 60 8192 } } [ 1 ratio>note-bend 2array ] unit-test
{ { 64 7631 } } [ 5/4 ratio>note-bend 2array ] unit-test
{ { 67 8272 } } [ 3/2 ratio>note-bend 2array ] unit-test
{ { 70 6915 } } [ 7/4 ratio>note-bend 2array ] unit-test

! helper: channels of note-on status bytes. Data bytes, VLQ
! deltas in these examples, and other status bytes all stay
! outside 144..159, so a raw scan is exact here.
: note-on? ( byte -- ? )
    dup 144 >= swap 159 <= and ;

: note-on-channels ( bytes -- channels )
    [ note-on? ] filter [ 144 - ] map >array ;

: one-voice-score ( voice -- score )
    1array treble-staff 1array <score> ;

! header: MThd, length 6, format 1, 2 tracks, 960 ppq
{ B{ 77 84 104 100 0 0 0 6 0 1 0 2 3 192 } }
[ [ c4 q , ] voice one-voice-score >midi-bytes
  0 14 rot subseq ] unit-test

! simultaneous chord tones need different bends, hence
! different channels, never the drum channel 9
{ 3 } [ [ [ c4 , e4 , g4 , ] cmn-raw chord q , ] voice
        one-voice-score >midi-bytes note-on-channels
        members length ] unit-test
{ f } [ [ [ c4 , e4 , g4 , ] cmn-raw chord q , ] voice
        one-voice-score >midi-bytes note-on-channels
        9 swap member? ] unit-test

! sequential rearticulation of the same pitch takes a second
! channel: the note-off and note-on share a tick, and tracks
! merge with no order guarantee between them
{ { 0 1 } } [ [ c4 q , c4 , ] voice one-voice-score
               >midi-bytes note-on-channels ] unit-test

! overlapping same note number at a comma's distance (two
! voices) must not share a channel
{ 2 } [ [ c4 h , ] voice [ c4 comma-up h , ] voice 2array
        treble-staff 1array <score> >midi-bytes
        note-on-channels members length ] unit-test

! repeats expand through the sounding projection:
! body+ending1, body+ending2
{ 4 } [ [ [ c4 q , ] [ d4 q , ] [ e4 q , ] repeat-volta , ]
        voice one-voice-score
        >midi-bytes note-on-channels length ] unit-test

! grace notes are excluded
{ 1 } [ [ d4 e grace , c4 q , ] voice one-voice-score
        >midi-bytes note-on-channels length ] unit-test

: contains-bytes? ( bytes fragment -- ? ) swap subseq? ;

! key signature meta events: initial A minor (0, minor) at
! tick 0, A major (3, major) after one quarter (960 ticks,
! VLQ 135 64) in the conductor track
{ t t }
[ [ a4 q , barline , a3 "major" key-change , cis5 h , ] voice
  one-voice-score a3 >>tonic "minor" >>mode >midi-bytes
  dup B{ 255 89 2 0 1 } contains-bytes?
  swap B{ 135 64 255 89 2 3 0 } contains-bytes? ]
unit-test

! --- SMF decoding for performance assertions ---
! Events as { track tick status data1 data2 } (data2 f for
! one-data-byte messages); meta and sysex are skipped. The
! writer always emits a status byte, so no running status.

:: u16-at ( bytes pos -- n )
    pos bytes nth 256 * pos 1 + bytes nth + ;

:: u32-at ( bytes pos -- n )
    bytes pos u16-at 65536 * bytes pos 2 + u16-at + ;

:: read-vlq ( bytes pos -- value pos' )
    0 :> value! pos :> p!
    [ p bytes nth 128 >= ] [
        value 128 * p bytes nth 128 - + value!
        p 1 + p!
    ] while
    value 128 * p bytes nth + p 1 + ;

:: parse-track ( bytes start length track -- events )
    start :> pos! start length + :> end
    0 :> tick! V{ } clone :> events
    [ pos end < ] [
        bytes pos read-vlq :> next :> delta
        tick delta + tick! next pos!
        pos bytes nth :> status
        pos 1 + pos!
        status 255 = status 240 = or status 247 = or [
            status 255 = [ pos 1 + pos! ] when
            bytes pos read-vlq :> data :> meta-length
            data meta-length + pos!
        ] [
            pos bytes nth :> data1
            status -4 shift 12 = status -4 shift 13 = or
            [ f pos 1 + ]
            [ pos 1 + bytes nth pos 2 + ] if
            :> next-pos :> data2
            track tick status data1 data2 5 narray events push
            next-pos pos!
        ] if
    ] while
    events >array ;

:: midi-events ( bytes -- events )
    bytes 10 u16-at :> ntracks
    14 :> pos! V{ } clone :> events!
    ntracks <iota> [| track |
        bytes pos 4 + u32-at :> length
        bytes pos 8 + length track parse-track
        events swap append >vector events!
        pos 8 + length + pos!
    ] each
    events >array ;

: status-kind ( event -- kind ) third -4 shift ;

! { tick note velocity } sorted, and { tick note } for offs
: note-ons ( bytes -- ons )
    midi-events [ status-kind 9 = ] filter
    [ [ second ] [ fourth ] [ 4 swap nth ] tri 3array ] map
    sort ;

: note-offs ( bytes -- offs )
    midi-events [ status-kind 8 = ] filter
    [ [ second ] [ fourth ] bi 2array ] map sort ;

: velocities ( bytes -- velocities )
    note-ons [ third ] map >array ;

! { tick channel value } in file order (conductor track)
: pedal-events ( bytes -- pedals )
    midi-events
    [ dup status-kind 11 = swap 3 swap nth 64 = and ] filter
    [ [ second ] [ third 15 bitand ] [ 4 swap nth ] tri
      3array ] map ;

! --- performance layer ---

! dynamic-velocity mapping; sfz is not a standing dynamic
{ 32 112 f }
[ "pp" dynamic-velocity "ff" dynamic-velocity
  "sfz" dynamic-velocity ] unit-test

! pp..ff velocities, standing until changed (last note ff)
{ { 32 48 64 80 96 112 112 } }
[ [ c4 q pp , d4 piano , e4 mp , f4 mf , g4 forte ,
    a4 ff , b4 , ] voice one-voice-score >midi-bytes
  velocities ] unit-test

! performance on by default; plain export is fixed velocity
{ { 96 96 } { 80 80 } }
[ [ c4 q forte , d4 , ] voice one-voice-score
  dup >midi-bytes velocities
  swap 112 f score>midi-bytes-with velocities ] unit-test

! an unmarked score exports byte-identically either way
{ t }
[ [ c4 q , d4 , ] voice one-voice-score
  dup >midi-bytes swap 112 f score>midi-bytes-with = ]
unit-test

! hairpin midpoint: pp to ff over 4 beats, middle note 72
{ { 32 72 112 } }
[ [ c4 h pp cresc-start , d4 , e4 ff , ] voice
  one-voice-score >midi-bytes velocities ] unit-test

{ { 112 72 32 } }
[ [ c4 h ff dim-start , d4 , e4 pp , ] voice
  one-voice-score >midi-bytes velocities ] unit-test

! hairpin interpolation at thirds, rounded
{ { 32 59 85 112 } }
[ [ c4 q pp cresc-start , d4 , e4 , f4 ff , ] voice
  one-voice-score >midi-bytes velocities ] unit-test

! cresc-end without a dynamic steps up 16 and stands
{ { 80 96 96 } }
[ [ c4 q mf cresc-start , d4 cresc-end , e4 , ] voice
  one-voice-score >midi-bytes velocities ] unit-test

! a hairpin left open closes stepped at the voice end
{ { 80 88 } }
[ [ c4 q mf cresc-start , d4 , ] voice one-voice-score
  >midi-bytes velocities ] unit-test

! accent +16, marcato +24, sfz +32 momentary, clamp at 127
{ { 96 104 112 80 127 } }
[ [ c4 q accent , d4 marcato , e4 sfz , f4 ,
    g4 ff marcato , ] voice one-voice-score >midi-bytes
  velocities ] unit-test

! dynamics reapply when a repeat expands
{ { 32 32 96 32 32 32 } }
[ [ [ c4 q pp , d4 , ] [ e4 forte , ] [ f4 , ]
    repeat-volta , ] voice one-voice-score >midi-bytes
  velocities ] unit-test

! staccato halves the duration, onsets unmoved
{ { { 0 60 80 } { 960 62 80 } } { { 480 60 } { 1920 62 } } }
[ [ c4 q staccato , d4 , ] voice one-voice-score
  >midi-bytes dup note-ons swap note-offs ] unit-test

! chord dynamics and staccato reach every head
{ { 32 32 } { { 480 60 } { 480 64 } } }
[ [ [ c4 , e4 , ] cmn-raw chord q pp staccato , ] voice
  one-voice-score >midi-bytes dup velocities
  swap note-offs ] unit-test

! fermata doubles its note and shifts the next onset
{ { { 0 60 80 } { 1920 62 80 } }
  { { 1920 60 } { 2880 62 } } }
[ [ c4 q fermata , d4 , ] voice one-voice-score
  >midi-bytes dup note-ons swap note-offs ] unit-test

! fermata on a rest is a pause of the same length again
{ { { 0 60 80 } { 2880 62 80 } } }
[ [ c4 q , r fermata , d4 , ] voice one-voice-score
  >midi-bytes note-ons ] unit-test

! fermata shifts every voice, and the same onset in two
! voices inserts the extra time only once
{ { { 0 52 80 } { 0 60 80 } { 1920 53 80 } { 1920 62 80 } } }
[ [ c4 q fermata , d4 , ] voice
  [ e3 q fermata , f3 , ] voice 2array treble-staff
  1array <score> >midi-bytes note-ons ] unit-test

{ { { 0 52 80 } { 0 60 80 } { 1920 53 80 } { 1920 62 80 } } }
[ [ c4 q fermata , d4 , ] voice
  [ e3 q , f3 , ] voice 2array treble-staff
  1array <score> >midi-bytes note-ons ] unit-test

! a key change after a fermata shifts with the music:
! delta 1920 ticks (VLQ 143 0) to the A-major meta event
{ t }
[ [ c4 q fermata , barline , a3 "major" key-change ,
    d4 q , ] voice one-voice-score a3 >>tonic "minor" >>mode
  >midi-bytes B{ 143 0 255 89 2 3 0 } contains-bytes? ]
unit-test

! pedal CC64 on every used channel (0 and 1 here; the
! third note reuses channel 0), 127 at the pedal-start
! onset, 0 at the pedal-end onset
{ { { 0 0 127 } { 0 1 127 } { 960 0 0 } { 960 1 0 } } }
[ [ c4 q pedal-start , d4 pedal-end , e4 , ] voice
  one-voice-score >midi-bytes pedal-events ] unit-test

{ t t }
[ [ c4 q pedal-start , d4 pedal-end , ] voice
  one-voice-score >midi-bytes
  dup B{ 176 64 127 } contains-bytes?
  swap B{ 176 64 0 } contains-bytes? ] unit-test

! a pedal left open is released at the end of its voice
{ { { 0 0 127 } { 0 1 127 } { 1920 0 0 } { 1920 1 0 } } }
[ [ c4 q pedal-start , d4 , ] voice one-voice-score
  >midi-bytes pedal-events ] unit-test

! pedal change on one event: off before on at that tick,
! in file order on both used channels
{ { { 0 0 127 } { 0 1 127 }
    { 960 0 0 } { 960 1 0 } { 960 0 127 } { 960 1 127 }
    { 1920 0 0 } { 1920 1 0 } } }
[ [ c4 q pedal-start , d4 pedal-end pedal-start ,
    e4 pedal-end , ] voice one-voice-score >midi-bytes
  pedal-events ] unit-test

! accent boosts the interpolated hairpin velocity
{ { 32 88 112 } }
[ [ c4 h pp cresc-start , d4 accent , e4 ff , ] voice
  one-voice-score >midi-bytes velocities ] unit-test

! fermata overrides staccato on the same event
{ { { 1920 60 } { 2880 62 } } }
[ [ c4 q fermata staccato , d4 , ] voice one-voice-score
  >midi-bytes note-offs ] unit-test

! pedal release after a fermata shifts with the music
{ { { 0 0 127 } { 0 1 127 } { 1920 0 0 } { 1920 1 0 } } }
[ [ c4 q fermata pedal-start , d4 pedal-end , ] voice
  one-voice-score >midi-bytes pedal-events ] unit-test

! time signature meta events: initial 4/4 at tick 0, 3/4
! after one quarter (960 ticks, VLQ 135 64); a change
! declared in both voices lands once at that tick
{ t t }
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  one-voice-score >midi-bytes
  dup B{ 255 88 4 4 2 24 8 } contains-bytes?
  swap B{ 135 64 255 88 4 3 2 24 8 } contains-bytes? ]
unit-test

{ t }
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  [ e3 q , barline , 3 4 time-change , e3 q , ] voice
  2array treble-staff 1array <score> >midi-bytes
  B{ 135 64 255 88 4 3 2 24 8 } contains-bytes? ] unit-test

! conflicting meter declarations at one onset are an error
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  [ e3 q , barline , 2 4 time-change , e3 q , ] voice
  2array treble-staff 1array <score> >midi-bytes ] must-fail

! a meter change after a fermata shifts with the music:
! delta 1920 ticks (VLQ 143 0) to the 3/4 meta event
{ t }
[ [ c4 q fermata , barline , 3 4 time-change , d4 q , ]
  voice one-voice-score >midi-bytes
  B{ 143 0 255 88 4 3 2 24 8 } contains-bytes? ] unit-test

! clef and header have no MIDI representation: bytes are
! identical with and without them
{ t }
[ [ c4 q , barline , "bass" clef-change , c3 q , ] voice
  one-voice-score "T" score-title "C" score-composer
  >midi-bytes
  [ c4 q , barline , c3 q , ] voice one-voice-score
  >midi-bytes = ] unit-test

! D.C. al Fine expands in MIDI: c d e, back to c, stop
{ { { 0 60 } { 960 62 } { 1920 64 } { 2880 60 } } }
[ [ c4 q , fine , barline , d4 q , barline , e4 q ,
    dc-al-fine , ] voice one-voice-score >midi-bytes
  note-ons [ first2 2array ] map ] unit-test

! D.S. al Coda expands; internal repeat not re-taken on
! the jumped-back pass (volta body plus last ending)
{ { 60 62 64 62 65 } { 60 62 60 64 65 60 64 } }
[ [ c4 q , barline , segno , d4 q , to-coda , barline ,
    e4 q , ds-al-coda , barline , coda , f4 q , ] voice
  one-voice-score >midi-bytes note-ons [ second ] map
  [ [ c4 q , ] [ d4 q , ] [ e4 q , ] repeat-volta ,
    fine , barline , f4 q , dc-al-fine , ] voice
  one-voice-score >midi-bytes note-ons [ second ] map ]
unit-test

! a key change in the repeated section lands again on
! the jumped-back pass: A major at tick 960 and, after
! c d e c, again 2880 ticks later (VLQ 150 64)
{ t t }
[ [ c4 q , barline , a3 "major" key-change , d4 q , fine ,
    barline , e4 q , dc-al-fine , ] voice
  one-voice-score >midi-bytes
  dup B{ 135 64 255 89 2 3 0 } contains-bytes?
  swap B{ 150 64 255 89 2 3 0 } contains-bytes? ]
unit-test

! --- ornament realization ---
! prall on a quarter: main-upper-main, short segments a
! sixteenth (240 ticks), remainder on the main pitch
{ { { 0 64 80 } { 240 65 80 } { 480 64 80 } }
  { { 240 64 } { 480 65 } { 960 64 } } }
[ [ e4 q prall , ] voice one-voice-score >midi-bytes
  dup note-ons swap note-offs ] unit-test

! mordent: main-lower-main
{ { 64 62 64 } }
[ [ e4 q mordent , ] voice one-voice-score >midi-bytes
  note-ons [ second ] map ] unit-test

! turn: upper-main-lower-main in sixteenths
{ { { 0 64 } { 240 62 } { 480 60 } { 720 62 } } }
[ [ d4 q turn , ] voice one-voice-score >midi-bytes
  note-ons [ first2 2array ] map ] unit-test

! trill on a half note: upper-main sixteenths with a
! lower-main termination
{ { 64 62 64 62 64 62 60 62 } }
[ [ d4 h trill , ] voice one-voice-score >midi-bytes
  note-ons [ second ] map ] unit-test

! trill on an eighth: four segments of a 32nd
{ { { 0 64 } { 120 62 } { 240 60 } { 360 62 } } }
[ [ d4 e trill , ] voice one-voice-score >midi-bytes
  note-ons [ first2 2array ] map ] unit-test

! neighbor ratio through the tuning table: prall on e in
! C major reaches f at 4/3, bend 8112 (-1.96 cents)
{ t }
[ [ e4 q prall , ] voice one-voice-score >midi-bytes
  B{ 224 } contains-bytes? ] unit-test

! neighbor altered by the key signature: in G major the
! upper neighbor of e is f-sharp
{ { 64 66 64 } }
[ [ e4 q prall , ] voice one-voice-score
  g4 >>tonic "major" >>mode >midi-bytes
  note-ons [ second ] map ] unit-test

! arpeggio strums bottom-to-top by 30 ticks, all heads
! ending with the chord
{ { { 0 60 80 } { 30 64 80 } { 60 67 80 } }
  { { 960 60 } { 960 64 } { 960 67 } } }
[ [ [ g4 , c4 , e4 , ] cmn-raw chord q arpeggio , ] voice
  one-voice-score >midi-bytes dup note-ons swap note-offs ]
unit-test

! plain export and grace ornaments are not realized
{ { 1 1 } }
[ [ e4 q prall , ] voice one-voice-score
  112 f score>midi-bytes-with note-ons length
  [ d4 e grace prall , c4 q , ] voice one-voice-score
  >midi-bytes note-ons length 2array ] unit-test

! an ornament on a tie continuation is not rearticulated
{ { { 0 60 80 } } { { 1920 60 } } }
[ [ c4 q tie , c4 q prall , ] voice one-voice-score
  >midi-bytes dup note-ons swap note-offs ] unit-test

! fermata stretches only the final ornament segment
{ { { 0 64 } { 240 65 } { 480 64 } { 1920 62 } }
  { { 240 64 } { 480 65 } { 1920 64 } } }
[ [ e4 q prall fermata , d4 q , ] voice one-voice-score
  >midi-bytes dup note-ons [ first2 2array ] map
  swap note-offs [ first 1920 <= ] filter ] unit-test

! --- tempo map ---
! metronome at tick 0 replaces the bpm argument (72, not
! the default 112); dotted-quarter beat 72 is quarter 108
{ { t t t } }
[ [ c4 q 1/4 72 metronome , ] voice one-voice-score
  >midi-bytes dup B{ 255 81 3 12 183 53 } contains-bytes?
  swap B{ 255 81 3 8 44 162 } contains-bytes? not
  [ c4 q 3/8 72 metronome , ] voice one-voice-score
  >midi-bytes B{ 255 81 3 8 122 36 } contains-bytes?
  3array ] unit-test

! ritardando 72 -> 48 over four beats samples every beat:
! 66, 60, 54, 48 at ticks 960..3840; a-tempo restores 72
{ { t t t t t } }
[ [ c4 q 1/4 72 metronome 48 ritardando-start ,
    d4 q , e4 q , f4 q , g4 q ritardando-end ,
    a4 q a-tempo , ] voice one-voice-score >midi-bytes
  dup B{ 135 64 255 81 3 13 223 35 } contains-bytes?
  swap dup B{ 135 64 255 81 3 15 66 64 } contains-bytes?
  swap dup B{ 135 64 255 81 3 16 244 71 } contains-bytes?
  swap dup B{ 135 64 255 81 3 19 18 208 } contains-bytes?
  swap B{ 135 64 255 81 3 12 183 53 } contains-bytes?
  5 narray ] unit-test

! accelerando with the default 4/3 target: 96 -> 128
! over two beats passes 112 at the middle beat
{ { t t } }
[ [ c4 q 1/4 96 metronome accelerando , d4 q ,
    e4 q accelerando-end , ] voice one-voice-score
  >midi-bytes dup B{ 135 64 255 81 3 8 44 162 }
  contains-bytes?
  swap B{ 135 64 255 81 3 7 39 14 } contains-bytes?
  2array ] unit-test

! identical tempo declarations in two voices merge;
! conflicting ones at one onset throw
{ t }
[ [ c4 q 1/4 72 metronome , ] voice
  [ e3 q 1/4 72 metronome , ] voice 2array treble-staff
  1array <score> >midi-bytes
  B{ 255 81 3 12 183 53 } contains-bytes? ] unit-test

[ [ c4 q 1/4 72 metronome , ] voice
  [ e3 q 1/4 60 metronome , ] voice 2array treble-staff
  1array <score> >midi-bytes ] must-fail

! plain export ignores tempo marks
{ t }
[ [ c4 q 1/4 72 metronome , ] voice one-voice-score
  112 f score>midi-bytes-with
  B{ 255 81 3 8 44 162 } contains-bytes? ] unit-test

! an unornamented, tempo-unmarked score is byte-identical
! with the performance layer on or off
{ t }
[ [ c4 q , e4 q , g4 h , ] voice one-voice-score
  dup >midi-bytes swap 112 f score>midi-bytes-with = ]
unit-test

! --- transposing instruments ---
! written D5 on a B-flat staff (written key D major)
! sounds concert C5: note 72, bend +16 cents (the A4
! anchor under the written D tonic), key meta concert
! C major (0 fifths), not written D major (2)
{ { { 0 72 80 } } t }
[| | [ d5 q , ] voice 1array treble-staff
  b-flat-transposition transposing 1array <score>
  d4 >>tonic >midi-bytes :> bytes
  bytes note-ons
  bytes B{ 224 1 69 } contains-bytes?
  bytes B{ 255 89 2 0 0 } contains-bytes? and
  bytes B{ 255 89 2 2 0 } contains-bytes? not and ]
unit-test

! ornament neighbor spelled in written space, then
! shifted: written F# prall in D major has upper neighbor
! G, sounding concert E-F-E (64 65 64), not E-F#-E
{ { 64 65 64 } }
[ [ fis4 q prall , ] voice 1array treble-staff
  b-flat-transposition transposing 1array <score>
  d4 >>tonic >midi-bytes note-ons [ second ] map ]
unit-test

! mixed transpositions: notes concert per staff, key
! meta stays the written key (no single concert key)
{ { { 0 60 80 } { 0 62 80 } } t }
[ [ d4 q , ] voice 1array treble-staff
  b-flat-transposition transposing
  [ d4 q , ] voice 1array treble-staff 2array <score>
  d4 >>tonic >midi-bytes
  dup note-ons swap B{ 255 89 2 2 0 } contains-bytes? ]
unit-test

! pizzicato shortens notes until arco (staccato factor)
{ { { 480 60 } { 1440 62 } { 2880 64 } } }
[ [ c4 q pizzicato , d4 , e4 arco , ] voice one-voice-score
  >midi-bytes note-offs ] unit-test

! cue notes do not sound in MIDI either
{ { { 2880 60 } } }
[ [ e4 h cue , c4 q , ] voice one-voice-score
  >midi-bytes note-offs ] unit-test

! nested ensemble groups export like flat staves
{ t }
[ [ c4 q , e4 , g4 h , ] voice 1array treble-staff
  [ d4 q , f4 , a4 h , ] voice 1array treble-staff
  2array bracket-group
  [ c3 h , g2 , ] voice 1array bass-staff
  [ e3 h , c3 , ] voice 1array bass-staff
  2array bracket-group
  2array bracket-group 1array
  <score> >midi-bytes length 0 > ] unit-test

! --- performance completion: technique, breath, phrase,
! swing, humanization ---

! programs per note: pizz 45, arco 48, muted 49, back 48;
! bow boosts and muted velocity scale ride along
{ { { 45 80 } { 45 80 } { 48 80 } { 48 88 } { 48 76 }
    { 49 70 } { 48 80 } } }
[ [ c4 q pizzicato , d4 , e4 arco , f4 down-bow ,
    g4 up-bow , a4 con-sordino , b4 senza-sordino , ]
  voice one-voice-score score>performance-events
  [ [ 4 swap nth ] [ fourth ] bi 2array ] map ] unit-test

! program changes are emitted (0xC0 channel, program) and
! the plain export has none beyond channel setup program 0
{ t }
[ [ c4 q pizzicato , e4 arco , ] voice one-voice-score
  >midi-bytes midi-events
  [ dup third -4 shift 12 = swap fourth 45 = and ] any? ]
unit-test
{ f }
[ [ c4 q pizzicato , e4 arco , ] voice one-voice-score
  112 f score>midi-bytes-with midi-events
  [ dup third -4 shift 12 = swap fourth 45 = and ] any? ]
unit-test

! breath inserts 1/4 beat in its voice only
{ { 0 5/4 9/4 } }
[ [ c4 q breath , d4 , e4 , ] voice one-voice-score
  score>performance-events [ first ] map ] unit-test

! a following rest absorbs the breath gap: an eighth
! rest covers it whole, a 32nd rest leaves 1/8 beat
{ { 0 3/2 } }
[ [ c4 q breath , r e , d4 q , ] voice one-voice-score
  score>performance-events [ first ] map ] unit-test
{ { 0 5/4 } }
[ [ c4 q breath , r 1/32 dur , d4 q , ] voice
  one-voice-score score>performance-events [ first ] map ]
unit-test
{ { 0 3/2 } }
[ [ c4 q breath , spacer e , d4 q , ] voice
  one-voice-score score>performance-events [ first ] map ]
unit-test

! phrase slur velocity arc: ends 80, midpoint +8
{ { 80 86 88 86 80 } }
[ [ c4 q phrase-slur-start , d4 , e4 , f4 ,
    g4 phrase-slur-end , ] voice one-voice-score
  score>performance-events [ fourth ] map ] unit-test

! swing 2/3: offbeat eighth delayed to 2/3, onbeat
! stretched; quarter on the beat untouched
{ { { 0 2/3 } { 2/3 1/3 } { 1 2/3 } { 5/3 1/3 } { 2 1 } } }
[ [ c4 e , d4 , e4 , f4 , g4 q , ] voice one-voice-score
  2/3 score-swing score>performance-events
  [ first2 2array ] map ] unit-test

! swing validation: authoring throws outside [1/2, 1),
! validate-score reports a hand-set bad ratio
{ t }
[ [ [ c4 q , ] voice one-voice-score 1/3 score-swing ]
  [ drop t ] recover ] unit-test
{ t }
[ [ c4 q , ] voice one-voice-score 3/2 >>swing
  validate-score [ kind>> "invalid-swing" = ] any? ] unit-test

! humanization: deterministic per seed, different from
! plain, and off (no seed) byte-identical to plain
{ t t }
[ [ c4 e , d4 , e4 , f4 , g4 , a4 , ] voice one-voice-score
  dup dup 112 H{ { "humanize-seed" 42 } }
  score>midi-bytes/options
  swap 112 H{ { "humanize-seed" 42 } }
  score>midi-bytes/options =
  swap dup >midi-bytes
  swap 112 H{ } score>midi-bytes/options = ] unit-test
{ f }
[ [ c4 e , d4 , e4 , f4 , g4 , a4 , ] voice one-voice-score
  dup >midi-bytes
  swap 112 H{ { "humanize-seed" 42 } }
  score>midi-bytes/options = ] unit-test

USING: music.notation.percussion ;
! kick sounds on channel 10 (0x99) at GM key 36;
! whip has no GM sound and is dropped
{ t } [ [ kick q , whip q , ] voice 1array
        percussion-staff 1array <score> 120 score>midi-bytes
        { 0x99 36 } swap subseq? ] unit-test
