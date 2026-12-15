! Ensemble grouping demo: engraving grouping separated
! from part identity.
!
! A miniature orchestra: winds (flute, B-flat clarinet)
! and strings (violin, cello) are bracket-groups named as
! sections (engraved as bold section labels clear of the
! part names), nested inside one outer bracket-group, with a
! piano grand staff (a plain staff-group, one part)
! between them. LilyPond engraves nested StaffGroup
! contexts with brackets and connected barlines; MusicXML
! keeps five parts (the piano one part with two staves)
! under nested part-group elements, and reading it back
! rebuilds the ensemble groups. Part extraction indexes
! the five parts through the grouping, a section extracts
! whole by its group name, and cue notes fill the cello
! part from the violin through the grouping.
!
! Outputs go outside the repo: LilyPond sources to
! ~/workspace/your_files/. Compile the PDFs with e.g.
!   lilypond -o ~/workspace/your_files/ensemble-orchestra \
!       ~/workspace/your_files/ensemble-orchestra.ly
!
! Run from the repo root:
!   factor -roots=$PWD examples/ensemble-group-demo.factor
USING: accessors arrays combinators eval io io.encodings.utf8
       io.files kernel locals make music.notation
       music.notation.emit music.notation.from-musicxml
       music.notation.lilypond music.notation.model
       music.notation.musicxml music.notation.parts
       music.notation.pitches music.notation.sounding
       sequences sequences.generalizations splitting
       vocabs words ;
IN: ensemble-group-demo

! --- the miniature orchestra ---

: flute-voice ( -- voice )
    [ e5 q , g5 , c6 h , barline , b5 q , g5 , e5 h , ]
    voice ;

! Written D major, sounds C major.
: clarinet-voice ( -- voice )
    [ d5 q , fis5 , a5 h , barline , g5 q , fis5 , d5 h , ]
    voice ;

: piano-rh-voice ( -- voice )
    [ c5 q , e5 , g5 h , barline , g5 q , e5 , c5 h , ]
    voice ;

: piano-lh-voice ( -- voice )
    [ c3 h , g2 , barline , c3 h , g2 , ] voice ;

: violin-voice ( -- voice )
    [ c5 q , e5 , g5 h , barline , a5 q , g5 , e5 h , ]
    voice ;

: cello-voice ( -- voice )
    [ r w , barline , c3 h , g2 , ] voice ;

: orchestra ( -- score )
    flute-voice 1array treble-staff "Flute" named
    clarinet-voice 1array treble-staff
    b-flat-transposition transposing
    "Clarinet in B-flat" named
    2array bracket-group "Winds" named
    piano-rh-voice 1array treble-staff
    piano-lh-voice 1array bass-staff
    2array piano-staff "Pianoforte" named
    violin-voice 1array treble-staff "Violin" named
    cello-voice 1array bass-staff "Violoncello" named
    2array bracket-group "Strings" named
    3array bracket-group "Orchestra" named
    1array <score>
    "Miniature Orchestra" score-title
    "indent = 32\\mm" score-paper ;

! --- verdicts ---

:: verdict ( label ok? -- )
    label write ": " write ok? "MATCH" "MISMATCH" ? print ;

:: write-score ( score name -- )
    score >lilypond
    "\\version \"2.24.4\"\n" swap append
    "~/workspace/your_files/ensemble-" name append
    ".ly" append
    dup "wrote " write print
    utf8 set-file-contents ;

:: run-emitted ( string -- score )
    string ( -- ) eval
    "score" "emitted-score" lookup-word
    execute( -- score ) ;

:: main ( -- )
    orchestra :> score
    "validate clean" score validate-score empty? verdict
    "parts through grouping"
    score score-part-names
    { "Flute" "Clarinet in B-flat" "Pianoforte" "Violin"
      "Violoncello" } = verdict
    "lilypond nested StaffGroup brackets"
    score >lilypond {
    [ "\\new StaffGroup \\with { systemStartDelimiter"
      swap subseq? ]
    [ "instrumentName = \\markup { \\bold \"Winds\" }"
      swap subseq? ]
    [ "instrumentName = \\markup { \\bold \"Strings\" }"
      swap subseq? ]
    [ "SystemStartBracket" swap subseq? ]
    [ "\\new PianoStaff" swap subseq? ] }
    cleave 5 narray [ ] all? verdict
    score >musicxml :> xml
    "musicxml nested part-groups, five parts"
    xml {
    [ "<part-group type=\"start\" number=\"1\">"
      "<group-name>Orchestra</group-name>" append
      swap subseq? ]
    [ "<group-name>Winds</group-name>" swap subseq? ]
    [ "<group-name>Strings</group-name>" swap subseq? ]
    [ "<part id=\"P5\">" swap subseq? ]
    [ "<part id=\"P6\">" swap subseq? not ] }
    cleave 5 narray [ ] all? verdict
    xml musicxml>notation-score :> back
    "musicxml round-trip sounding"
    score >sounding back >sounding = verdict
    "musicxml round-trip grouping lilypond"
    back >lilypond score clone f >>paper >lilypond = verdict
    "emit round-trip lilypond"
    score score>factor-program run-emitted >lilypond
    score >lilypond = verdict
    score 4 extract-part :> cello
    "cello part by index sounding"
    cello >sounding cello-voice >sounding = verdict
    score "Strings" extract-part/named :> strings
    "strings section by group name"
    strings >lilypond {
    [ "subtitle = \"Strings\"" swap subseq? ]
    [ "instrumentName = \"Violin\"" swap subseq? ]
    [ "instrumentName = \"Violoncello\"" swap subseq? ]
    [ "instrumentName = \"Flute\"" swap subseq? not ] }
    cleave 4 narray [ ] all? verdict
    score 4 3 extract-part-with-cues :> cued
    "cello cues from violin through grouping"
    cued >lilypond
    [ "\\tweak font-size #-3" swap subseq? ]
    [ "\"Violin\"" swap subseq? ]
    bi and verdict
    "cued cello sounding unchanged"
    cued >sounding cello-voice >sounding = verdict
    score "orchestra" write-score
    strings "strings" write-score
    cued "cello-cues" write-score ;

main
