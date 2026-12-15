! Mendelssohn "Venetianisches Gondellied" (Venetian
! Gondola Song), Op. 19 No. 6, the complete piece: the
! keyboard companion of the sixth real-piece validation
! of music.notation, after the Schubert song. G minor,
! 6/8, 46 bars, three voices on the grand staff: the
! melody in thirds and sixths, an accompaniment voice
! that begins on the bass staff, moves to the treble
! staff at bar 11 and back at bar 40 (cross-staff), and
! the bass. It exercises what the song did not: pedal
! spans (bars 22-23, and "sempre Ped." from bar 34 to
! the end, left open in the source), the cross-staff
! voice, hairpins against dynamics and sfz, accents,
! staccato, phrase slurs, and the tempo word "Andante
! sostenuto." (no metronome mark in the source; the
! MIDI file is written at quarter = 132, a dotted-
! quarter 44 performance tempo, not printed). There
! are no ornaments in the piece.
!
! Source: Mutopia Project edition by Ryan Prince
! (Mutopia-2009/06/12-1679, CC BY 3.0 typesetting),
! from Breitkopf & Haertel (1874-77); the composition
! is public domain.
!   https://www.mutopiaproject.org/ftp/
!     Mendelssohn-BartholdyF/O19/
!     Lieder-ohne-Worte-Venetianisches-Gondellied-Op19-No6/
!     Lieder-ohne-Worte-Venetianisches-Gondellied-Op19-No6.ly
! The voices below are authored in the notation DSL
! from that .ly file (relative octaves resolved,
! spelling as printed, including the bis3 of bar 14).
! Every pitch, onset and written duration was checked
! note for note against a MIDI rendering of the three
! Mutopia voices rendered separately (a check against
! the edition's data, not against the Breitkopf scan):
! melody 200, accompaniment 156, bass 244 sounding
! events in the rendering, 600 in all. The expected
! tables below are that rendering in
! { onset-beats midi beats } form, with two accountings
! written out: staccato notes (which the rendering
! halves) carry their written durations, and the bass
! chord of bar 14, <bis c> in the source, whose two
! heads sound the same pitch and merge in the
! rendering, is listed twice, so the bass table has
! 245 events and the piece 601. (Rendering the whole
! grand staff at once merges eleven further unisons
! between voices, 589 events.)
!
! Tuning: G tonic, triadic table anchored at
! G4 = 3/2, so A4 = 5/3 and the MIDI anchor is
! A4 = 440 exactly. The tonic chord G Bb D is exact
! (1 : 6/5 : 3/2 above G); the dominant D F# A carries
! the table's comma placement, as in the Schubert.
!
! Marks as printed, with these normalizations where
! the model has no form for the source's engraving:
! stem direction is per voice here (melody and
! accompaniment stem-up, bass stem-down) where the
! source changes stems mid-voice; pitched rests print
! at the default position; the scaled durations
! d4*1/2 (bar 15) and b4*1/2 rest (bar 46) print as
! plain eighths; the whiteout markups (cantabile,
! sfz, dim., sempre Ped.) print as plain text, the
! sfz as a dynamic mark; the bold tempo word prints
! as plain text; and two stray beam-ends in bass
! bar 35, which LilyPond ignores, are dropped so the
! bar beams automatically. The sempre pedal is left
! open exactly as in the source; validation allows a
! pedal span to stay open to the end of a voice, and
! the MIDI layer releases it there.
!
! Run from the repo root:
!   factor -roots=$PWD \
!     examples/mendelssohn-gondellied-notation.factor
! Prints the LilyPond score and the MATCH verdicts:
! per-voice sounding against the tables, validation
! clean, MusicXML and emit round-trips, and the
! just-intonation MIDI readback with staccato
! shortening and the two final fermatas accounted,
! plus the pedal CC64 events decoded from the file.
! Also writes the LilyPond source, MusicXML and MIDI
! to ~/workspace/your_files/.
USING: accessors arrays assocs combinators eval io
       io.encodings.utf8 io.files kernel locals make math
       math.functions math.parser midi
       music.midi music.notation music.notation.emit
       music.notation.from-musicxml
       music.notation.lilypond music.notation.midi
       music.notation.model music.notation.musicxml
       music.notation.pitches music.notation.sounding
       music.notation.tuning
       prettyprint sequences sets sorting vectors vocabs words ;
IN: mendelssohn-gondellied.notation

! --- the voices, authored under a G tonic ---

: melody-voice ( -- voice )
    g4 [ [ spacer h. "Andante sostenuto." text-above piano , barline ,
      spacer h. , barline ,
      d4 q. cresc-start , f4 forced-accidental tie sfz dim-start ,
      barline ,
      f4 q. dim-end , ees4 , barline ,
      d4 q. piano tie , d4 q , r e , barline ,
      spacer h. , barline ,
      r q , r e , r q , [ bes4 , d5 ,
      ] cmn-raw chord e phrase-slur-start "cantabile" text-below ,
      barline ,
      [ a4 , c5 , ] cmn-raw chord q , [ g4 , bes4 , ] cmn-raw chord e ,
      [ fis4 , a4 , ] cmn-raw chord q phrase-slur-end , [ a4 , c5 ,
      ] cmn-raw chord e phrase-slur-start , barline ,
      [ d4 , bes4 , ] cmn-raw chord q , [ c4 , a4 , ] cmn-raw chord e ,
      [ bes3 , g4 , ] cmn-raw chord q phrase-slur-end , d4 e ,
      barline ,
      [ c4 , ees4 , ] cmn-raw chord q , [ c4 , ees4 ,
      ] cmn-raw chord e , [ c4 , ees4 ,
      ] cmn-raw chord s beam-start slur-start , [ d4 , f4 ,
      ] cmn-raw chord slur-end , [ ees4 , g4 ,
      ] cmn-raw chord e staccato , [ c4 , ees4 ,
      ] cmn-raw chord staccato beam-end , barline ,
      spacer q. , r q , [ bes4 , d5 ,
      ] cmn-raw chord e phrase-slur-start piano , barline ,
      [ a4 , c5 , ] cmn-raw chord q , [ g4 , bes4 , ] cmn-raw chord e ,
      [ fis4 , a4 , ] cmn-raw chord q phrase-slur-end , [ a4 , c5 ,
      ] cmn-raw chord e phrase-slur-start , barline ,
      [ d4 , bes4 , ] cmn-raw chord q , [ c4 , a4 , ] cmn-raw chord e ,
      [ bes3 , g4 , ] cmn-raw chord phrase-slur-end beam-start ,
      g4 phrase-slur-start , a4 beam-end , barline ,
      bes4 e cresc-start beam-start , cis5 , d5 beam-end , [ cis5 ,
      f5 , ] cmn-raw chord accent beam-start , e5 ,
      d5 beam-end phrase-slur-end , barline ,
      [ d5 , a5 , ] cmn-raw chord q cresc-end phrase-slur-start sfz ,
      f5 e dim-start , d5 phrase-slur-end , spacer dim-end ,
      a4 phrase-slur-start "dim." text-below , barline ,
      bes4 e beam-start , [ e4 , cis5 , ] cmn-raw chord , [ f4 , d5 ,
      ] cmn-raw chord beam-end , [ a4 , f5 ,
      ] cmn-raw chord piano beam-start , [ g4 , e5 , ] cmn-raw chord ,
      [ f4 , d5 , ] cmn-raw chord beam-end phrase-slur-end , barline ,
      [ f4 tie , d5 tie , ] cmn-raw chord q. , [ f4 , d5 ,
      ] cmn-raw chord e , r , d5 , barline ,
      f5 q phrase-slur-start , d5 e , c5 q , b4 e phrase-slur-end ,
      barline ,
      c5 q phrase-slur-start , g4 e , aes4 q accent ,
      b4 e phrase-slur-end , barline ,
      c5 q phrase-slur-start , g4 e , aes4 q accent ,
      b4 e phrase-slur-end , barline ,
      c5 q. tie , c5 e , r , c5 , barline ,
      ees5 q pp , a4 e , ees5 q , a4 e , barline ,
      ees5 q. tie , ees5 q phrase-slur-start , d5 e , barline ,
      c5 q , bes4 e , a4 beam-start , bes4 ,
      g4 beam-end phrase-slur-end , barline ,
      [ d4 , fis4 , a4 , d5 ,
      ] cmn-raw chord e cresc-start beam-start ,
      d5 staccato phrase-slur-start , d5 staccato beam-end ,
      d5 dim-start staccato beam-start , d5 staccato ,
      d5 staccato beam-end dim-end phrase-slur-end , barline ,
      d5 e staccato piano phrase-slur-start beam-start ,
      bes4 staccato , ees5 staccato beam-end phrase-slur-end ,
      d5 q phrase-slur-start , g5 e phrase-slur-end , barline ,
      d5 e staccato phrase-slur-start beam-start , bes4 staccato ,
      ees5 staccato beam-end phrase-slur-end , d5 q phrase-slur-start ,
      g5 e phrase-slur-end , barline ,
      d5 e staccato phrase-slur-start beam-start , c5 staccato ,
      bes4 staccato beam-end phrase-slur-end , a4 q , a4 e , barline ,
      d5 q , a4 e , c5 q , bes4 e , barline ,
      d5 e staccato phrase-slur-start beam-start , bes4 staccato ,
      ees5 staccato beam-end phrase-slur-end , d5 q phrase-slur-start ,
      g5 e phrase-slur-end , barline ,
      d5 e staccato phrase-slur-start beam-start , bes4 staccato ,
      ees5 staccato beam-end phrase-slur-end , d5 q , g5 e tie sfz ,
      barline ,
      g5 e beam-start , g5 staccato phrase-slur-start ,
      ees5 staccato beam-end , d5 staccato beam-start , ees5 staccato ,
      c5 staccato beam-end , barline ,
      bes4 e forced-accidental staccato beam-start , c5 staccato ,
      a4 staccato beam-end , g4 staccato beam-start ,
      a4 staccato piano , [ c4 , d4 , fis4 ,
      ] cmn-raw chord staccato beam-end phrase-slur-end , barline ,
      [ bes3 , d4 , g4 , ] cmn-raw chord e pedal-start , r , r , r q ,
      [ bes4 , d5 , ] cmn-raw chord e mf phrase-slur-start , barline ,
      [ a4 , c5 , ] cmn-raw chord q , [ g4 , bes4 , ] cmn-raw chord e ,
      [ fis4 , a4 , ] cmn-raw chord q , [ ees4 , c5 ,
      ] cmn-raw chord e phrase-slur-end "sempre Ped." text-below ,
      barline ,
      [ d4 , bes4 , ] cmn-raw chord q , [ d5 , d6 , ] cmn-raw chord e ,
      [ d5 , d6 , ] cmn-raw chord q , [ d4 , bes4 ,
      ] cmn-raw chord e phrase-slur-start "dim." text-above , barline ,
      [ c4 , a4 , ] cmn-raw chord q , [ bes3 , g4 , ] cmn-raw chord e ,
      [ a3 , fis4 , ] cmn-raw chord q , [ fis4 , a4 ,
      ] cmn-raw chord e phrase-slur-end , barline ,
      [ d4 , g4 , ] cmn-raw chord q pp , [ d5 , d6 ,
      ] cmn-raw chord e , [ d5 , d6 , ] cmn-raw chord q , [ d4 , bes4 ,
      ] cmn-raw chord e , barline ,
      g4 q , [ d5 , d6 , ] cmn-raw chord e , [ d5 , d6 ,
      ] cmn-raw chord q , r e , barline ,
      r q , r e , f4 q. forced-accidental pp tie , barline ,
      f4 q. dim-start phrase-slur-start , ees4 dim-end , barline ,
      d4 q. phrase-slur-end tie , d4 q , r e , barline ,
      spacer h. , barline ,
      spacer q. , d4 tie , barline ,
      d4 e , r , r , d4 q. tie , barline ,
      d4 e , r , r , r , spacer fermata , r ,
    ] voice ] with-tonic stem-up ;

: accompaniment-voice ( -- voice )
    g4 [ [ 1 staff-change , r e , [ g3 , bes3 ,
      ] cmn-raw chord slur-start beam-start , d3 beam-end slur-end ,
      r , [ g3 , bes3 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , barline ,
      r e , [ g3 , bes3 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , r , [ g3 , a3 , c4 ,
      ] cmn-raw chord slur-start beam-start , ees3 beam-end slur-end ,
      barline ,
      r e , [ g3 , bes3 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , r , [ a3 , c4 ,
      ] cmn-raw chord slur-start beam-start , f3 beam-end slur-end ,
      barline ,
      r e , [ bes3 , d4 , ] cmn-raw chord slur-start beam-start ,
      f3 beam-end slur-end , r , [ g3 , c4 ,
      ] cmn-raw chord slur-start beam-start , ees3 beam-end slur-end ,
      barline ,
      r e , [ g3 , bes3 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , r , [ g3 , bes3 ,
      ] cmn-raw chord slur-start beam-start , d3 beam-end slur-end ,
      barline ,
      r e , [ a3 , c4 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , r , [ fis3 , a3 ,
      ] cmn-raw chord slur-start beam-start , d3 beam-end slur-end ,
      barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      0 staff-change , d4 h. accent tie , barline ,
      d4 h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      r e , f4 beam-start , g4 beam-end , r , f4 beam-start ,
      g4 beam-end , barline ,
      c5 e beam-start , [ c4 , ees4 , ] cmn-raw chord , g4 beam-end ,
      aes4 beam-start , [ d4 , f4 , ] cmn-raw chord , b4 beam-end ,
      barline ,
      c5 e beam-start , [ c4 , ees4 , ] cmn-raw chord , g4 beam-end ,
      aes4 beam-start , [ d4 , f4 , ] cmn-raw chord , b4 beam-end ,
      barline ,
      r e , ees4 beam-start slur-start , g4 slur-end beam-end , r ,
      ees4 beam-start slur-start , g4 slur-end beam-end , barline ,
      ees5 e pedal-start beam-start , ees4 , fis4 beam-end ,
      ees5 beam-start , ees4 , fis4 beam-end , barline ,
      r e , ees4 beam-start , [ fis4 , a4 , ] cmn-raw chord beam-end ,
      r , ees4 beam-start , a4 beam-end pedal-end , barline ,
      r e , d4 beam-start , g4 beam-end , r , cis4 beam-start ,
      g4 beam-end , barline ,
      spacer h. , barline ,
      r e , [ d4 , g4 , ] cmn-raw chord staccato beam-start ,
      fis4 staccato beam-end , r , [ g4 , bes4 ,
      ] cmn-raw chord staccato beam-start , [ bes4 , d5 ,
      ] cmn-raw chord staccato beam-end , barline ,
      r e , [ d4 , g4 , ] cmn-raw chord beam-start , [ fis4 , c5 ,
      ] cmn-raw chord beam-end , r , [ g4 , bes4 ,
      ] cmn-raw chord beam-start , [ bes4 , d5 ,
      ] cmn-raw chord beam-end , barline ,
      r e , [ d4 , g4 , ] cmn-raw chord beam-start , [ d4 , g4 ,
      ] cmn-raw chord beam-end , r , [ ees4 , g4 ,
      ] cmn-raw chord beam-start , [ ees4 , g4 ,
      ] cmn-raw chord beam-end , barline ,
      r e , [ d4 , fis4 , ] cmn-raw chord beam-start , [ d4 , fis4 ,
      ] cmn-raw chord beam-end , r , [ d4 , a4 ,
      ] cmn-raw chord beam-start , [ d4 , g4 ,
      ] cmn-raw chord beam-end , barline ,
      r e , [ d4 , g4 , ] cmn-raw chord beam-start , [ fis4 , c5 ,
      ] cmn-raw chord beam-end , r , [ g4 , bes4 ,
      ] cmn-raw chord beam-start , [ bes4 , d5 ,
      ] cmn-raw chord beam-end , barline ,
      r e , [ d4 , g4 , ] cmn-raw chord staccato beam-start , [ fis4 ,
      c5 , ] cmn-raw chord staccato beam-end , r , [ g4 , b4 ,
      ] cmn-raw chord beam-start , [ b4 , d5 , f5 forced-accidental ,
      ] cmn-raw chord beam-end , barline ,
      [ c5 , ees5 , ] cmn-raw chord e , r "dim." text-below , r ,
      spacer q. , barline ,
      r e , g4 beam-start , ees4 beam-end , spacer q. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      spacer h. , barline ,
      1 staff-change , spacer q. , r e , [ a3 , c4 ,
      ] cmn-raw chord slur-start beam-start , f3 beam-end slur-end ,
      barline ,
      r e , [ bes3 , d4 , ] cmn-raw chord slur-start beam-start ,
      f3 beam-end slur-end , r , [ g3 , c4 ,
      ] cmn-raw chord slur-start beam-start , ees3 beam-end slur-end ,
      barline ,
      r e , [ g3 , bes3 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , r , [ g3 , bes3 ,
      ] cmn-raw chord slur-start beam-start , d3 beam-end slur-end ,
      barline ,
      r e , [ a3 , c4 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , r , [ fis3 , a3 ,
      ] cmn-raw chord slur-start beam-start , d3 slur-end beam-end ,
      barline ,
      r e , [ g3 , bes3 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , r q , r e , barline ,
      r e , [ g3 , bes3 , ] cmn-raw chord slur-start beam-start ,
      d3 beam-end slur-end , r q , r e , barline ,
      spacer h. , barline ,
    ] voice ] with-tonic stem-up ;

: bass-voice ( -- voice )
    g4 [ [ g2 q , r e , g2 q , r e , barline ,
      g2 q , r e , g2 q , r e , barline ,
      [ g1 , g2 , ] cmn-raw chord q , r e , [ f1 , f2 ,
      ] cmn-raw chord q , r e , barline ,
      [ bes1 , bes2 , ] cmn-raw chord q , r e , [ c2 , c3 ,
      ] cmn-raw chord q , r e , barline ,
      d2 q , r e , d2 q , r e , barline ,
      d2 q , r e , d2 q , r e , barline ,
      g2 e beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ g3 , bes3 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      g2 e beam-start , [ a3 , c4 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ a3 , c4 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      g2 e beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ g3 , bes3 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      g2 e beam-start , g3 slur-start , ees3 slur-end beam-end ,
      g2 beam-start , [ g3 , c4 , ] cmn-raw chord slur-start ,
      ees3 slur-end beam-end , barline ,
      g2 e beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ g3 , bes3 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      g2 e beam-start , [ a3 , c4 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ a3 , c4 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      g2 e beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , g3 slur-start ,
      d3 slur-end beam-end , barline ,
      g2 e beam-start , [ bes3 , d4 , ] cmn-raw chord slur-start ,
      g3 slur-end beam-end , g2 beam-start , [ bis3 , c4 ,
      ] cmn-raw chord slur-start , g3 slur-end beam-end , barline ,
      f2 e staccato beam-start , [ a3 , d4 ,
      ] cmn-raw chord slur-start , f3 slur-end beam-end ,
      f2 staccato beam-start , [ a3 , d4 , ] cmn-raw chord slur-start ,
      f3 slur-end beam-end , barline ,
      g2 e beam-start , [ bes3 , d4 , ] cmn-raw chord slur-start ,
      g3 slur-end beam-end , a2 beam-start , cis4 slur-start ,
      a3 slur-end beam-end , barline ,
      d3 e beam-start , [ a3 , d4 , ] cmn-raw chord slur-start ,
      f3 slur-end beam-end , d3 beam-start , [ a3 , d4 ,
      ] cmn-raw chord slur-start , f3 slur-end beam-end , barline ,
      g2 e beam-start , [ g3 , b3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ g3 , b3 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      c2 e beam-start , g3 slur-start , ees3 slur-end beam-end ,
      c3 beam-start , [ f3 , aes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , barline ,
      c2 e beam-start , g3 slur-start , ees3 slur-end beam-end ,
      c3 beam-start , [ f3 , aes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , barline ,
      c2 e beam-start , [ ees3 , g3 , ] cmn-raw chord slur-start ,
      c3 slur-end beam-end , c2 beam-start , [ ees3 , g3 ,
      ] cmn-raw chord slur-start , c3 slur-end beam-end , barline ,
      fis2 e staccato beam-start , [ ees3 , a3 ,
      ] cmn-raw chord slur-start , c3 slur-end beam-end ,
      fis2 staccato beam-start , [ ees3 , a3 ,
      ] cmn-raw chord slur-start , c3 slur-end beam-end , barline ,
      fis2 e staccato beam-start , [ ees3 , a3 ,
      ] cmn-raw chord slur-start , c3 slur-end beam-end ,
      fis2 staccato beam-start , [ ees3 , a3 ,
      ] cmn-raw chord slur-start , c3 slur-end beam-end , barline ,
      g2 e beam-start , [ d3 , g3 , ] cmn-raw chord slur-start ,
      bes2 slur-end beam-end , ees2 beam-start , [ g3 , bes3 ,
      ] cmn-raw chord slur-start , ees3 slur-end beam-end , barline ,
      d2 q , r e , r q , r e , barline ,
      [ g1 , g2 , ] cmn-raw chord e , r , r , r q , r e , barline ,
      [ g1 , g2 , ] cmn-raw chord e , r , r , r q , r e , barline ,
      [ bes1 , bes2 , ] cmn-raw chord e , r , r , [ c2 , c3 ,
      ] cmn-raw chord , r , r , barline ,
      [ d2 , d3 , ] cmn-raw chord e , r , r , [ g2 , g3 ,
      ] cmn-raw chord , r , r , barline ,
      [ g1 , g2 , ] cmn-raw chord e , r , r , r q , r e , barline ,
      [ g2 , g3 , ] cmn-raw chord e , r , r , r q , r e , barline ,
      [ c2 , c3 , ] cmn-raw chord e , r , r , r ,
      g4 staccato phrase-slur-start beam-start ,
      ees4 staccato beam-end , barline ,
      d4 e staccato beam-start , ees4 staccato , c4 staccato beam-end ,
      d4 phrase-slur-end , r , d3 slur-start , barline ,
      g2 e slur-end beam-start , [ g3 , bes3 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end ,
      g2 beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , barline ,
      g2 e , [ a3 , c4 , ] cmn-raw chord slur-start , d3 slur-end ,
      g2 , [ a3 , c4 , ] cmn-raw chord slur-start , d3 slur-end ,
      barline ,
      g2 e beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ g3 , bes3 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      g2 e beam-start , g3 slur-start , d3 slur-end beam-end ,
      g2 beam-start , [ c4 , d4 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , barline ,
      g2 e beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ g3 , bes3 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      g2 e beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , g2 beam-start , [ g3 , bes3 ,
      ] cmn-raw chord slur-start , d3 slur-end beam-end , barline ,
      g2 e beam-start , [ g3 , bes3 , ] cmn-raw chord slur-start ,
      d3 slur-end beam-end , [ f1 , f2 , ] cmn-raw chord q , r e ,
      barline ,
      [ bes1 , bes2 , ] cmn-raw chord q , r e , [ c2 , c3 ,
      ] cmn-raw chord q , r e , barline ,
      d2 q , r e , d2 q , r e , barline ,
      d2 q , r e , d2 q , r e , barline ,
      g1 q , r e , r q , r e , barline ,
      g1 q , r e , r q , r e , barline ,
      g1 h. fermata , barline ,
    ] voice ] with-tonic stem-down ;

: piece ( -- score )
    melody-voice accompaniment-voice 2array treble-staff
    bass-voice 1array bass-staff
    2array piano-staff "Piano" named 1array <score>
    g4 >>tonic "minor" >>mode { 6 8 } >>time
    "Lieder ohne Worte" score-title
    "Venetianisches Gondellied" score-subtitle
    "F. Mendelssohn-Bartholdy" score-composer
    "Op.19 No.6" score-opus ;

! --- expected events: { onset-beats midi beats } from
! the source rendering, accounted as in the header ---

: melody-expected ( -- events )
    {
      { 6 62 3/2 } { 15/2 65 3 } { 21/2 63 3/2 } { 12 62 5/2 }
      { 41/2 70 1/2 } { 41/2 74 1/2 } { 21 69 1 } { 21 72 1 }
      { 22 67 1/2 } { 22 70 1/2 } { 45/2 66 1 } { 45/2 69 1 }
      { 47/2 69 1/2 } { 47/2 72 1/2 } { 24 62 1 } { 24 70 1 }
      { 25 60 1/2 } { 25 69 1/2 } { 51/2 58 1 } { 51/2 67 1 }
      { 53/2 62 1/2 } { 27 60 1 } { 27 63 1 } { 28 60 1/2 }
      { 28 63 1/2 } { 57/2 60 1/4 } { 57/2 63 1/4 } { 115/4 62 1/4 }
      { 115/4 65 1/4 } { 29 63 1/2 } { 29 67 1/2 } { 59/2 60 1/2 }
      { 59/2 63 1/2 } { 65/2 70 1/2 } { 65/2 74 1/2 } { 33 69 1 }
      { 33 72 1 } { 34 67 1/2 } { 34 70 1/2 } { 69/2 66 1 }
      { 69/2 69 1 } { 71/2 69 1/2 } { 71/2 72 1/2 } { 36 62 1 }
      { 36 70 1 } { 37 60 1/2 } { 37 69 1/2 } { 75/2 58 1/2 }
      { 75/2 67 1/2 } { 38 67 1/2 } { 77/2 69 1/2 } { 39 70 1/2 }
      { 79/2 73 1/2 } { 40 74 1/2 } { 81/2 73 1/2 } { 81/2 77 1/2 }
      { 41 76 1/2 } { 83/2 74 1/2 } { 42 74 1 } { 42 81 1 }
      { 43 77 1/2 } { 87/2 74 1/2 } { 89/2 69 1/2 } { 45 70 1/2 }
      { 91/2 64 1/2 } { 91/2 73 1/2 } { 46 65 1/2 } { 46 74 1/2 }
      { 93/2 69 1/2 } { 93/2 77 1/2 } { 47 67 1/2 } { 47 76 1/2 }
      { 95/2 65 1/2 } { 95/2 74 1/2 } { 48 65 2 } { 48 74 2 }
      { 101/2 74 1/2 } { 51 77 1 } { 52 74 1/2 } { 105/2 72 1 }
      { 107/2 71 1/2 } { 54 72 1 } { 55 67 1/2 } { 111/2 68 1 }
      { 113/2 71 1/2 } { 57 72 1 } { 58 67 1/2 } { 117/2 68 1 }
      { 119/2 71 1/2 } { 60 72 2 } { 125/2 72 1/2 } { 63 75 1 }
      { 64 69 1/2 } { 129/2 75 1 } { 131/2 69 1/2 } { 66 75 5/2 }
      { 137/2 74 1/2 } { 69 72 1 } { 70 70 1/2 } { 141/2 69 1/2 }
      { 71 70 1/2 } { 143/2 67 1/2 } { 72 62 1/2 } { 72 66 1/2 }
      { 72 69 1/2 } { 72 74 1/2 } { 145/2 74 1/2 } { 73 74 1/2 }
      { 147/2 74 1/2 } { 74 74 1/2 } { 149/2 74 1/2 } { 75 74 1/2 }
      { 151/2 70 1/2 } { 76 75 1/2 } { 153/2 74 1 } { 155/2 79 1/2 }
      { 78 74 1/2 } { 157/2 70 1/2 } { 79 75 1/2 } { 159/2 74 1 }
      { 161/2 79 1/2 } { 81 74 1/2 } { 163/2 72 1/2 } { 82 70 1/2 }
      { 165/2 69 1 } { 167/2 69 1/2 } { 84 74 1 } { 85 69 1/2 }
      { 171/2 72 1 } { 173/2 70 1/2 } { 87 74 1/2 } { 175/2 70 1/2 }
      { 88 75 1/2 } { 177/2 74 1 } { 179/2 79 1/2 } { 90 74 1/2 }
      { 181/2 70 1/2 } { 91 75 1/2 } { 183/2 74 1 } { 185/2 79 1 }
      { 187/2 79 1/2 } { 94 75 1/2 } { 189/2 74 1/2 } { 95 75 1/2 }
      { 191/2 72 1/2 } { 96 70 1/2 } { 193/2 72 1/2 } { 97 69 1/2 }
      { 195/2 67 1/2 } { 98 69 1/2 } { 197/2 60 1/2 } { 197/2 62 1/2 }
      { 197/2 66 1/2 } { 99 58 1/2 } { 99 62 1/2 } { 99 67 1/2 }
      { 203/2 70 1/2 } { 203/2 74 1/2 } { 102 69 1 } { 102 72 1 }
      { 103 67 1/2 } { 103 70 1/2 } { 207/2 66 1 } { 207/2 69 1 }
      { 209/2 63 1/2 } { 209/2 72 1/2 } { 105 62 1 } { 105 70 1 }
      { 106 74 1/2 } { 106 86 1/2 } { 213/2 74 1 } { 213/2 86 1 }
      { 215/2 62 1/2 } { 215/2 70 1/2 } { 108 60 1 } { 108 69 1 }
      { 109 58 1/2 } { 109 67 1/2 } { 219/2 57 1 } { 219/2 66 1 }
      { 221/2 66 1/2 } { 221/2 69 1/2 } { 111 62 1 } { 111 67 1 }
      { 112 74 1/2 } { 112 86 1/2 } { 225/2 74 1 } { 225/2 86 1 }
      { 227/2 62 1/2 } { 227/2 70 1/2 } { 114 67 1 } { 115 74 1/2 }
      { 115 86 1/2 } { 231/2 74 1 } { 231/2 86 1 } { 237/2 65 3 }
      { 243/2 63 3/2 } { 123 62 5/2 } { 261/2 62 2 } { 267/2 62 2 }
    } ;

: accompaniment-expected ( -- events )
    {
      { 1/2 55 1/2 } { 1/2 58 1/2 } { 1 50 1/2 } { 2 55 1/2 }
      { 2 58 1/2 } { 5/2 50 1/2 } { 7/2 55 1/2 } { 7/2 58 1/2 }
      { 4 50 1/2 } { 5 55 1/2 } { 5 57 1/2 } { 5 60 1/2 }
      { 11/2 51 1/2 } { 13/2 55 1/2 } { 13/2 58 1/2 } { 7 50 1/2 }
      { 8 57 1/2 } { 8 60 1/2 } { 17/2 53 1/2 } { 19/2 58 1/2 }
      { 19/2 62 1/2 } { 10 53 1/2 } { 11 55 1/2 } { 11 60 1/2 }
      { 23/2 51 1/2 } { 25/2 55 1/2 } { 25/2 58 1/2 } { 13 50 1/2 }
      { 14 55 1/2 } { 14 58 1/2 } { 29/2 50 1/2 } { 31/2 57 1/2 }
      { 31/2 60 1/2 } { 16 50 1/2 } { 17 54 1/2 } { 17 57 1/2 }
      { 35/2 50 1/2 } { 30 62 6 } { 103/2 65 1/2 } { 52 67 1/2 }
      { 53 65 1/2 } { 107/2 67 1/2 } { 54 72 1/2 } { 109/2 60 1/2 }
      { 109/2 63 1/2 } { 55 67 1/2 } { 111/2 68 1/2 } { 56 62 1/2 }
      { 56 65 1/2 } { 113/2 71 1/2 } { 57 72 1/2 } { 115/2 60 1/2 }
      { 115/2 63 1/2 } { 58 67 1/2 } { 117/2 68 1/2 } { 59 62 1/2 }
      { 59 65 1/2 } { 119/2 71 1/2 } { 121/2 63 1/2 } { 61 67 1/2 }
      { 62 63 1/2 } { 125/2 67 1/2 } { 63 75 1/2 } { 127/2 63 1/2 }
      { 64 66 1/2 } { 129/2 75 1/2 } { 65 63 1/2 } { 131/2 66 1/2 }
      { 133/2 63 1/2 } { 67 66 1/2 } { 67 69 1/2 } { 68 63 1/2 }
      { 137/2 69 1/2 } { 139/2 62 1/2 } { 70 67 1/2 } { 71 61 1/2 }
      { 143/2 67 1/2 } { 151/2 62 1/2 } { 151/2 67 1/2 } { 76 66 1/2 }
      { 77 67 1/2 } { 77 70 1/2 } { 155/2 70 1/2 } { 155/2 74 1/2 }
      { 157/2 62 1/2 } { 157/2 67 1/2 } { 79 66 1/2 } { 79 72 1/2 }
      { 80 67 1/2 } { 80 70 1/2 } { 161/2 70 1/2 } { 161/2 74 1/2 }
      { 163/2 62 1/2 } { 163/2 67 1/2 } { 82 62 1/2 } { 82 67 1/2 }
      { 83 63 1/2 } { 83 67 1/2 } { 167/2 63 1/2 } { 167/2 67 1/2 }
      { 169/2 62 1/2 } { 169/2 66 1/2 } { 85 62 1/2 } { 85 66 1/2 }
      { 86 62 1/2 } { 86 69 1/2 } { 173/2 62 1/2 } { 173/2 67 1/2 }
      { 175/2 62 1/2 } { 175/2 67 1/2 } { 88 66 1/2 } { 88 72 1/2 }
      { 89 67 1/2 } { 89 70 1/2 } { 179/2 70 1/2 } { 179/2 74 1/2 }
      { 181/2 62 1/2 } { 181/2 67 1/2 } { 91 66 1/2 } { 91 72 1/2 }
      { 92 67 1/2 } { 92 71 1/2 } { 185/2 71 1/2 } { 185/2 74 1/2 }
      { 185/2 77 1/2 } { 93 72 1/2 } { 93 75 1/2 } { 193/2 67 1/2 }
      { 97 63 1/2 } { 119 57 1/2 } { 119 60 1/2 } { 239/2 53 1/2 }
      { 241/2 58 1/2 } { 241/2 62 1/2 } { 121 53 1/2 } { 122 55 1/2 }
      { 122 60 1/2 } { 245/2 51 1/2 } { 247/2 55 1/2 } { 247/2 58 1/2 }
      { 124 50 1/2 } { 125 55 1/2 } { 125 58 1/2 } { 251/2 50 1/2 }
      { 253/2 57 1/2 } { 253/2 60 1/2 } { 127 50 1/2 } { 128 54 1/2 }
      { 128 57 1/2 } { 257/2 50 1/2 } { 259/2 55 1/2 } { 259/2 58 1/2 }
      { 130 50 1/2 } { 265/2 55 1/2 } { 265/2 58 1/2 } { 133 50 1/2 }
    } ;

: bass-expected ( -- events )
    {
      { 0 43 1 } { 3/2 43 1 } { 3 43 1 } { 9/2 43 1 }
      { 6 31 1 } { 6 43 1 } { 15/2 29 1 } { 15/2 41 1 }
      { 9 34 1 } { 9 46 1 } { 21/2 36 1 } { 21/2 48 1 }
      { 12 38 1 } { 27/2 38 1 } { 15 38 1 } { 33/2 38 1 }
      { 18 43 1/2 } { 37/2 55 1/2 } { 37/2 58 1/2 } { 19 50 1/2 }
      { 39/2 43 1/2 } { 20 55 1/2 } { 20 58 1/2 } { 41/2 50 1/2 }
      { 21 43 1/2 } { 43/2 57 1/2 } { 43/2 60 1/2 } { 22 50 1/2 }
      { 45/2 43 1/2 } { 23 57 1/2 } { 23 60 1/2 } { 47/2 50 1/2 }
      { 24 43 1/2 } { 49/2 55 1/2 } { 49/2 58 1/2 } { 25 50 1/2 }
      { 51/2 43 1/2 } { 26 55 1/2 } { 26 58 1/2 } { 53/2 50 1/2 }
      { 27 43 1/2 } { 55/2 55 1/2 } { 28 51 1/2 } { 57/2 43 1/2 }
      { 29 55 1/2 } { 29 60 1/2 } { 59/2 51 1/2 } { 30 43 1/2 }
      { 61/2 55 1/2 } { 61/2 58 1/2 } { 31 50 1/2 } { 63/2 43 1/2 }
      { 32 55 1/2 } { 32 58 1/2 } { 65/2 50 1/2 } { 33 43 1/2 }
      { 67/2 57 1/2 } { 67/2 60 1/2 } { 34 50 1/2 } { 69/2 43 1/2 }
      { 35 57 1/2 } { 35 60 1/2 } { 71/2 50 1/2 } { 36 43 1/2 }
      { 73/2 55 1/2 } { 73/2 58 1/2 } { 37 50 1/2 } { 75/2 43 1/2 }
      { 38 55 1/2 } { 77/2 50 1/2 } { 39 43 1/2 } { 79/2 58 1/2 }
      { 79/2 62 1/2 } { 40 55 1/2 } { 81/2 43 1/2 } { 41 60 1/2 }
      { 41 60 1/2 } { 83/2 55 1/2 } { 42 41 1/2 } { 85/2 57 1/2 }
      { 85/2 62 1/2 } { 43 53 1/2 } { 87/2 41 1/2 } { 44 57 1/2 }
      { 44 62 1/2 } { 89/2 53 1/2 } { 45 43 1/2 } { 91/2 58 1/2 }
      { 91/2 62 1/2 } { 46 55 1/2 } { 93/2 45 1/2 } { 47 61 1/2 }
      { 95/2 57 1/2 } { 48 50 1/2 } { 97/2 57 1/2 } { 97/2 62 1/2 }
      { 49 53 1/2 } { 99/2 50 1/2 } { 50 57 1/2 } { 50 62 1/2 }
      { 101/2 53 1/2 } { 51 43 1/2 } { 103/2 55 1/2 } { 103/2 59 1/2 }
      { 52 50 1/2 } { 105/2 43 1/2 } { 53 55 1/2 } { 53 59 1/2 }
      { 107/2 50 1/2 } { 54 36 1/2 } { 109/2 55 1/2 } { 55 51 1/2 }
      { 111/2 48 1/2 } { 56 53 1/2 } { 56 56 1/2 } { 113/2 50 1/2 }
      { 57 36 1/2 } { 115/2 55 1/2 } { 58 51 1/2 } { 117/2 48 1/2 }
      { 59 53 1/2 } { 59 56 1/2 } { 119/2 50 1/2 } { 60 36 1/2 }
      { 121/2 51 1/2 } { 121/2 55 1/2 } { 61 48 1/2 } { 123/2 36 1/2 }
      { 62 51 1/2 } { 62 55 1/2 } { 125/2 48 1/2 } { 63 42 1/2 }
      { 127/2 51 1/2 } { 127/2 57 1/2 } { 64 48 1/2 } { 129/2 42 1/2 }
      { 65 51 1/2 } { 65 57 1/2 } { 131/2 48 1/2 } { 66 42 1/2 }
      { 133/2 51 1/2 } { 133/2 57 1/2 } { 67 48 1/2 } { 135/2 42 1/2 }
      { 68 51 1/2 } { 68 57 1/2 } { 137/2 48 1/2 } { 69 43 1/2 }
      { 139/2 50 1/2 } { 139/2 55 1/2 } { 70 46 1/2 } { 141/2 39 1/2 }
      { 71 55 1/2 } { 71 58 1/2 } { 143/2 51 1/2 } { 72 38 1 }
      { 75 31 1/2 } { 75 43 1/2 } { 78 31 1/2 } { 78 43 1/2 }
      { 81 34 1/2 } { 81 46 1/2 } { 165/2 36 1/2 } { 165/2 48 1/2 }
      { 84 38 1/2 } { 84 50 1/2 } { 171/2 43 1/2 } { 171/2 55 1/2 }
      { 87 31 1/2 } { 87 43 1/2 } { 90 43 1/2 } { 90 55 1/2 }
      { 93 36 1/2 } { 93 48 1/2 } { 95 67 1/2 } { 191/2 63 1/2 }
      { 96 62 1/2 } { 193/2 63 1/2 } { 97 60 1/2 } { 195/2 62 1/2 }
      { 197/2 50 1/2 } { 99 43 1/2 } { 199/2 55 1/2 } { 199/2 58 1/2 }
      { 100 50 1/2 } { 201/2 43 1/2 } { 101 55 1/2 } { 101 58 1/2 }
      { 203/2 50 1/2 } { 102 43 1/2 } { 205/2 57 1/2 } { 205/2 60 1/2 }
      { 103 50 1/2 } { 207/2 43 1/2 } { 104 57 1/2 } { 104 60 1/2 }
      { 209/2 50 1/2 } { 105 43 1/2 } { 211/2 55 1/2 } { 211/2 58 1/2 }
      { 106 50 1/2 } { 213/2 43 1/2 } { 107 55 1/2 } { 107 58 1/2 }
      { 215/2 50 1/2 } { 108 43 1/2 } { 217/2 55 1/2 } { 109 50 1/2 }
      { 219/2 43 1/2 } { 110 60 1/2 } { 110 62 1/2 } { 221/2 50 1/2 }
      { 111 43 1/2 } { 223/2 55 1/2 } { 223/2 58 1/2 } { 112 50 1/2 }
      { 225/2 43 1/2 } { 113 55 1/2 } { 113 58 1/2 } { 227/2 50 1/2 }
      { 114 43 1/2 } { 229/2 55 1/2 } { 229/2 58 1/2 } { 115 50 1/2 }
      { 231/2 43 1/2 } { 116 55 1/2 } { 116 58 1/2 } { 233/2 50 1/2 }
      { 117 43 1/2 } { 235/2 55 1/2 } { 235/2 58 1/2 } { 118 50 1/2 }
      { 237/2 29 1 } { 237/2 41 1 } { 120 34 1 } { 120 46 1 }
      { 243/2 36 1 } { 243/2 48 1 } { 123 38 1 } { 249/2 38 1 }
      { 126 38 1 } { 255/2 38 1 } { 129 31 1 } { 132 31 1 }
      { 135 31 3 }
    } ;

! --- checks ---

! Sounding ratio to nearest MIDI number; A4 sounds at
! ratio 5/3 under the G anchor, so 69 anchors there.
:: ratio>midi ( ratio -- midi )
    ratio 5/3 / >float log 2 log / 12 * 69 + round
    >integer ;

:: sounding-midi ( voice -- events )
    voice >sounding [ first3 :> beats :> ratio :> onset
        onset ratio ratio>midi beats 3array ] map ;

: by-onset-midi ( events -- events' )
    [ [ first ] [ second ] bi 2array ] sort-by ;

:: compare ( name actual expected -- )
    actual by-onset-midi :> got
    expected by-onset-midi :> want
    got want = [
        name write ": MATCH (" write
        got length number>string write " events)" print
    ] [
        name write ": MISMATCH got " write
        got length number>string write " want " write
        want length number>string print
        "  only in notation: " write got want diff .
        "  only in expected: " write want got diff .
    ] if ;

:: verdict ( label ok? -- )
    label write ": " write ok? "MATCH" "DIFFER" ? print ;

! All authored events of a score (no repeats or
! tuplets in this piece, but walk them anyway).
DEFER: flatten-events

:: flatten-event ( event -- events )
    {
        { [ event repeat-section? ]
          [ event body>> flatten-events
            event alternatives>> [ flatten-events ] map
            concat append ] }
        { [ event tuplet-group? ]
          [ event events>> flatten-events ] }
        [ event 1array ]
    } cond ;

: flatten-events ( events -- events' )
    [ flatten-event ] map concat ;

: score-events ( score -- events )
    score-voices [ bars>> [ events>> ] map concat ] map
    concat flatten-events ;

DEFER: event-pitches

:: event-pitches ( event -- pitches )
    {
        { [ event note-event? ] [ event pitch>> 1array ] }
        { [ event chord-event? ]
          [ event heads>> [ pitch>> ] map ] }
        [ { } ]
    } cond ;

: score-spelling ( score -- triples )
    score-events [ event-pitches ] map concat
    [ { [ step>> ] [ semi>> ] [ ratio>> ] } cleave 3array ]
    map sort ;

:: (event-mark-kinds) ( event -- kinds )
    event dup note-event? swap rest-event? or
    event chord-event? or [
        event marks>> [ kind>> ] map :> kinds!
        event chord-event? [
            kinds event heads>> [ marks>> ] map concat
            [ kind>> "tie" = not ] filter [ kind>> ] map
            append kinds!
        ] when
        kinds
    ] [ { } ] if ;

: score-mark-kinds ( score -- kinds )
    score-events [ (event-mark-kinds) ] map concat sort ;

! --- MIDI readback: the performance layer halves
! staccato durations and doubles each fermata event,
! inserting the extra time score-wide (the bass
! fermata at beat 135 adds 3 beats, the melody spacer
! fermata at beat 137 adds 1/2; notes sounding through
! an insertion are held). Expected ticks are at 960
! per beat. ---

: fermata-specs ( -- specs )
    { { 135 3 } { 137 1/2 } } ;

:: fermata-shift ( specs point -- shift )
    specs [ first point < ] filter [ second ] map sum ;

! Staccato heads of the source as { onset-beats midi },
! counted with multiplicity (a staccato chord lists
! every head).
: staccato-specs ( -- specs )
    {
      { 29 63 } { 29 67 } { 59/2 60 } { 59/2 63 } { 42 41 }
      { 87/2 41 } { 63 42 } { 129/2 42 } { 66 42 } { 135/2 42 }
      { 145/2 74 } { 73 74 } { 147/2 74 } { 74 74 } { 149/2 74 }
      { 75 74 } { 151/2 62 } { 151/2 67 } { 151/2 70 } { 76 66 }
      { 76 75 } { 77 67 } { 77 70 } { 155/2 70 } { 155/2 74 }
      { 78 74 } { 157/2 70 } { 79 75 } { 81 74 } { 163/2 72 }
      { 82 70 } { 87 74 } { 175/2 70 } { 88 75 } { 90 74 }
      { 181/2 62 } { 181/2 67 } { 181/2 70 } { 91 66 } { 91 72 }
      { 91 75 } { 187/2 79 } { 94 75 } { 189/2 74 } { 95 67 }
      { 95 75 } { 191/2 63 } { 191/2 72 } { 96 62 } { 96 70 }
      { 193/2 63 } { 193/2 72 } { 97 60 } { 97 69 } { 195/2 67 }
      { 98 69 } { 197/2 60 } { 197/2 62 } { 197/2 66 }
    } ;

:: staccato? ( onset midi -- ? )
    onset midi 2array staccato-specs member? ;

:: midi-event ( event -- event' )
    event first3 :> beats :> midi :> onset
    onset midi staccato? [ beats 2 / ] [ beats ] if
    :> sounding
    onset fermata-specs onset fermata-shift + 960 *
    midi
    onset sounding + dup fermata-specs swap
    fermata-shift +
    onset fermata-specs onset fermata-shift + - 960 *
    3array ;

: midi-expected ( -- events )
    melody-expected accompaniment-expected append
    bass-expected append [ midi-event ] map ;

! Pedal CC64 decoded from the written file with the
! bundled midi vocabulary: { tick value } pairs,
! deduplicated over channels (the performance layer
! sends pedal on every used channel). The accompaniment
! pedal sounds beats 63 to 137/2; the sempre pedal
! starts at beat 99 and is released at the melody
! voice's end, beat 138 plus the 7/2 beats of fermata
! insertion before it.
:: (track-pedal-events) ( track -- pairs )
    0 :> tick! V{ } clone :> pairs
    track events>> [| event |
        tick event delta>> + tick!
        event midi-event? [
            event name>> "control-change" = [
                event value>> "control" of 64 = [
                    tick event value>> "value" of 2array
                    pairs push
                ] when
            ] when
        ] when
    ] each pairs >array ;

:: pedal-events ( path -- pairs )
    path file>midi chunks>>
    [ midi-track? ] filter
    [ (track-pedal-events) ] map concat
    members sort ;

: pedal-expected ( -- pairs )
    { { 60480 127 } { 65760 0 } { 95040 127 }
      { 135840 0 } } ;

:: write-output ( string name -- )
    string "~/workspace/your_files/mendelssohn-gondellied-"
    name append utf8 set-file-contents
    "wrote ~/workspace/your_files/mendelssohn-gondellied-"
    write name print ;

:: main ( -- )
    piece >lilypond print nl
    piece score-voices :> voices
    "Melody" 0 voices nth sounding-midi
    melody-expected compare
    "Accompaniment (cross-staff)"
    1 voices nth sounding-midi
    accompaniment-expected compare
    "Bass" 2 voices nth sounding-midi
    bass-expected compare
    "validation" piece validate-score empty? verdict
    piece :> orig
    orig >musicxml musicxml>notation-score :> back
    "MusicXML sounding"
    orig >sounding back >sounding = verdict
    "MusicXML spelling"
    orig score-spelling back score-spelling = verdict
    "MusicXML marks"
    orig score-mark-kinds back score-mark-kinds = verdict
    orig score>factor-program :> program
    program ( -- ) eval
    "score" "emitted-score" lookup-word
    execute( -- score ) :> emitted
    "emit sounding"
    orig >sounding emitted >sounding = verdict
    "emit lilypond"
    orig >lilypond emitted >lilypond = verdict
    "emit idempotent"
    program emitted score>factor-program = verdict
    "emit program bytes: " write program length .
    orig score>factor-program/factored :> factored
    factored ( -- ) eval
    "factored sounding"
    orig >sounding
    "score" "emitted-score" lookup-word
    execute( -- score ) >sounding = verdict
    "factored program bytes: " write factored length .
    orig >lilypond "\\version \"2.24.4\"\n" swap append
    "score.ly" write-output
    orig >musicxml "score.musicxml" write-output
    orig 132
    "~/workspace/your_files/mendelssohn-gondellied-ji.mid"
    write-midi-file-with
    "wrote ~/workspace/your_files/mendelssohn-gondellied-ji.mid"
    print
    "MIDI readback"
    "~/workspace/your_files/mendelssohn-gondellied-ji.mid"
    file>voices concat
    midi-expected compare
    "pedal CC64"
    "~/workspace/your_files/mendelssohn-gondellied-ji.mid"
    pedal-events pedal-expected = verdict ;

MAIN: main
