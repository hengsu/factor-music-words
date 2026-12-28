! Charles Ives, The Celestial Railroad (S.116, c.1924),
! opening arpeggio waves: a performance trial, NOT a
! critical transcription.
!
! Source situation (checked 2026-12-29): no public
! MusicXML/MIDI of this piece was found (IMSLP has no
! page for it; Mutopia/KernScores/OpenScore/MuseScore
! searches came up empty). The printed score is in
! The Complete Shorter Piano Works vol.3 (Associated
! Music Publishers); the Brodhead critical edition was
! still "awaiting publication" in the 2004 liner notes.
! A copyist manuscript (George Price, with Ives's pencil
! annotations, NYPL JPB 84-120) is viewable at NYPL
! Digital Collections; its first page is the printed
! "Hawthorne" opening (Concord Sonata first edition,
! 1920/21, public domain) pasted in, with Ives's
! handwritten "begin moderately", "from here to next
! page as fast as playable, but lightly - (lots of
! pedal)", "prestissimo". This file reads the first
! two systems of that page at the resolution NYPL
! serves (606 px wide): the gesture (low ascending
! 32nd arpeggio waves answered by descending waves,
! G sharp drone region, whole-tone colour, pedal) is
! certain, individual pitches are a best-effort reading
! and NEED proofreading against a printed score before
! any musical claim is made from them.
!
! Copyright: Ives died 1954; the work is out of
! copyright in Japan (life+70 expired end of 2024).
! In the US an unpublished-until-late work may still be
! protected, and the modern edition certainly is; do
! not publish audio/score from this file without
! checking the jurisdiction. Private trial only.
!
! Tuning: the piece is 12-TET piano music. Two renders
! are written: equal table (12-tone equal temperament,
! each degree a rational approximation of 2^(k/12) with
! error under 0.001 cents) as the "as written"
! performance, and triadic table as a just-intonation
! reinterpretation. (The first trial used meantone as
! a stand-in, which exposed the missing equal table;
! it was added for this piece.)
!
! Run from the repo root:
!   factor -roots=$PWD examples/ives-celestial-railroad-opening.factor
! Writes ives-celestial-equal.mid and
! ives-celestial-triadic.mid to the cwd and prints the
! LilyPond score and validation counts.
USING: accessors arrays combinators formatting io kernel make
       math.parser
       music.notation music.notation.lilypond
       music.notation.midi music.notation.model
       music.notation.pitches music.notation.tuning
       sequences ;
IN: ives-celestial-railroad-opening

! One wave: 16 32nds = a 2/4 bar.
: right-hand ( -- voice )
    [ fis5 1/32 dur pp pedal-start 1/4 132 metronome ,
      e5 , d5 , c5 , ais4 , gis4 , fis4 , e4 ,
      d5 , c5 , ais4 , gis4 , fis4 , e4 , d5 , e5 ,
      barline ,
      gis5 , fis5 , e5 , d5 , c5 , ais4 , gis4 , fis4 ,
      e5 , d5 , c5 , ais4 , gis4 , fis4 , e4 , d4 ,
      barline ,
      ais5 , gis5 , fis5 , e5 , d5 , c5 , ais4 , gis4 ,
      fis5 , e5 , d5 , c5 , ais4 , gis4 , fis4 , gis4
      pedal-end , ] voice ;

: left-hand ( -- voice )
    [ gis2 1/32 dur pp ,
      ais2 , c3 , d3 , e3 , fis3 , gis3 , ais3 ,
      c4 , d4 , e4 , fis4 , gis4 , ais4 , c5 , d5 ,
      barline ,
      gis2 , ais2 , c3 , d3 , e3 , fis3 , gis3 , ais3 ,
      c4 , d4 , e4 , fis4 , gis4 , ais4 , gis4 , fis4 ,
      barline ,
      gis2 , ais2 , c3 , d3 , e3 , fis3 , gis3 , ais3 ,
      c4 , d4 , e4 , fis4 , gis4 , ais4 , c5 , gis4 , ]
    voice ;

:: piece ( tuning tuning-name -- score )
    c4 [ tuning [
        right-hand 1array treble-staff
        left-hand 1array bass-staff
        2array piano-staff 1array <score>
        c4 >>tonic "major" >>mode tuning-name >>tuning-name
        { 2 4 } >>time
        "The Celestial Railroad (opening trial)" score-title
    ] with-tuning ] with-tonic ;

:: main ( -- )
    equal-tuning "equal" piece :> equal
    triadic-tuning "triadic" piece :> triadic
    equal >lilypond print
    equal validate-score :> issues
    "validate errors: " write
    issues [ severity>> "error" = ] count number>string
    write ", warnings: " write
    issues [ severity>> "warning" = ] count number>string
    print
    equal "ives-celestial-equal.mid" write-midi-file
    triadic "ives-celestial-triadic.mid" write-midi-file
    "wrote ives-celestial-equal.mid, ives-celestial-triadic.mid"
    print ;
MAIN: main
