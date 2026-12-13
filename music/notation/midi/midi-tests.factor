USING: arrays kernel locals math.order music.notation
       music.notation.midi music.notation.pitches
       music.notation.tuning sequences sets tools.test ;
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
