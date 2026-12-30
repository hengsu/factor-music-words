! Scriabin, Vers la Flamme Op. 72 -- kern import and
! performance in three tunings.
!
! Data provenance and licence (checked 2026-12-30):
! the encoding is op72/scriabin-op72.krn from the
! Mysterium corpus, https://github.com/bel28kent/Mysterium
! (commit fae8fa60a37e1f889be9c2e58fcdaade981198c1),
! encoded by Bryan Jacob Bell (2021-11 to 2022-04) from
! the Edition Peters Ausgewaehlte Klavierwerke edited by
! Guenter Philipp. The repository carries no LICENSE file
! and its README states no licence for the encodings, so
! the licence of the encoded data is unknown. Therefore
! neither the .krn file nor a converted score is included
! in this repository: fetch the file yourself and pass
! its path. Do not redistribute converted data without
! clarifying the licence first. (Scriabin died in 1915;
! the composition itself is public domain in most
! jurisdictions, but that does not settle the encoding's
! licence.) Audio rendered locally for private listening
! is the intended use here.
!
! The kern file has no tempo mark and no pedal marks.
! Performance choices made here, as interpretation and
! not as data: quarter = 112 (about 5:31 for the piece,
! in line with typical recordings of 5:02-6:16), and a
! pedal change at every barline, added to the first
! voice. Ratios are re-derived under a C tonic (the file
! has no key signature or designation) and then retuned:
! equal is 12-TET, septimal and triadic are just
! intonation reinterpretations anchored at C.
!
! Run from the repo root:
!   factor -roots=$PWD \
!     examples/scriabin-op72-vers-la-flamme.factor \
!     path/to/scriabin-op72.krn [output-dir]
! Writes scriabin-op72-{equal,septimal,triadic}.mid and
! scriabin-op72-equal.ly into the output directory
! (default: current directory).
USING: accessors arrays assocs command-line io
       io.encodings.binary io.encodings.utf8 io.files
       io.pathnames kernel locals math
       music.notation.analysis music.notation.from-kern
       music.notation.lilypond music.notation.midi
       music.notation.model prettyprint sequences sorting ;
IN: scriabin-op72-vers-la-flamme

:: add-mark-to ( event kind -- event' )
    event clone dup marks>> kind <mark> suffix >>marks ;

:: pedal-first ( event -- event' )
    event tuplet-group? [
        event events>> rest
        event events>> first pedal-first prefix
        event clone swap >>events
    ] [
        event "pedal-start" add-mark-to
    ] if ;

:: pedal-last ( event -- event' )
    event tuplet-group? [
        event events>> but-last
        event events>> last pedal-last suffix
        event clone swap >>events
    ] [
        event "pedal-end" add-mark-to
    ] if ;

:: grace? ( event -- ? )
    event tuplet-group? [ f ] [
        event dup note-event? swap rest-event? or
        event chord-event? or [
            event marks>> [ kind>> "grace" = ] any?
        ] [ f ] if
    ] if ;

:: pedal-bar ( bar -- bar' )
    bar events>> dup empty? [ drop bar ] [
        dup [ grace? not ] find drop :> first-index
        dup length 1 - :> last-index
        [| event index |
            index first-index =
            [ event pedal-first ] [ event ] if
            index last-index = [ pedal-last ] when
        ] map-index bar clone swap >>events
    ] if ;

! Pedal change every bar, on the first voice of the
! first staff (interpretation, see header).
:: add-pedal ( score -- score' )
    score staves>> first dup staff-group?
    [ staves>> first ] when :> first-staff
    first-staff voices>> first :> first-voice
    first-voice bars>> [ pedal-bar ] map
    first-voice clone swap >>bars :> new-voice
    first-staff voices>> rest new-voice prefix
    first-staff clone swap >>voices :> new-staff
    score staves>> first staff-group? [
        score staves>> first staves>> rest new-staff prefix
        score staves>> first clone swap >>staves
        1array
    ] [
        new-staff 1array
    ] if score clone swap >>staves ;

:: render ( score name outdir -- )
    score name score-retune add-pedal :> tuned
    tuned validate-score length
    name write " validation issues: " write .
    tuned 112 score>midi-bytes
    outdir "scriabin-op72-" name append ".mid" append
    append-path binary set-file-contents
    name "equal" = [
        tuned >lilypond
        outdir "scriabin-op72-equal.ly" append-path
        utf8 set-file-contents
    ] when ;

:: main ( -- )
    command-line get dup length 0 > [
        first
    ] [
        drop "scriabin-op72.krn"
    ] if :> path
    command-line get dup length 1 > [ second ] [ drop "." ]
    if :> outdir
    path kern-file>notation-score/report
    :> report :> score
    "import report:" print report sort-keys .
    score validate-score length
    "validation issues: " write .
    score "equal" outdir render
    score "septimal" outdir render
    score "triadic" outdir render
    "done" print ;
MAIN: main
