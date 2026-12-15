! Corpus harness: for each MusicXML path in the list file
! named on the command line, import, validate, re-export,
! re-import, and compare sounding, spelling multiset and
! mark-kind multiset. One TSV line per file:
!   OK path voices sounding issues snd=Y/N spl=Y/N mrk=Y/N
!      spellings spellings' marks marks'
!   FAIL-IMPORT|FAIL-EXPORT path error
! Run from the repo root:
!   factor -roots=$PWD tools/musicxml-corpus-check.factor -- list.txt
USING: accessors arrays assocs combinators command-line
continuations io io.encodings.utf8 io.files kernel locals make
math math.parser music.notation.from-musicxml
music.notation.model music.notation.musicxml
music.notation.sounding namespaces sequences sets sorting
splitting strings ;
IN: musicxml-corpus-check

DEFER: event-spellings
DEFER: event-marks

: pitch-spelling ( pitch -- pair )
    [ step>> ] [ semi>> ] bi 2array ;

: event-spellings ( event -- seq )
    {
        { [ dup note-event? ]
          [ pitch>> pitch-spelling 1array ] }
        { [ dup chord-event? ]
          [ heads>> [ pitch>> pitch-spelling ] map ] }
        { [ dup tuplet-group? ]
          [ events>> [ event-spellings ] map concat ] }
        { [ dup repeat-section? ]
          [ [ body>> [ event-spellings ] map concat ]
            [ alternatives>> [ [ event-spellings ] map concat ]
              map concat ] bi append ] }
        [ drop { } ]
    } cond ;

: event-marks ( event -- seq )
    {
        { [ dup note-event? ]
          [ marks>> [ kind>> ] map ] }
        { [ dup chord-event? ]
          [ [ marks>> [ kind>> ] map ]
            [ heads>> [ marks>> [ kind>> ] map ] map concat ]
            bi append ] }
        { [ dup rest-event? ]
          [ marks>> [ kind>> ] map ] }
        { [ dup tuplet-group? ]
          [ events>> [ event-marks ] map concat ] }
        { [ dup repeat-section? ]
          [ [ body>> [ event-marks ] map concat ]
            [ alternatives>> [ [ event-marks ] map concat ]
              map concat ] bi append ] }
        [ drop { } ]
    } cond ;

: score-events ( score -- events )
    score-voices [ bars>> [ events>> ] map concat ] map concat ;

: score-spellings ( score -- seq )
    score-events [ event-spellings ] map concat sort ;

: score-marks ( score -- seq )
    score-events [ event-marks ] map concat sort ;

:: error-text ( error -- string )
    error string? [ error ] [
        [ error error>> dup string? [ ] [ drop "error" ] if ]
        [ drop "error" ] recover
    ] if ;

:: issue-summary ( score -- string )
    score validate-score :> issues
    issues [ severity>> "error" = ] count number>string
    "/" append
    issues [ severity>> "warning" = ] count number>string
    append " " append
    issues [ kind>> ] map members sort " " join append ;

:: check-file ( path -- )
    [ path musicxml-file>notation-score ] [ ] recover
    dup score? not [
        "FAIL-IMPORT\t" path append "\t" append
        swap error-text append print
    ] [
        :> score
        [ score >musicxml musicxml>notation-score ] [ ] recover
        dup score? not [
            "FAIL-EXPORT\t" path append "\t" append
            swap error-text append print
        ] [
            :> back
            [ score >sounding ] [ drop { } ] recover :> snd
            score score-spellings :> spl
            back score-spellings :> spl2
            score score-marks :> mrk
            back score-marks :> mrk2
            [ "OK\t" % path % "\t" %
              score score-voices length number>string % "\t" %
              snd length number>string % "\t" %
              score issue-summary % "\t" %
              "snd=" % snd [ back >sounding ] [ drop { } ]
              recover = "Y" "N" ? % "\t" %
              "spl=" % spl spl2 = "Y" "N" ? % "\t" %
              "mrk=" % mrk mrk2 = "Y" "N" ? % "\t" %
              spl length number>string % "\t" %
              spl2 length number>string % "\t" %
              mrk length number>string % "\t" %
              mrk2 length number>string %
            ] "" make print
        ] if
    ] if ;

: main ( -- )
    command-line get last utf8 file-lines
    [ empty? not ] filter [ check-file ] each ;

MAIN: main
