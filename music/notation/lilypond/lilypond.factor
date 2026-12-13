! Factor Music Words -- LilyPond engraving projection.
!
! Renders the notation model as LilyPond text with absolute pitch
! names. Accidental display is LilyPond's job: we emit \key and
! absolute spellings, plus ! / ? for forced/cautionary marks.
! Exact ratios are not representable in ordinary spelling; they
! stay in the model and in the sounding projection.
USING: accessors arrays assocs combinators kernel locals math
       math.parser music.notation.model sequences splitting strings ;
IN: music.notation.lilypond

<PRIVATE

:: (alter-suffix) ( letter alter -- string )
    alter {
        { -2 [ letter { "e" "a" } member?
               [ letter "e" = "ses" "seses" ? ] [ "eses" ] if ] }
        { -1 [ "es" ] }
        { 0 [ "" ] }
        { 1 [ "is" ] }
        { 2 [ "isis" ] }
        [ "alter outside -2..2" throw ]
    } case ;

:: (octave-marks) ( octave -- string )
    octave 3 - dup 0 > [
        "'" <repetition> concat
    ] [
        dup 0 < [ neg "," <repetition> concat ] [ drop "" ] if
    ] if ;

: (pitch-name) ( pitch -- string )
    [ pitch-letter ] [ dup pitch-letter swap pitch-alter
                         (alter-suffix) ] bi append ;

PRIVATE>

: pitch>lilypond ( pitch -- string )
    [ (pitch-name) ] [ pitch-octave (octave-marks) ] bi append ;

<PRIVATE

CONSTANT: base-durations
    { { 1 "1" } { 1/2 "2" } { 1/4 "4" } { 1/8 "8" }
      { 1/16 "16" } { 1/32 "32" } { 1/64 "64" } }

:: (duration>lilypond) ( duration -- string )
    base-durations
    [| pair | pair second duration pair first / 2array ] map
    [ second { 1 3/2 7/4 } member? ] find nip [
        first2 :> factor :> name
        name factor { { 1 "" } { 3/2 "." } { 7/4 ".." } } at append
    ] [ "nonstandard duration; write it as tied notes" throw ] if* ;

: (escape-text) ( string -- string' )
    "\\" "\\\\" replace "\"" "\\\"" replace ;

:: (mark>lilypond) ( mark -- string )
    mark kind>> :> kind
    kind "fingering" = [
        mark value>> number>string "-" swap append
    ] [
        kind "text" = [
            "^\\markup { \"" mark value>> (escape-text) append
            "\" }" append
        ] [
            kind H{
                { "tie" "~" }
                { "tenuto" "--" } { "staccato" "-." }
                { "accent" "->" } { "marcato" "-^" }
                { "fermata" "\\fermata" }
                { "slur-start" "(" } { "slur-end" ")" }
                { "phrase-slur-start" "\\(" }
                { "phrase-slur-end" "\\)" }
                { "cresc-start" "\\<" } { "cresc-end" "\\!" }
                { "dim-start" "\\>" } { "dim-end" "\\!" }
                { "beam-start" "[" } { "beam-end" "]" }
                { "pedal-start" "\\sustainOn" }
                { "pedal-end" "\\sustainOff" }
                { "pp" "\\pp" } { "p" "\\p" } { "mp" "\\mp" }
                { "mf" "\\mf" } { "f" "\\f" } { "ff" "\\ff" }
                { "sfz" "\\sfz" }
            } at "" or
        ] if
    ] if ;

! Forced/cautionary accidental signs go before the duration;
! every other mark is a suffix in authoring order.
: (accidental-sign) ( marks -- string )
    dup "forced-accidental" has-mark? [
        drop "!"
    ] [
        "cautionary-accidental" has-mark? "?" "" ?
    ] if ;

: (marks>lilypond) ( marks -- string )
    [ (mark>lilypond) ] map concat ;

! Ottava is a prefix command, not a suffix: \ottava #n before
! the event carrying the start mark (notes are entered at
! sounding pitch; LilyPond shifts the display), \ottava #0
! before the end event, which is outside the span. Marks keep
! authoring order, so an end+start pair changes level cleanly.
:: (ottava-mark>lilypond) ( mark -- string )
    mark kind>> "ottava-start" =
    [ "\\ottava #" mark value>> number>string append " " append ]
    [ "\\ottava #0 " ] if ;

: (ottava-prefix) ( marks -- string )
    [ kind>> { "ottava-start" "ottava-end" } member? ] filter
    [ (ottava-mark>lilypond) ] map concat ;

:: (head>lilypond) ( head -- string )
    head pitch>> pitch>lilypond
    head marks>> (accidental-sign) append
    head marks>> (marks>lilypond) append ;

DEFER: (event>lilypond)

: (events>lilypond) ( events -- string )
    [ (event>lilypond) ] map " " join ;

:: (note>lilypond) ( event -- string )
    event marks>> (ottava-prefix)
    event pitch>> pitch>lilypond append
    event marks>> (accidental-sign) append
    event duration>> (duration>lilypond) append
    event marks>> (marks>lilypond) append ;

:: (grace>lilypond) ( event -- string )
    event marks>> "grace" find-mark value>> :> kind
    event marks>> (ottava-prefix)
    kind "acciaccatura" = "\\acciaccatura" "\\grace" ? append
    " { " append
    event clone dup marks>>
    [ kind>> { "grace" "ottava-start" "ottava-end" } member? not ]
    filter >>marks (note>lilypond) append
    " }" append ;

! All-empty alternatives encode a plain repeat: the count is
! the number of alternatives, one per playing of the body
! (repeat-twice is { { } { } }). This matches the sounding
! projection, which plays body+alternative per alternative.
:: (repeat>lilypond) ( event -- string )
    event alternatives>> :> alts
    alts [ empty? ] all? [
        "\\repeat volta "
        alts length number>string append
        " { " append
        event body>> (events>lilypond) append " }" append
    ] [
        "\\repeat volta " alts length number>string append " { "
        append event body>> (events>lilypond) append
        " } \\alternative { " append
        alts [ "{ " swap (events>lilypond) append " }" append ]
        map " " join append " }" append
    ] if ;

:: (chord>lilypond) ( event -- string )
    event marks>> (ottava-prefix) "<" append
    event heads>> [ (head>lilypond) ] map " " join append
    ">" append
    event duration>> (duration>lilypond) append
    event marks>> (marks>lilypond) append ;

:: (rest>lilypond) ( event -- string )
    event marks>> (ottava-prefix)
    event spacer-event? "s" "r" ? append
    event duration>> (duration>lilypond) append
    event marks>> (marks>lilypond) append ;

:: (tuplet>lilypond) ( event -- string )
    "\\tuplet " event label>> append " { " append
    event events>> (events>lilypond) append " }" append ;

: (event>lilypond) ( event -- string )
    {
        { [ dup grace-event? ] [ (grace>lilypond) ] }
        { [ dup note-event? ] [ (note>lilypond) ] }
        { [ dup chord-event? ] [ (chord>lilypond) ] }
        { [ dup rest-event? ] [ (rest>lilypond) ] }
        { [ dup tuplet-group? ] [ (tuplet>lilypond) ] }
        { [ dup repeat-section? ] [ (repeat>lilypond) ] }
        { [ dup barline-marker? ] [ drop "|" ] }
        [ drop "" ]
    } cond ;

: (bar>lilypond) ( bar -- string )
    events>> (events>lilypond) ;

: (voice>lilypond) ( voice -- string )
    bars>> [ (bar>lilypond) ] map " | " join ;

:: (staff>lilypond) ( staff context -- string )
    "\\new Staff { \\clef " staff clef>> append " " append
    context append :> prefix
    staff voices>> [ (voice>lilypond) ] map :> voices
    voices length 1 = [
        "{ " voices first append " }" append
    ] [
        "<< { " voices first append " }" append
        voices rest [ " \\\\ { " swap append " }" append ] map
        concat append " >>" append
    ] if " }" append prefix swap append ;

:: (key>lilypond) ( score -- string )
    "\\key " score tonic>> (pitch-name) append
    " \\" append score mode>> append " " append ;

:: (time>lilypond) ( score -- string )
    score time>> [
        first2 [ number>string ] bi@ "/" glue
        "\\time " swap append " " append
    ] [ "" ] if* ;

! \partial goes in every staff before the first bar, so bar
! numbering starts at the first full bar.
:: (partial>lilypond) ( score -- string )
    score partial>> [
        (duration>lilypond) "\\partial " swap append " " append
    ] [ "" ] if* ;

DEFER: (score-item>lilypond)

:: (staff-group>lilypond) ( group context -- string )
    "\\new " group kind>> append " << " append
    group staves>> [ context (score-item>lilypond) ] map
    " " join append " >>" append ;

: (score-item>lilypond) ( item context -- string )
    over staff-group?
    [ (staff-group>lilypond) ] [ (staff>lilypond) ] if ;

PRIVATE>

! >lilypond renders a score, staff, voice, bar, event, or a
! sequence of events.
: >lilypond ( x -- string )
    {
        { [ dup score? ]
          [ [ staves>> ]
            [ [ (key>lilypond) ] [ (time>lilypond) ]
              [ (partial>lilypond) ] tri append append ] bi
            [ (score-item>lilypond) ] curry map "\n" join ] }
        { [ dup staff-group? ] [ "" (staff-group>lilypond) ] }
        { [ dup staff? ] [ "" (staff>lilypond) ] }
        { [ dup voice-part? ] [ (voice>lilypond) ] }
        { [ dup bar? ] [ (bar>lilypond) ] }
        { [ dup sequence? ] [ (events>lilypond) ] }
        [ (event>lilypond) ]
    } cond ;
