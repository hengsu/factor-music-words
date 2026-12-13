USING: accessors kernel music.notation.from-events music.notation.lilypond
       music.notation.model music.notation.sounding sequences
       tools.test ;
IN: music.notation.from-events.tests

: test-config ( -- config ) [ sharp-spelling ] f <event-config> ;

! rests fill gaps; simultaneous equal notes form a chord
{ "b'16 a'16 r8 | <c'' e''>4 d''16 r8." }
[ { { { 0 71 96 } { 96 69 96 } }
    { { 0 72 384 } { 0 76 384 } { 384 74 96 } } }
  test-config event-bars>voices first >lilypond ] unit-test

! overlapping lines separate into voices; later voice gaps are
! spacer rests
{ { "d''4 | c''2" "b'8 g'8 | s2" } }
[ { { { 0 71 192 } { 0 74 384 } { 192 67 192 } }
    { { 0 72 768 } } }
  test-config event-bars>voices [ >lilypond ] map ] unit-test

! grace realizations (shorter than a 32nd) attach to the next
! main onset and do not sound
{ "\\grace { d''16 } \\grace { e''16 } f''4 r4" }
[ { { } { { 735 74 10 } { 746 76 10 } }
    { { 0 77 384 } } }
  test-config event-bars>voices first bars>> third >lilypond ]
unit-test

{ 1 }
[ { { } { { 735 74 10 } } { { 0 77 384 } } }
  test-config event-bars>voices first >sounding length ]
unit-test

! a note crossing a barline splits into tied standard values,
! and the sounding duration is the whole span
{ "c''2~ | c''4 r4" }
[ { { } { { 0 72 1152 } } { } }
  test-config event-bars>voices first bars>> rest
  [ >lilypond ] map " | " join ] unit-test

{ { { 1 2 3 } } }
[ { { } { { 0 72 1152 } } { } }
  test-config event-bars>voices first >sounding ] unit-test

! an end stolen by a grace realization snaps up to the grid
{ "c''4" }
[ { { { 0 72 351 } { 351 74 10 } } { { 0 76 384 } } }
  test-config event-bars>voices first bars>> first >lilypond ]
unit-test

! caller spelling decides enharmonics: pc 3 as E flat here
{ "ees''4" }
[ { { { 0 75 384 } } }
  [ drop dup 12 mod 3 = [ drop 2 -1 ] [ 0 sharp-spelling ] if ]
  f <event-config> event-bars>voices first >lilypond ]
unit-test

! a full-bar note in 4/4 is a whole note, not tied halves;
! a dotted half is one piece too
{ "c''1" }
[ { { { 0 72 1536 } } }
  [ sharp-spelling ] f <event-config>
  1536 >>bar-ticks 1536 >>pickup-ticks
  event-bars>voices first >lilypond ] unit-test

{ "c''2. r4" }
[ { { { 0 72 1152 } } }
  [ sharp-spelling ] f <event-config>
  1536 >>bar-ticks 1536 >>pickup-ticks
  event-bars>voices first bars>> first >lilypond ] unit-test
