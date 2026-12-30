! Bela Bartok, Mikrokosmos (Sz.107, BB 105) Book 1,
! No. 11 "Parallel Motion": a performance trial in two
! tunings, equal temperament as written and a just
! intonation reinterpretation.
!
! Source data (checked 2026-12-30): the public GitHub
! repository timburgess/bartok-mikrokosmos
!   https://github.com/timburgess/bartok-mikrokosmos
! holds LilyPond, PDF and MIDI for Nos. 1-26 of Book 1
! (directories Mikrokosmos-01-06 through
! Mikrokosmos-26-Repetition_II). Its README says the
! pieces were transcribed by Tim Burgess from an old
! Russian print, New Zealand copyright (life+50) having
! expired there, and warns readers to check their own
! country. The repository carries a GNU GPL v3 LICENSE
! file. This file was made by reading
! Mikrokosmos-11-Parallel_Motion/Mikrokosmos-11.ly as
! text and re-entering the notes by hand in the Factor
! notation DSL; no file from that repository is copied
! or executed here. The transcription has not been
! proofread against a printed urtext edition, so treat
! pitch-level claims as "as in that transcription".
!
! Copyright of the composition: Bartok died in 1945.
! In Japan (life+70, expired end of 2015, before the
! 2018 extension) and in life+50/life+70 countries
! generally the work is public domain. Mikrokosmos was
! first published in 1940 (Boosey & Hawkes), so in the
! United States (95 years from publication) it is
! probably protected through the end of 2035; IMSLP
! marks the work "Non-PD US". Do not publish score or
! audio from this file into US jurisdiction without
! checking. The GPL v3 above covers the source
! repository's transcription files, not Bartok's music.
!
! The piece: 16 bars of 4/4, quarter = 140, no key
! signature, no dynamics or slurs in the source. The
! pitch collection is C D E F G A B and both voices end
! on G (right hand g4, left hand g3), so it is read
! here as G mixolydian and the just version takes G as
! tonic. With the triadic table under a G tonic the
! degrees are G 1, A 10/9, B 5/4, C 4/3, D 3/2, E 5/3
! and F, the flattened seventh degree, 7/4 (the
! harmonic seventh). The parallel tenths between the
! hands then come out pure (5/2, 12/5) except the
! A-over-F tenths at 160/63, the price of the harmonic
! seventh; the fifth-chain table would make those pure
! and put a syntonic comma into the C-over-A and
! G-over-E tenths instead. Equal version uses the equal
! table, each degree a rational approximation of
! 2^(k/12) with error under 0.001 cents.
!
! Fidelity to the source .ly: every note, rest, tie,
! the tempo mark and both fingerings (right hand 2 on
! the first a4, left hand 4 on the first f3) are
! carried over; nothing musical was dropped. Not
! carried: the numeric time signature style and the
! header fields (title/subtitle/composer are set from
! them, the maintainer credit is in this comment).
! Each voice has 44 notes and 2 rests over 16 bars;
! main checks those counts, the total duration, the
! validation result and the just ratios named above,
! and throws if any disagree.
!
! Run from the repo root:
!   factor -roots=$PWD \
!     examples/bartok-mikrokosmos-11-parallel-motion.factor
! Writes bartok-mikrokosmos-11-equal.mid and
! bartok-mikrokosmos-11-triadic.mid to the cwd and
! prints the LilyPond score and the check results.
USING: accessors arrays combinators formatting io kernel
       locals make math.parser
       music.notation music.notation.lilypond
       music.notation.midi music.notation.model
       music.notation.pitches music.notation.tuning
       sequences ;
IN: bartok-mikrokosmos-11-parallel-motion

: right-hand ( -- voice )
    [ a4 q 1/4 140 metronome 2 fingering ,
      b4 q , c5 h , barline ,
      d5 h , c5 q , b4 q , barline ,
      a4 q , b4 q , c5 q , b4 q , barline ,
      a4 h , g4 h , barline ,
      a4 q , b4 q , c5 q , d5 q , barline ,
      c5 q , b4 q , a4 q , g4 q , barline ,
      a4 h , b4 h , barline ,
      a4 h , r h , barline ,
      a4 q , b4 q , c5 h , barline ,
      d5 h , c5 q , b4 q , barline ,
      a4 q , b4 q , c5 q , b4 q , barline ,
      a4 h , g4 h , barline ,
      r q , a4 q , b4 q , c5 q , barline ,
      b4 q , a4 q , g4 q , a4 q , barline ,
      g4 w tie , barline ,
      g4 w , ] voice ;

: left-hand ( -- voice )
    [ f3 q 4 fingering , g3 q , a3 h , barline ,
      b3 h , a3 q , g3 q , barline ,
      f3 q , g3 q , a3 q , g3 q , barline ,
      f3 h , e3 h , barline ,
      f3 q , g3 q , a3 q , b3 q , barline ,
      a3 q , g3 q , f3 q , e3 q , barline ,
      f3 h , g3 h , barline ,
      f3 h , r h , barline ,
      f3 q , g3 q , a3 h , barline ,
      b3 h , a3 q , g3 q , barline ,
      f3 q , g3 q , a3 q , g3 q , barline ,
      f3 h , e3 h , barline ,
      r q , f3 q , g3 q , a3 q , barline ,
      g3 q , f3 q , e3 q , f3 q , barline ,
      g3 w tie , barline ,
      g3 w , ] voice ;

:: piece ( tuning tuning-name -- score )
    g3 [ tuning [
        right-hand 1array treble-staff
        left-hand 1array bass-staff
        2array piano-staff 1array <score>
        g3 >>tonic "mixolydian" >>mode
        tuning-name >>tuning-name
        { 4 4 } >>time
        "Mikrokosmos No. 11: Parallel Motion" score-title
        "Bela Bartok" score-composer
        "Sz.107" score-opus
    ] with-tuning ] with-tonic ;

! --- self-checks ---

: voice-events ( voice -- events )
    bars>> [ events>> ] map concat ;

: count-notes ( voice -- n )
    voice-events [ note-event? ] count ;

: count-rests ( voice -- n )
    voice-events [ rest-event? ] count ;

: voice-duration ( voice -- duration )
    voice-events [ duration>> ] map sum ;

:: check ( label ok? -- )
    label write ": " write
    ok? [ "ok" print ] [ "MISMATCH" print
        "bartok-mikrokosmos-11 check failed" throw ] if ;

:: check-voice ( label voice -- )
    label " notes=44" append
    voice count-notes 44 = check
    label " rests=2" append
    voice count-rests 2 = check
    label " bars=16" append
    voice bars>> length 16 = check
    label " duration=16 whole notes" append
    voice voice-duration 16 = check ;

! Ratios in the model are absolute (C4 = 1), so the
! degree ratios are checked against the tonic's own.
: check-ratios ( -- )
    "triadic F3/G3 ratio 7/8 under G tonic"
    g3 [ triadic-tuning
         [ f3 ratio>> g3 ratio>> / 7/8 = ]
         with-tuning ] with-tonic check
    "triadic A4/G3 ratio 20/9 under G tonic"
    g3 [ triadic-tuning
         [ a4 ratio>> g3 ratio>> / 20/9 = ]
         with-tuning ] with-tonic check
    "triadic E3/G3 ratio 5/6 under G tonic"
    g3 [ triadic-tuning
         [ e3 ratio>> g3 ratio>> / 5/6 = ]
         with-tuning ] with-tonic check ;

:: main ( -- )
    equal-tuning "equal" piece :> equal
    triadic-tuning "triadic" piece :> triadic
    equal >lilypond print
    "right hand" right-hand check-voice
    "left hand" left-hand check-voice
    check-ratios
    equal validate-score :> issues
    "validate errors: " write
    issues [ severity>> "error" = ] count number>string
    write ", warnings: " write
    issues [ severity>> "warning" = ] count number>string
    print
    "validate has no errors"
    issues [ severity>> "error" = ] count 0 = check
    equal "bartok-mikrokosmos-11-equal.mid" write-midi-file
    triadic "bartok-mikrokosmos-11-triadic.mid"
    write-midi-file
    "wrote bartok-mikrokosmos-11-equal.mid, " write
    "bartok-mikrokosmos-11-triadic.mid" print ;
MAIN: main
