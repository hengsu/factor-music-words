! Notation elements demo: section labels, rehearsal
! marks, parenthesized accidentals, notehead changes.
!
! A string section under one bracket, named "Strings":
! the group name engraves as a bold section label clear
! of the part names. Violin I declares the rehearsal
! marks (automatic A, explicit B, numbered 12, automatic
! again) and shows a parenthesized accidental (distinct
! from cautionary, and combined with it), x / diamond /
! harmonic / normal noteheads, and per-head changes in a
! chord. The other parts rest through the early marks:
! extracting the cello part merges the rehearsal marks
! into its rests, breaking multi-measure rest
! compression at each marked bar.
!
! Outputs go outside the repo: the LilyPond source to
! ~/workspace/your_files/. Compile the PDF with e.g.
!   lilypond -o ~/workspace/your_files/notation-elements-demo \
!       ~/workspace/your_files/notation-elements-demo.ly
!
! Run from the repo root:
!   factor -roots=$PWD examples/notation-elements-demo.factor
USING: accessors arrays combinators eval io io.encodings.utf8
       io.files kernel locals make music.notation
       music.notation.abc music.notation.emit
       music.notation.from-musicxml music.notation.lilypond
       music.notation.model music.notation.musicxml
       music.notation.parts music.notation.pitches
       music.notation.sounding sequences
       sequences.generalizations splitting vocabs words ;
IN: notation-elements-demo

: violin1-voice ( -- voice )
    [ c5 q rehearsal , fis5 parenthesized-accidental ,
      g5 "x" notehead , a5 "diamond" notehead , barline ,
      b5 q "B" rehearsal-mark ,
      cis6 cautionary-accidental
        parenthesized-accidental ,
      d6 "harmonic" notehead , e6 "normal" notehead ,
      barline ,
      [ c5 "x" notehead , e5 "diamond" notehead , ]
      cmn-raw chord h 12 rehearsal-mark , g5 h , barline ,
      f5 w rehearsal , ]
    voice ;

: violin2-voice ( -- voice )
    [ r w , barline , r w , barline ,
      e5 q , g5 , a5 h , barline , g5 w , ]
    voice ;

: viola-voice ( -- voice )
    [ e4 q , fis4 parenthesized-accidental , g4 h ,
      barline ,
      a4 q , b4 , c5 h , barline ,
      [ e4 , g4 , ] cmn-raw chord h , b4 h , barline ,
      c5 w , ]
    voice ;

: cello-voice ( -- voice )
    [ r w , barline , r w , barline , r w , barline ,
      c3 w , ]
    voice ;

: elements-score ( -- score )
    violin1-voice 1array treble-staff "Violin I" named
    violin2-voice 1array treble-staff "Violin II" named
    viola-voice 1array "alto" swap make-staff
    "Viola" named
    cello-voice 1array bass-staff "Violoncello" named
    4array bracket-group "Strings" named
    1array <score>
    "Notation Elements" score-title
    "indent = 28\\mm\nmarkup-system-spacing.basic-distance = #22"
    score-paper ;

:: verdict ( label ok? -- )
    label write ": " write ok? "MATCH" "MISMATCH" ? print ;

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word
    execute( -- score ) ;

:: main ( -- )
    elements-score :> score
    "validate clean" score validate-score empty? verdict
    score >lilypond :> ly
    "lilypond section label, rehearsal, accidental, heads"
    ly {
    [ "instrumentName = \\markup { \\bold \"Strings\" }"
      swap subseq? ]
    [ "\\mark \\default c''4" swap subseq? ]
    [ "\\mark \\markup { \\bold \"12\" }" swap subseq? ]
    [ "Accidental.parenthesized" swap subseq? ]
    [ "NoteHead.style #'cross" swap subseq? ]
    [ "NoteHead.style #'harmonic" swap subseq? ] }
    cleave 6 narray [ ] all? verdict
    score >musicxml :> xml
    "musicxml group-name, rehearsal, parentheses, notehead"
    xml {
    [ "<group-name>Strings</group-name>" swap subseq? ]
    [ "<rehearsal>A</rehearsal>" swap subseq? ]
    [ "<rehearsal>12</rehearsal>" swap subseq? ]
    [ "parentheses=\"yes\"" swap subseq? ]
    [ "cautionary=\"yes\" parentheses=\"yes\""
      swap subseq? ]
    [ "<notehead>x</notehead>" swap subseq? ]
    [ "<harmonic><natural/></harmonic>" swap subseq? ] }
    cleave 7 narray [ ] all? verdict
    xml musicxml>notation-score :> back
    "musicxml round-trip sounding"
    score >sounding back >sounding = verdict
    "abc rehearsal fields, parenthesized accidental"
    score >abc {
    [ "[P:A]" swap subseq? ]
    [ "[P:12]" swap subseq? ]
    [ "(^F)" swap subseq? ] }
    cleave 3 narray [ ] all? verdict
    "emit round-trip lilypond"
    score score>factor-program run-emitted >lilypond
    ly = verdict
    score "Violoncello" extract-part/named :> cello
    "cello part carries rehearsal marks on its rests"
    cello >lilypond {
    [ "\\mark \\default r1" swap subseq? ]
    [ "\\mark \\markup { \\bold \"B\" } r1" swap subseq? ]
    [ "\\mark \\markup { \\bold \"12\" } r1" swap subseq? ]
    [ "R1*3" swap subseq? not ] }
    cleave 4 narray [ ] all? verdict
    ly "\\version \"2.24.4\"\n" swap append
    "~/workspace/your_files/notation-elements-demo.ly"
    dup "wrote " write print
    utf8 set-file-contents ;

main
