USING: accessors arrays combinators kernel make music.notation
       music.notation.lilypond music.notation.model
       music.notation.pitches music.notation.tuning quotations
       sequences splitting strings tools.test ;
IN: music.notation.lilypond.tests

{ "c'4~ c'4 d'8.-- e'4" }
[ [ c4 q tie , c4 q , d4 e. tenuto , e4 q , ] cmn >lilypond ]
unit-test

{ "\\new Staff { \\clef treble << { <c' e'~ g'>4 e'4 | e'2 } \\\\ { c2 | g2 } >> }" }
[ [ [ c4 , e4 tie , g4 , ] cmn-raw chord q , e4 ,
    barline , e4 h , ] voice
  [ c3 h , barline , g3 , ] voice 2array treble-staff
  >lilypond ]
unit-test

{ "\\tuplet 3/2 { c'8 d'8 e'8 } \\grace { d'8 } e'4~ e'8 f'4." }
[ [ [ c4 e , d4 e , e4 e , ] cmn-raw triplet ,
    d4 e grace , e4 q tie , e4 e , f4 q. , ] cmn >lilypond ]
unit-test

! acciaccatura and appoggiatura keep their own commands
{ "\\acciaccatura { d'16 } \\appoggiatura { d'16 } e'4" }
[ [ d4 s acciaccatura , d4 s appoggiatura , e4 q , ]
  cmn >lilypond ]
unit-test

{ "c'4\\mf( d'8-.\\< e'8) f'4\\f-3" }
[ [ c4 q mf slur-start , d4 e staccato cresc-start ,
    e4 e slur-end , f4 q forte 3 fingering , ] cmn >lilypond ]
unit-test

{ "\\repeat volta 2 { c'4 d'4 } \\alternative { { e'2 } { f'2 } }" }
[ [ [ c4 q , d4 q , ] [ e4 h , ] [ f4 h , ] repeat-volta , ]
  cmn >lilypond ]
unit-test

! absolute Dutch names across octaves and alters
{ "fis' ees' bes cisis' geses' c, c'''''" }
[ { fis4 ees4 bes3 cisis4 geses4 c2 c8 }
  [ 1quotation call( -- p ) pitch>lilypond ] map " " join ]
unit-test

! forced and cautionary accidentals
{ "fis'!4 fis'?4" }
[ [ fis4 q forced-accidental , fis4 cautionary-accidental , ]
  cmn >lilypond ]
unit-test

! score header: key and time from the score tuple
{ "\\new Staff { \\clef treble \\key g \\major \\time 2/4 { d'2 } }" }
[ [ d4 h , ] voice 1array treble-staff 1array <score>
  g4 >>tonic { 2 4 } >>time >lilypond ]
unit-test

! grand staff grouping with pickup in each staff
{ "\\new PianoStaff << \\new Staff { \\clef treble \\key a \\minor \\time 2/4 \\partial 4 { b'4 | c''2 } } \\new Staff { \\clef bass \\key a \\minor \\time 2/4 \\partial 4 { r4 | a2 } } >>" }
[ [ b4 q , barline , c5 h , ] voice 1array treble-staff
  [ r q , barline , a3 h , ] voice 1array bass-staff
  2array piano-staff 1array <score>
  a3 >>tonic "minor" >>mode { 2 4 } >>time 1/4 pickup
  >lilypond ]
unit-test

! spacer rest prints as s and repays grace time
{ "c'4 \\grace { d'16 } s16 | e'2" }
[ [ c4 q , d4 s grace , spacer , barline , e4 h , ] voice
  >lilypond ]
unit-test

! ottava: prefix command, sounding pitch entered, end note outside
{ "c''4 \\ottava #1 c'''4 d'''4 \\ottava #0 c''4" }
[ [ c5 q , c6 ottava-up , d6 , c5 ottava-end , ] cmn >lilypond ]
unit-test

{ "\\ottava #-1 c4 d4 \\ottava #0 e4 \\ottava #2 c''''4 \\ottava #0 c''4" }
[ [ c3 q ottava-down , d3 , e3 ottava-end ,
    c7 2 ottava-start , c5 ottava-end , ] cmn >lilypond ]
unit-test

! ottava on chord, rest, and grace; nested start changes level
{ "\\ottava #1 <c''' e''' g'''>4 \\ottava #0 r4" }
[ [ [ c6 , e6 , g6 , ] cmn-raw chord q ottava-up ,
    r ottava-end , ] cmn >lilypond ]
unit-test

{ "\\ottava #1 \\grace { d'''8 } e'''4 \\ottava #0 c''4" }
[ [ d6 e grace ottava-up , e6 q , c5 ottava-end , ]
  cmn >lilypond ]
unit-test

{ "\\ottava #1 c'''4 \\ottava #2 c''''4 \\ottava #0 \\ottava #0 c''4" }
[ [ c6 q ottava-up , c7 2 ottava-start ,
    c5 ottava-end ottava-end , ] cmn >lilypond ]
unit-test

! plain repeat encoding: all-empty alternatives give the count
! (repeat-twice is two empty alternatives)
{ "\\repeat volta 2 { c'4 }" }
[ [ [ c4 q , ] repeat-twice , ] voice >lilypond ] unit-test

! key change at a bar boundary; diatonic notes need no
! accidental marks (LilyPond decides display from \\key)
{ "a'4 | \\key a \\major cis''4 fis''4 | \\key a \\minor c''4" }
[ [ a4 q , barline , a3 "major" key-change , cis5 q , fis5 ,
    barline , a3 "minor" key-change , c5 q , ] voice
  >lilypond ]
unit-test

! multi-voice staff prints the change once, in the first
! voice, even when both voices declare it; a change equal to
! the score header signature is suppressed
{ "\\new Staff { \\clef treble \\key a \\minor \\time 4/4 << { a'4 | \\key a \\major cis''4 } \\\\ { a2 | a2 } >> }" }
[ [ a4 q , barline , a3 "major" key-change , cis5 q , ] voice
  [ a3 h , barline , a3 "major" key-change , a3 h , ] voice
  2array treble-staff 1array <score>
  a3 >>tonic "minor" >>mode >lilypond ]
unit-test

{ "\\new Staff { \\clef treble \\key a \\minor \\time 4/4 { a'4 } }" }
[ [ a3 "minor" key-change , a4 q , ] voice 1array treble-staff
  1array <score> a3 >>tonic "minor" >>mode >lilypond ]
unit-test

! a bar-0 key differing from the score key becomes the
! staff's initial key signature, not a second \key at the
! same moment (LilyPond discards the conflicting event);
! this is how a concert staff declares its own key in a
! written-key score, lyrics or not
{ "\\new Staff { \\clef treble \\key c \\major \\time 4/4 { f'4 } }" }
[ [ c4 "major" key-change , f4 q , ] voice 1array treble-staff
  1array <score> d4 >>tonic >lilypond ]
unit-test
{ t }
[ [ c4 "major" key-change , f4 q "la" lyric , ] voice
  1array treble-staff 1array <score> d4 >>tonic >lilypond
  dup "\\key c \\major" swap subseq?
  swap "\\key d" swap subseq? not and ]
unit-test

! meter and clef changes at bar boundaries, standalone voice
{ "c'4 | \\clef bass \\time 3/4 c4 | \\clef treble \\time 4/4 c'4" }
[ [ c4 q , barline , 3 4 time-change , "bass" clef-change ,
    c3 q , barline , 4 4 time-change , "treble" clef-change ,
    c4 q , ] voice >lilypond ] unit-test

! multi-voice staff prints a meter change once, in the
! earliest voice, even when both voices declare it
{ "\\new Staff { \\clef treble \\key c \\major \\time 4/4 << { c'4 | \\time 3/4 c'4 } \\\\ { c2 | c2 } >> }" }
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  [ c3 h , barline , 3 4 time-change , c3 h , ] voice
  2array treble-staff 1array <score> >lilypond ] unit-test

! changes repeating the state in force are suppressed
{ "\\new Staff { \\clef treble \\key c \\major \\time 4/4 { c'4 } }" }
[ [ 4 4 time-change , "treble" clef-change , c4 q , ] voice
  1array treble-staff 1array <score> >lilypond ] unit-test

! clef is per staff, meter prints once per staff: the
! right hand drops to bass clef, the left hand does not
{ "\\new PianoStaff << \\new Staff { \\clef treble \\key c \\major \\time 4/4 { c'4 | \\clef bass \\time 3/4 c4 } } \\new Staff { \\clef bass \\key c \\major \\time 4/4 { c4 | \\time 3/4 c4 } } >>" }
[ [ c4 q , barline , "bass" clef-change , 3 4 time-change ,
    c3 q , ] voice 1array treble-staff
  [ c3 q , barline , 3 4 time-change , c3 q , ] voice
  1array bass-staff 2array piano-staff 1array <score>
  >lilypond ] unit-test

! conflicting clef/meter declarations are errors: within a
! staff, and meter across staves (score-wide)
[ [ c4 q , barline , "bass" clef-change , c3 q , ] voice
  [ c3 h , barline , "tenor" clef-change , c3 h , ] voice
  2array treble-staff >lilypond ] must-fail
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  [ c3 h , barline , 2 4 time-change , c3 h , ] voice
  2array treble-staff >lilypond ] must-fail
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  1array treble-staff
  [ c3 q , barline , 2 4 time-change , c3 q , ] voice
  1array bass-staff 2array piano-staff 1array <score>
  >lilypond ] must-fail

! score header and paper, only when set (unset output is
! pinned by the exact-string tests above)
{ "\\header { title = \"T\" composer = \"C\" opus = \"Op. 1\" }\n\\paper { #(set-paper-size \"a4\") }\n\\new Staff { \\clef treble \\key c \\major \\time 4/4 { c'4 } }" }
[ [ c4 q , ] voice 1array treble-staff 1array <score>
  "T" score-title "C" score-composer "Op. 1" score-opus
  "#(set-paper-size \"a4\")" score-paper >lilypond ] unit-test

{ "\\paper { #(set-paper-size \"a5\") }\n\\new Staff { \\clef treble \\key c \\major \\time 4/4 { c'4 } }" }
[ [ c4 q , ] voice 1array treble-staff 1array <score>
  "#(set-paper-size \"a5\")" score-paper >lilypond ] unit-test

! header strings are escaped: quote, backslash, newline
{ "\\header { title = \"A \\\"B\\\" \\\\ C\\nD\" }\n\\new Staff { \\clef treble \\key c \\major \\time 4/4 { c'4 } }" }
[ [ c4 q , ] voice 1array treble-staff 1array <score>
  "A \"B\" \\ C\nD" score-title >lilypond ] unit-test

! meter is score-wide: declared in the right hand only, it
! still prints once in the left-hand staff too
{ "\\new PianoStaff << \\new Staff { \\clef treble \\key c \\major \\time 4/4 { c'4 | \\time 3/4 c'4 } } \\new Staff { \\clef bass \\key c \\major \\time 4/4 { c4 | \\time 3/4 c4 } } >>" }
[ [ c4 q , barline , 3 4 time-change , c4 q , ] voice
  1array treble-staff
  [ c3 q , barline , c3 q , ] voice 1array bass-staff
  2array piano-staff 1array <score> >lilypond ] unit-test

! text marks: markup above/below, escaped; a hand-built
! mark with placement f renders above as before
{ "c'4^\\markup { \"dolce\" } d'4_\\markup { \"a tempo\" }" }
[ [ c4 q "dolce" text-above , d4 "a tempo" text-below , ]
  cmn >lilypond ]
unit-test

{ "c'4^\\markup { \"say \\\"hi\\\" \\\\ end\" }" }
[ [ c4 q "say \"hi\" \\ end" text-above , ] cmn >lilypond ]
unit-test

{ "c'4^\\markup { \"dolce\" }" }
[ [ c4 q , ] cmn first clone
  "text" "dolce" f mark boa 1array >>marks >lilypond ]
unit-test

! jump signs: segno/coda marks head their bar, text end
! marks tail theirs
{ "c'4 \\textEndMark \"Fine\" | \\segnoMark \\default d'4 \\textEndMark \"To Coda\" | e'4 \\textEndMark \"D.S. al Coda\" | \\codaMark \\default f'4" }
[ [ c4 q , fine , barline , segno , d4 q , to-coda ,
    barline , e4 q , ds-al-coda , barline , coda , f4 q , ]
  voice >lilypond ] unit-test

{ "c'4 \\textEndMark \"Fine\" | d'4 \\textEndMark \"D.C. al Fine\"" }
[ [ c4 q , fine , barline , d4 q , dc-al-fine , ] voice
  >lilypond ] unit-test

! a sign declared in both voices of a staff prints once,
! in the earliest voice
{ "\\new Staff { \\clef treble \\key c \\major \\time 4/4 << { c'4 \\textEndMark \"Fine\" | d'4 } \\\\ { c2 | d2 } >> }" }
[ [ c4 q , fine , barline , d4 q , ] voice
  [ c3 h , fine , barline , d3 h , ] voice
  2array treble-staff 1array <score> >lilypond ] unit-test

! cents annotation: opt-in, default threshold 5 cents, sign is
! the deviation's (positive = sharper than spelled). The just
! third/sixth annotate; tonic and fifth (+2) do not. Default
! >lilypond output above is pinned byte-identical.
{ "c'4 e'4^\\markup { \"-14¢\" } g'4 a'4^\\markup { \"-16¢\" }" }
[ [ c4 q , e4 , g4 , a4 , ] cmn >lilypond-cents ] unit-test

{ "c'4 e'4 g'4 a'4" }
[ [ c4 q , e4 , g4 , a4 , ] cmn >lilypond ] unit-test

! a comma-up third crosses to the sharp side: +8 cents
{ "e'4^\\markup { \"+8¢\" }" }
[ [ e4 comma-up q , ] cmn >lilypond-cents ] unit-test

! custom threshold: the third deviates 13.7 cents, so 14
! suppresses it and 13 keeps it (strictly more than)
{ "e'4" } [ [ e4 q , ] cmn 14 >lilypond-cents-with ] unit-test
{ "e'4^\\markup { \"-14¢\" }" }
[ [ e4 q , ] cmn 13 >lilypond-cents-with ] unit-test

! chord heads are named by letter in one markup after the
! duration (LilyPond drops text scripts on chord heads)
{ "<c' e' g'>4^\\markup { \"e -14¢\" }" }
[ [ [ c4 , e4 , g4 , ] cmn-raw chord q , ] cmn
  >lilypond-cents ] unit-test

{ "<e' a'>4^\\markup { \"e -14¢, a -16¢\" }" }
[ [ [ e4 , a4 , ] cmn-raw chord q , ] cmn >lilypond-cents ]
unit-test

! grace notes annotate inside the grace braces; rests do not
{ "\\grace { e'8^\\markup { \"-14¢\" } } c'4 r4" }
[ [ e4 e grace , c4 q , r q , ] cmn >lilypond-cents ]
unit-test

! annotation precedes other marks; a score renders the same
{ "e'4^\\markup { \"-14¢\" }\\mf" }
[ [ e4 q mf , ] cmn >lilypond-cents ] unit-test

{ "\\new Staff { \\clef treble \\key c \\major \\time 4/4 { e'4^\\markup { \"-14¢\" } } }" }
[ [ e4 q , ] voice 1array treble-staff 1array <score>
  >lilypond-cents ] unit-test

[ [ e4 q , ] cmn -1 >lilypond-cents-with ] must-fail

! ornament and arpeggio marks
{ "b'8\\prall c''8.\\mordent d'4\\turn e'4\\trill <c' e' g'>1\\arpeggio\\fermata" }
[ [ b4 e prall , c5 e. mordent , d4 q turn , e4 q trill ,
    [ c4 , e4 , g4 , ] cmn-raw chord w arpeggio fermata , ]
  cmn >lilypond ] unit-test

! mid-bar clef change prints at its position, and the
! bar-head change back is not suppressed
{ "c'4 \\clef bass d'4 | \\clef treble e'4" }
[ [ c4 q , "bass" clef-change , d4 q , barline ,
    "treble" clef-change , e4 q , ] voice >lilypond ]
unit-test

! cross-staff voice: named staves and \change Staff;
! a piano staff without cross-staff stays unnamed
{ t t t t }
[ [ [ c5 q , 1 staff-change , c3 q , barline ,
      0 staff-change , d5 q , ] voice 1array treble-staff
    [ c3 q , barline , d3 q , ] voice 1array bass-staff
    2array piano-staff 1array <score> ] call >lilypond
  dup "\\new Staff = \"staff-0-0\"" swap subseq?
  swap dup "\\change Staff = \"staff-0-1\"" swap subseq?
  swap dup "\\change Staff = \"staff-0-0\"" swap subseq?
  swap "\\new Staff = " swap subseq? ]
unit-test
{ f }
[ [ [ c5 q , ] voice 1array treble-staff
    [ c3 q , ] voice 1array bass-staff
    2array piano-staff 1array <score> ] call >lilypond
  "\\new Staff = " swap subseq? ] unit-test
[ [ c4 q , 1 staff-change , d4 q , ] voice 1array
  treble-staff 1array <score> >lilypond ] must-fail

! stem slots in a cross-staff group also set rest
! direction, so crossed and resident rests resolve
{ t t }
[ [ [ r e , 1 staff-change , r e , ] voice stem-up
      1array treble-staff
    [ r e , r e , ] voice stem-down 1array bass-staff
    2array piano-staff 1array <score> ] call >lilypond
  dup "\\stemUp \\override Rest.direction = #UP"
  swap subseq?
  swap "\\stemDown \\override Rest.direction = #DOWN"
  swap subseq? ] unit-test

! tempo marks: \tempo prefix, rit./a tempo markup
{ t t t }
[ [ c4 q 1/4 72 metronome , d4 ritardando ,
    e4 ritardando-end , f4 a-tempo , ] voice 1array
  treble-staff 1array <score> >lilypond
  dup "\\tempo 4 = 72 c'4" swap subseq?
  swap dup "^\\markup { \"rit.\" }" swap subseq?
  swap "^\\markup { \"a tempo\" }" swap subseq? ] unit-test

! lyrics: named voice, one Lyrics line per verse, hyphen,
! extender, melisma skip under the extender, blank skip
{ "\\new Staff { \\clef treble \\key c \\major \\time 4/4 << \\new Voice = \"voice-0-0\" { \\set melismaBusyProperties = #'() c'4 d'4 e'4 f'4 } >> } \\new Lyrics \\lyricsto \"voice-0-0\" { \\lyricmode { a -- men la __ _ } } \\new Lyrics \\lyricsto \"voice-0-0\" { \\lyricmode { b -- } }" }
[ [ c4 q "a-" lyric 2 "b-" lyric-verse , d4 "-men" lyric ,
    e4 "la_" lyric , f4 , ] voice 1array treble-staff
  1array <score> >lilypond ]
unit-test

! in an ensemble the Lyrics lines sit between the vocal
! staff and the piano, not nested inside the staff (where
! LilyPond would hoist them below the piano)
{ t }
[ [ c4 q "a" lyric , ] voice 1array treble-staff
  [ e4 q , ] voice 1array treble-staff
  [ c3 q , ] voice 1array bass-staff 2array piano-staff
  2array choir-group 1array <score> >lilypond
  ">> } \\new Lyrics \\lyricsto \"voice-0-0-0\" { \\lyricmode { a } } \\new PianoStaff"
  swap subseq? ] unit-test

! standalone voice: \addlyrics per verse; tied
! continuation is a melisma skip, rest takes no token
{ "{ \\set melismaBusyProperties = #'() c'4~ c'4 r4 d'4 } \\addlyrics { \\lyricmode { one _ two } }" }
[ [ c4 q "one" lyric tie , c4 , r , d4 "two" lyric , ]
  voice >lilypond ]
unit-test

! repeat mirrors into the lyric line with its endings
{ t }
[ [ [ c4 q , d4 , ] [ e4 h "first" lyric , ]
    [ f4 h "sec-" lyric , ] repeat-volta ,
    g4 q "-ond" lyric , ] voice >lilypond
  "\\repeat volta 2 { \\skip 1 \\skip 1 } \\alternative { { first } { sec -- } } ond"
  swap subseq? ]
unit-test

! multi-voice staff: explicit voices keep stem order,
! only the lyric voice is named
{ t t }
[ [ c4 q "a" lyric , d4 , ] voice
  [ c3 h , ] voice 2array treble-staff 1array <score>
  >lilypond
  dup "\\new Voice = \"voice-0-0\" { \\set melismaBusyProperties = #'() \\voiceOne"
  swap subseq?
  swap "\\new Voice { \\voiceTwo" swap subseq? ]
unit-test

! transposing staff: written pitch and written key with
! \transposition (concert pitch of written middle C);
! concert rendering transposes notes and key, no
! \transposition
{ "\\new Staff { \\clef treble \\transposition bes \\key c \\major \\time 4/4 { d''4 } }"
  "\\new Staff { \\clef treble \\key bes \\major \\time 4/4 { c''4 } }" }
[ [ d5 q , ] voice 1array treble-staff
  b-flat-transposition transposing 1array <score>
  dup >lilypond swap >lilypond-concert ]
unit-test

! transposition pitch names: F horn, E-flat alto,
! B-flat tenor (octave below)
{ "\\new Staff { \\clef treble \\transposition f { c'4 } }"
  "\\new Staff { \\clef treble \\transposition ees { c'4 } }"
  "\\new Staff { \\clef treble \\transposition bes, { c''4 } }" }
[ [ c4 q , ] voice 1array treble-staff
  f-transposition transposing >lilypond
  [ c4 q , ] voice 1array treble-staff
  e-flat-alto-transposition transposing >lilypond
  [ c5 q , ] voice 1array treble-staff
  b-flat-tenor-transposition transposing >lilypond ]
unit-test

! group declaration inherited by both staves, written
! and concert
{ "\\new PianoStaff << \\new Staff { \\clef treble \\transposition bes \\key c \\major \\time 4/4 { d''4 } } \\new Staff { \\clef treble \\transposition bes \\key c \\major \\time 4/4 { c'4 } } >>"
  "\\new PianoStaff << \\new Staff { \\clef treble \\key bes \\major \\time 4/4 { c''4 } } \\new Staff { \\clef treble \\key bes \\major \\time 4/4 { bes4 } } >>" }
[ [ d5 q , ] voice 1array treble-staff
  [ c4 q , ] voice 1array treble-staff 2array piano-staff
  b-flat-transposition transposing 1array <score>
  dup >lilypond swap >lilypond-concert ]
unit-test

! non-transposing score: concert rendering identical
{ t }
[ [ d5 q , ] voice 1array treble-staff 1array <score>
  dup >lilypond swap >lilypond-concert = ]
unit-test

! concert rendering transposes a mid-score key change
{ t }
[ [ d5 q , barline , a4 "major" key-change , cis5 q , ] voice
  1array treble-staff b-flat-transposition transposing
  1array <score> >lilypond-concert
  "\\key g \\major" swap subseq? ]
unit-test

! conflicting group/staff transpositions throw
[ [ c4 q , ] voice 1array treble-staff
  f-transposition transposing 1array piano-staff
  b-flat-transposition transposing 1array <score> >lilypond ]
[ "conflicting transposition" swap subseq? ] must-fail-with

! cents annotation reads the rendered pitch: written
! D5 deviates, its concert C5 is the exact octave
{ "\\new Staff { \\clef treble \\transposition bes \\key c \\major \\time 4/4 { d''4^\\markup { \"-18¢\" } } }"
  "\\new Staff { \\clef treble \\key bes \\major \\time 4/4 { c''4 } }" }
[ [ d5 q , ] voice 1array treble-staff
  b-flat-transposition transposing 1array <score>
  dup >lilypond-cents swap >lilypond-concert-cents ]
unit-test

! part name as instrumentName, subtitle in the header;
! unnamed output unchanged (tests above)
{ "\\header { title = \"Suite\" subtitle = \"Flute\" }\n\\new Staff \\with { instrumentName = \"Flute\" } { \\clef treble \\key c \\major \\time 4/4 { c'1 } }" }
[ [ c4 w , ] voice 1array treble-staff "Flute" named
  1array <score> "Suite" score-title "Flute" score-subtitle
  >lilypond ] unit-test

! rest compression only when the score asks for it:
! counted multi-measure rest, single R, text mark breaks
{ t }
[ [ r w , barline , r w , barline , r w , barline ,
    r w "B" text-above , barline , r w , ] voice
  1array treble-staff 1array <score> score-compress-rests
  >lilypond
  { [ "\\compressMMRests {" swap subseq? ]
    [ "R1*3" swap subseq? ]
    [ "r1^\\markup { \"B\" }" swap subseq? ]
    [ "| R1 } }" swap subseq? ] }
  cleave 4 narray [ ] all? ] unit-test

! string technique: bow marks and pizz./arco markup
{ t t t t }
[ [ g4 q down-bow , a4 q up-bow , b4 q pizzicato ,
    c5 q arco , ] voice 1array treble-staff 1array <score>
  >lilypond
  { [ "g'4\\downbow" swap subseq? ]
  [ "a'4\\upbow" swap subseq? ]
  [ "b'4^\\markup { \"pizz.\" }" swap subseq? ]
  [ "c''4^\\markup { \"arco\" }" swap subseq? ] } cleave ] unit-test

! cue notes print small
{ t }
[ [ e4 q cue , c4 q , ] voice 1array treble-staff
  1array <score> >lilypond
  "\\tweak font-size #-3 e'4" swap subseq? ] unit-test

! ensemble groups: StaffGroup bracket with connected
! barlines, brace and choir forms, no-delimiter form;
! the ensemble name engraves as a bold section label on
! the group context, clear of the part names
{ t t t t t }
[ [ c4 q , ] voice 1array treble-staff "Vn1" named
  [ e4 q , ] voice 1array treble-staff "Vn2" named
  2array bracket-group "Strings" named 1array <score>
  >lilypond
  [ "\\new StaffGroup \\with { systemStartDelimiter = #'SystemStartBracket instrumentName = \\markup { \\bold \"Strings\" } }"
    swap subseq? ]
  [ "instrumentName = \"Strings\"" swap subseq? not ]
  [ "instrumentName = \"Vn1\"" swap subseq? ] tri
  [ e4 q , ] voice 1array treble-staff
  [ g3 q , ] voice 1array bass-staff 2array brace-group
  1array <score> >lilypond
  "SystemStartBrace" swap subseq?
  [ e4 q , ] voice 1array treble-staff
  [ g3 q , ] voice 1array bass-staff 2array choir-group
  1array <score> >lilypond
  "\\new ChoirStaff" swap subseq? ] unit-test

{ t }
[ [ c4 q , ] voice 1array treble-staff
  [ e4 q , ] voice 1array treble-staff
  2array f f make-ensemble-group 1array <score> >lilypond
  "\\new ChoirStaff \\with { systemStartDelimiter = #'SystemStartBar }"
  swap subseq? ] unit-test

! rehearsal marks: automatic, letter, number, on a rest
{ "\\mark \\default c'4 | \\mark \\markup { \\bold \"B\" } d'4 | \\mark \\markup { \\bold \"12\" } e'4 | \\mark \\default r4" }
[ [ c4 q rehearsal , barline , d4 q "B" rehearsal-mark ,
    barline , e4 q 12 rehearsal-mark , barline ,
    r q rehearsal , ] voice >lilypond ] unit-test

! parenthesized accidental: override plus forced print,
! cautionary combination keeps ?, chord head tweak
{ t t t }
[ [ fis4 q parenthesized-accidental , ] voice >lilypond
  "\\once \\override Accidental.parenthesized = ##t fis'!4"
  swap subseq?
  [ fis4 q cautionary-accidental
      parenthesized-accidental , ] voice >lilypond
  "fis'?4" swap subseq?
  [ [ fis4 parenthesized-accidental , a4 , ]
    cmn-raw chord q , ] voice >lilypond
  "<\\tweak Accidental.parenthesized ##t fis'! a'>4"
  swap subseq? ] unit-test

! notehead changes on a note and chord heads
{ t t t t }
[ [ c4 q "x" notehead , d4 q "diamond" notehead ,
    e4 q "harmonic" notehead , f4 q "normal" notehead , ]
  voice >lilypond
  dup "\\tweak NoteHead.style #'cross c'4" swap subseq?
  swap dup "\\tweak NoteHead.style #'diamond d'4"
  swap subseq?
  swap dup "\\tweak NoteHead.style #'harmonic e'4"
  swap subseq?
  swap "\\tweak NoteHead.style #'default f'4"
  swap subseq? ] unit-test

{ t }
[ [ [ c4 "x" notehead , e4 "diamond" notehead , ]
    cmn-raw chord q , ] voice >lilypond
  "<\\tweak NoteHead.style #'cross c' \\tweak NoteHead.style #'diamond e'>4"
  swap subseq? ] unit-test

! a rehearsal mark on a whole-bar rest breaks
! multi-measure rest compression at that bar
{ t t }
[ [ r w , barline , r w , barline , r w rehearsal ,
    barline , r w , barline , r w , ] voice
  1array treble-staff 1array <score> score-compress-rests
  >lilypond
  dup "R1*2" swap subseq?
  swap "\\mark \\default r1" swap subseq? ] unit-test

USING: music.notation.percussion ;
{ t } [ [ kick q , snare e , ] voice 1array
        percussion-staff 1array <score> >lilypond
        "\\new DrumStaff" swap subseq? ] unit-test
{ t } [ [ kick q , snare e , ] voice 1array
        percussion-staff 1array <score> >lilypond
        "\\drummode" swap subseq? ] unit-test
{ t } [ [ snare q drum-roll , ] cmn >lilypond
        ":32" swap subseq? ] unit-test
{ t } [ [ tamtam w , ] cmn >lilypond
        "tamtam" swap subseq? ] unit-test
