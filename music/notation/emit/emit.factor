! Factor Music Words -- score to Factor DSL program emission.
!
! The inverse of authoring: score>factor-program turns a
! notation model score back into a complete, runnable Factor
! program in the authoring DSL (music.notation), the notation
! counterpart of music.optimize's emit-optimized. Evaluating
! the program defines a word score in the vocabulary
! emitted-score; calling it rebuilds an equal score: same
! sounding, same spelling, same LilyPond. Emission is
! deterministic and idempotent -- emitting the rebuilt score
! reproduces the program byte for byte -- so a score can be
! read, edited and re-emitted as a program. Combined with
! fold-repeats-score (music.notation.forms) the program shows
! the repeat structure instead of written-out repetitions.
!
! Style: comma collection, one bar per line, duration
! inheritance (a duration equal to the inherited one is
! omitted, exactly as normalization would re-derive it),
! pitch words including quarter-tone words, modifier words
! for marks, chord/tuplet/repeat words, barline, and
! key/time/clef changes and jump signs at their bars. A
! pitch whose ratio deviates from the tuning table by a
! power of the syntonic comma is the pitch word plus
! comma-up/comma-down adjustments. Anything that cannot be
! expressed exactly that way falls back to explicit model
! construction (step semi ratio pitch boa) rather than an
! approximation; what cannot be expressed at all throws.
! See the HELP article for the exactness contract and the
! normalization list.
USING: accessors arrays assocs combinators continuations
       kernel locals math math.order math.parser
       music.notation.model
       music.notation.tuning namespaces prettyprint
       sequences sequences.generalizations strings ;
IN: music.notation.emit

<PRIVATE

! Inherited duration while emitting one voice, mirroring
! normalization: scoped through tuplet and repeat bodies,
! not reset by barlines. Reset per voice.
SYMBOL: emit-inherited

: (spaces) ( n -- string ) " " <repetition> concat ;

! Rationals print as plain fractions (7/4, not unparse's
! mixed 1+3/4); strings and other literals use unparse,
! which escapes exactly.
:: (literal) ( object -- string )
    object rational? object integer? not and [
        object >fraction :> den :> num
        num number>string "/" append den number>string append
    ] [ object unparse ] if ;

! --- pitch emission ---
! A pitch word exists for octaves 0-8 and alter in
! -2..2 in half steps (music.notation.pitches plus
! music.notation.microtonal). Outside that, spelled with
! explicit coordinates still resolves through the tuning
! context. A ratio that is neither the table ratio nor a
! comma power away from it is emitted as explicit pitch
! construction, exact by definition.

:: (alter-suffix) ( letter alter -- string/f )
    alter {
        { -2 [ letter "e" = [ "ses" ] [
                   letter "a" = [ "seses" ] [ "eses" ] if
               ] if ] }
        { -3/2 [ "eseh" ] }
        { -1 [ "es" ] }
        { -1/2 [ "eh" ] }
        { 0 [ "" ] }
        { 1/2 [ "ih" ] }
        { 1 [ "is" ] }
        { 3/2 [ "isih" ] }
        { 2 [ "isis" ] }
        [ drop f ]
    } case ;

:: (pitch-word) ( pitch -- string/f )
    pitch pitch-letter pitch pitch-alter (alter-suffix) [
        :> suffix
        pitch pitch-octave dup 0 8 between? [
            pitch pitch-letter suffix append
            swap number>string append
        ] [ drop f ] if
    ] [ f ] if* ;

! Ratio the tuning context assigns to this spelling, or f
! when the spelling is outside the table (alter beyond
! -2..2, or not a multiple of 1/2).
:: (expected-ratio) ( pitch -- ratio/f )
    [ pitch step>> pitch semi>> spelled ratio>> ]
    [ drop f ] recover ;

! k when dev is (81/80)^k, else f. The search only moves
! toward 1, so crossing it without landing is failure.
:: (comma-power-step) ( d k remaining up? -- k/f )
    d 1 = [ k ] [
        remaining 0 = [ f ] [
            up? [
                d 1 < [ f ] [
                    d 80/81 * k 1 + remaining 1 - up?
                    (comma-power-step)
                ] if
            ] [
                d 1 > [ f ] [
                    d 81/80 * k 1 - remaining 1 - up?
                    (comma-power-step)
                ] if
            ] if
        ] if
    ] if ;

:: (comma-power) ( dev -- k/f )
    dev dup rational? swap 0 > and
    [ dev 0 512 dev 1 > (comma-power-step) ] [ f ] if ;

:: (comma-adjustments) ( k -- string )
    k 0 = [ "" ] [
        k 0 > "comma-up" "comma-down" ? :> word
        k abs 3 <= [
            k abs " " word append <repetition> concat
        ] [
            " " k abs number>string append
            " [ " append word append " ] times" append
        ] if
    ] if ;

:: (pitch-explicit) ( pitch -- string )
    pitch step>> (literal) " " append
    pitch semi>> (literal) append " " append
    pitch ratio>> (literal) append " pitch boa" append ;

:: (pitch-spelling) ( pitch -- string )
    pitch (pitch-word) [
        pitch step>> number>string " " append
        pitch semi>> (literal) append " spelled" append
    ] unless* ;

:: (pitch>factor) ( pitch -- string )
    pitch pitch?
    [ "cannot emit a missing pitch" throw ] unless
    pitch (expected-ratio) [
        pitch ratio>> swap / (comma-power) [
            :> k pitch (pitch-spelling)
            k (comma-adjustments) append
        ] [ pitch (pitch-explicit) ] if*
    ] [ pitch (pitch-explicit) ] if* ;

! --- mark emission ---
! Simple marks are one modifier word. A mark whose value
! or placement the authoring word cannot reproduce throws
! rather than silently changing the model.

CONSTANT: mark-words
    H{ { "tie" "tie" } { "tenuto" "tenuto" }
       { "staccato" "staccato" } { "accent" "accent" }
       { "marcato" "marcato" } { "fermata" "fermata" }
       { "prall" "prall" } { "mordent" "mordent" }
       { "turn" "turn" } { "trill" "trill" }
       { "arpeggio" "arpeggio" }
       { "slur-start" "slur-start" } { "slur-end" "slur-end" }
       { "phrase-slur-start" "phrase-slur-start" }
       { "phrase-slur-end" "phrase-slur-end" }
       { "cresc-start" "cresc-start" }
       { "cresc-end" "cresc-end" }
       { "dim-start" "dim-start" } { "dim-end" "dim-end" }
       { "pedal-start" "pedal-start" }
       { "pedal-end" "pedal-end" }
       { "beam-start" "beam-start" } { "beam-end" "beam-end" }
       { "ottava-end" "ottava-end" }
       { "forced-accidental" "forced-accidental" }
       { "cautionary-accidental" "cautionary-accidental" }
       { "pp" "pp" } { "p" "piano" } { "mp" "mp" }
       { "mf" "mf" } { "f" "forte" } { "ff" "ff" }
       { "sfz" "sfz" } }

:: (check-plain-mark) ( mark -- )
    mark value>> mark placement>> or
    [ "mark " mark kind>> append
      " carries a value or placement no authoring word reproduces"
      append throw ] when ;

:: (mark>factor) ( mark -- string )
    mark kind>> :> kind
    {
        { [ kind mark-words key? ]
          [ mark (check-plain-mark) kind mark-words at ] }
        { [ kind "grace" = ]
          [ mark placement>>
            [ "grace mark placement cannot be emitted" throw ]
            when
            mark value>> {
                { f [ "grace" ] }
                { "acciaccatura" [ "acciaccatura" ] }
                { "appoggiatura" [ "appoggiatura" ] }
                [ "unknown grace kind cannot be emitted" throw ]
            } case ] }
        { [ kind "fingering" = ]
          [ mark placement>>
            [ "fingering placement cannot be emitted" throw ]
            when
            mark value>> dup integer?
            [ number>string " fingering" append ]
            [ drop "fingering value is not an integer" throw ]
            if ] }
        { [ kind "text" = ]
          [ mark value>> :> text
            text dup string? [ empty? not ] [ drop f ] if
            [ "text mark value is not a non-empty string" throw ]
            unless
            text (literal)
            mark placement>> {
                { f [ " text-above" ] }
                { "above" [ " text-above" ] }
                { "below" [ " text-below" ] }
                [ "text placement cannot be emitted" throw ]
            } case append ] }
        { [ kind "ottava-start" = ]
          [ mark placement>>
            [ "ottava placement cannot be emitted" throw ] when
            mark value>> {
                { 1 [ "ottava-up" ] }
                { -1 [ "ottava-down" ] }
                [ dup number?
                  [ (literal) " ottava-start" append ]
                  [ drop "ottava level is not a number" throw ]
                  if ]
            } case ] }
        [ "mark kind " kind append
          " has no authoring word; cannot emit exactly" append
          throw ]
    } cond ;

: (marks>factor) ( marks -- string )
    [ (mark>factor) " " swap append ] map concat ;


! --- duration emission ---
! A duration equal to the inherited one emits nothing;
! normalization re-derives it. Letter words cover w..s
! and dotted forms; anything else is dur with the exact
! fraction. Emitting a duration updates the inherited
! state, mirroring normalization.

CONSTANT: duration-words
    H{ { 1 "w" } { 1/2 "h" } { 1/4 "q" } { 1/8 "e" }
       { 1/16 "s" } { 3/2 "w." } { 3/4 "h." } { 3/8 "q." }
       { 3/16 "e." } { 3/32 "s." } }

:: (duration-token) ( duration -- string )
    duration dup number? [ 0 > ] [ drop f ] if
    [ "event duration is missing or not positive; normalize first"
      throw ] unless
    duration emit-inherited get = [ "" ] [
        duration emit-inherited set
        duration duration-words at [
            " " swap append
        ] [
            " " duration (literal) append " dur" append
        ] if*
    ] if ;

! Join collected items with commas, breaking the line
! after items whose break flag is set (barlines). Items
! may themselves span lines; indent is the column the
! continuation lines align to.
:: (join-items) ( items breaks indent -- string )
    "" :> out! f :> brk!
    items breaks zip [| pair |
        out empty? [
            brk [ " ,\n" indent (spaces) append ]
            [ " , " ] if out swap append out!
        ] unless
        out pair first append out!
        pair second brk!
    ] each
    out ;

DEFER: (event>factor)

! Events as collected items, no trailing comma. The
! caller adds " ," before a closing bracket.
:: (events>factor) ( events indent -- string )
    events [ indent (event>factor) ] map
    events [ barline-marker? ] map
    indent (join-items) ;

! A nested collected quotation: [ items , ] with the
! inherited duration scoped -- inner changes do not leak,
! as in normalization. Empty is [ ].
:: (scoped-quotation) ( events indent -- string )
    emit-inherited get :> saved
    events indent 2 + (events>factor) :> inner
    saved emit-inherited set
    inner empty? [ "[ ]" ] [
        "[ " inner append " , ]" append
    ] if ;

:: (head>factor) ( head -- string )
    head pitch>> (pitch>factor)
    head marks>> (marks>factor) append ;

:: (chord>factor) ( event indent -- string )
    event heads>> [ (head>factor) ] map :> heads
    heads empty? [ "[ ] cmn-raw chord" ] [
        "[ " heads " , " join append " , ] cmn-raw chord" append
    ] if
    event duration>> (duration-token) append
    event marks>> (marks>factor) append ;

:: (rest>factor) ( event -- string )
    event marks>> :> marks
    "" :> base! marks :> rest-marks!
    event spacer-event? [
        "spacer" base!
        marks [ kind>> "spacer" = ] find drop :> index
        index marks remove-nth rest-marks!
    ] [ "r" base! ] if
    base event duration>> (duration-token) append
    rest-marks (marks>factor) append ;

:: (tuplet>factor) ( event indent -- string )
    event events>> indent (scoped-quotation)
    " cmn-raw" append
    event scale>> event label>> 2array {
        { { 2/3 "3/2" } [ " triplet" ] }
        { { 4/5 "5/4" } [ " quintuplet" ] }
        [ drop
          event label>> string?
          [ "tuplet label is not a string" throw ] unless
          " " event scale>> (literal) append
          " " append event label>> (literal) append
          " tuplet" append ]
    } case append ;

! Repeat shapes: two empty alternatives is repeat-twice,
! k empty is repeat-times, two non-empty endings is
! repeat-volta, and everything else (three or more
! endings, mixed empty and non-empty, no alternatives)
! is the general repeat-endings. Each alternative is
! emitted from the same inherited duration as the body.
:: (repeat>factor) ( event indent -- string )
    event body>> indent (scoped-quotation) :> body
    event alternatives>> :> alts
    alts [ empty? ] all? alts empty? not and [
        alts length 2 = [
            body " repeat-twice" append
        ] [
            body " " append alts length number>string append
            " repeat-times" append
        ] if
    ] [
        alts length 2 =
        alts [ empty? not ] all? and [
            body "\n" append indent (spaces) append
            alts first indent (scoped-quotation) append
            "\n" append indent (spaces) append
            alts second indent (scoped-quotation) append
            " repeat-volta" append
        ] [
            body "\n" append indent (spaces) append
            "{ " append
            alts [ indent 2 + (scoped-quotation) ] map
            dup empty? [ drop "" ] [
                "\n" indent 2 + (spaces) append join
            ] if append
            " } repeat-endings" append
        ] if
    ] if ;

:: (key-change>factor) ( tonic mode -- string )
    tonic (pitch>factor) " " append
    mode dup string?
    [ "key mode is not a string" throw ] unless
    (literal) append " key-change" append ;

:: (time-change>factor) ( time -- string )
    time check-time-signature drop
    time first number>string " " append
    time second number>string append " time-change" append ;

:: (clef-change>factor) ( clef -- string )
    clef check-clef drop
    clef (literal) " clef-change" append ;

:: (jump>factor) ( kind -- string )
    kind jump-kind?
    [ kind ]
    [ "unknown jump marker kind cannot be emitted" throw ]
    if ;

:: (event>factor) ( event indent -- string )
    {
        { [ event note-event? ]
          [ event pitch>> (pitch>factor)
            event duration>> (duration-token) append
            event marks>> (marks>factor) append ] }
        { [ event chord-event? ]
          [ event indent (chord>factor) ] }
        { [ event rest-event? ] [ event (rest>factor) ] }
        { [ event tuplet-group? ]
          [ event indent (tuplet>factor) ] }
        { [ event repeat-section? ]
          [ event indent (repeat>factor) ] }
        { [ event barline-marker? ] [ "barline" ] }
        { [ event key-change-marker? ]
          [ event tonic>> event mode>> (key-change>factor) ] }
        { [ event time-change-marker? ]
          [ event time>> (time-change>factor) ] }
        { [ event clef-change-marker? ]
          [ event clef>> (clef-change>factor) ] }
        { [ event jump-marker? ]
          [ event kind>> (jump>factor) ] }
        { [ event pitch? ]
          [ event (pitch>factor) ] }
        [ "event of unknown type cannot be emitted" throw ]
    } cond ;

! --- bar and voice emission ---
! Bar attributes become head markers (key, time, clef,
! head jump signs) and tail jump signs, in that canonical
! order. Unknown attribute keys throw: dropping them
! would change the model silently.

:: (bar-head-items) ( bar -- items )
    bar attributes>> dup [ keys ] [ drop { } ] if
    [ { "key" "time" "clef" "jumps" } member? not ] filter
    dup empty? not [
        first "bar attribute " swap append
        " cannot be emitted" append throw
    ] [ drop ] if
    { } :> items!
    bar bar-key [ :> key
        items key tonic>> key mode>> (key-change>factor)
        suffix items!
    ] when*
    bar bar-time [
        items swap (time-change>factor) suffix items!
    ] when*
    bar bar-clef [
        items swap (clef-change>factor) suffix items!
    ] when*
    bar bar-jump-markers [ jump-head-kind? ] filter
    [ (jump>factor) ] map items swap append items!
    items ;

:: (bar-tail-items) ( bar -- items )
    bar bar-jump-markers [ jump-tail-kind? ] filter
    [ (jump>factor) ] map ;

! A bar whose only content is tail jump signs, after the
! first bar, cannot be written in the stream: voice
! folding would attach the signs to the previous bar.
! Such bars emit empty and the signs are applied with
! jump-marker-at after the voice quotation.
:: (tail-only-bar?) ( bar index -- ? )
    index 0 >
    bar events>> empty? and
    bar (bar-head-items) empty? and
    bar (bar-tail-items) empty? not and ;

:: (bar-items) ( bar index indent -- items )
    bar (bar-head-items)
    bar events>> [ indent (event>factor) ] map append
    bar index (tail-only-bar?)
    [ ] [ bar (bar-tail-items) append ] if ;

:: (voice-adjustments) ( voice -- string )
    "" :> out!
    voice stem>> dup [
        dup "up" = [ drop " stem-up" ] [
            dup "down" = [ drop " stem-down" ] [
                " clone " swap (literal) append " >>stem" append
            ] if
        ] if out swap append out!
    ] [ drop ] if
    voice bars>> [| bar index |
        bar index (tail-only-bar?) [
            bar bar-jump-markers [ jump-tail-kind? ] filter
            [| kind |
                out " " append index number>string append
                " " append kind (literal) append
                " jump-marker-at" append out!
            ] each
        ] when
    ] each-index
    out ;

! Voice quotation expression at the given indent (the
! column of the opening bracket). Bars are one per line;
! a trailing barline appears only when the last bar is
! empty, which is how folding reads it back. A voice
! with no bars at all has no stream form and is built
! explicitly.
:: (voice>factor) ( voice indent -- string )
    1/4 emit-inherited set
    voice bars>> empty? [
        "{ } f voice-part boa"
    ] [
        voice bars>> [| bar index |
            bar index indent 2 + (bar-items)
        ] map-index :> bars
        bars first :> items!
        bars rest [| bar |
            items "barline" suffix bar append items!
        ] each
        bars last empty? bars length 1 > and [
            items "barline" suffix items!
        ] when
        items empty? [ "[ ] voice" ] [
            "[ " items
            items [ "barline" = ] map
            indent 2 + (join-items) append
            " , ] voice" append
        ] if
    ] if
    voice (voice-adjustments) append ;

! --- staff and score emission ---
! Sequences of voices/staves are built with 1array..4array
! or narray: an array literal would not execute the voice
! quotations inside it.

:: (sequence>factor) ( items indent -- string )
    items empty? [ "{ }" ] [
        items first
        items rest [| item |
            "\n" indent (spaces) append item append append
        ] each
        " " append items length number>string append
        items length 4 <= "array" "narray" ? append
    ] if ;

:: (staff>factor) ( staff indent -- string )
    staff voices>>
    [ indent (voice>factor) ] map indent (sequence>factor)
    staff clef>> {
        { "treble" [ " treble-staff" append ] }
        { "bass" [ " bass-staff" append ] }
        [ dup string?
          [ (literal) "\n" append indent (spaces) append
            swap append " make-staff" append ]
          [ drop "staff clef is not a string" throw ] if ]
    } case ;

DEFER: (item>factor)

:: (item>factor) ( item indent -- string )
    item staff-group? [
        item staves>>
        [ indent (item>factor) ] map indent (sequence>factor)
        item kind>> {
            { "PianoStaff" [ " piano-staff" append ] }
            [ dup string?
              [ (literal) "\n" append indent (spaces) append
                swap append " make-staff-group" append ]
              [ drop "staff-group kind is not a string" throw ]
              if ]
        } case
    ] [
        item staff?
        [ item indent (staff>factor) ]
        [ "score staves hold a non-staff value" throw ] if
    ] if ;

! Tuning name to table word and assoc. An unknown name
! throws: the context the pitches were resolved under is
! part of the score, and guessing another table would
! change every ratio.
:: (tuning-word) ( name -- word assoc )
    name {
        { "triadic" [ "triadic-tuning" triadic-tuning ] }
        { "fifth-chain"
          [ "fifth-chain-tuning" fifth-chain-tuning ] }
        [ "unknown tuning-name " name (literal) append
          "; cannot emit" append throw ]
    } case ;

:: (header-line) ( out value word indent -- out' )
    value [
        out "\n" append indent (spaces) append
        value (literal) append word append
    ] [ out ] if ;

:: (header>factor) ( score indent -- string )
    "" score title>> " score-title" indent (header-line)
    score composer>> " score-composer" indent (header-line)
    score opus>> " score-opus" indent (header-line)
    score paper>> " score-paper" indent (header-line) ;

! The tonic is emitted as explicit pitch construction:
! it is the anchor every pitch word resolves against, so
! it must not itself depend on the ambient context when
! the emitted program runs. Header slots are always set
! explicitly (mode, tuning-name, reference, time), so
! the rebuilt score does not depend on <score> defaults
! under the context either.
:: (score>factor) ( score -- string )
    score tonic>> pitch?
    [ "score tonic is not a pitch" throw ] unless
    score tuning-name>> (tuning-word) drop :> tuning
    "! Emitted by score>factor-program (music.notation.emit).\n"
    "! Evaluate, then call score in emitted-score.\n"
    append
    "USING: accessors arrays kernel locals make math music.notation\n"
    append
    "       music.notation.microtonal music.notation.model\n"
    append
    "       music.notation.pitches music.notation.tuning\n"
    append
    "       sequences sequences.generalizations ;\n" append
    "IN: emitted-score\n\n" append
    ":: score ( -- score )\n" append
    "    " append score tonic>> (pitch-explicit) append
    " :> tonic\n" append
    "    tonic [\n" append
    "        " append tuning append " [\n" append
    "            " append
    score staves>> [ 12 (item>factor) ] map
    12 (sequence>factor) append
    " <score>\n" append
    "            tonic >>tonic\n" append
    "            " append score mode>> (literal) append
    " >>mode\n" append
    "            " append score tuning-name>> (literal) append
    " >>tuning-name\n" append
    "            " append score reference>> (literal) append
    " >>reference\n" append
    "            " append score time>> (literal) append
    " >>time" append
    score partial>> dup [
        dup number?
        [ "partial is not a number" throw ] unless
        "\n            " swap (literal) append
        " pickup" append append
    ] [ drop ] if
    score 12 (header>factor) append
    "\n        ] with-tuning\n" append
    "    ] with-tonic ;\n" append ;

PRIVATE>

! voice>factor-quotation emits one voice as an authoring
! expression ([ ... ] voice, plus stem and jump-marker-at
! adjustments where the stream cannot say it). Pitch
! ratios are read against the current tonic/tuning
! context, so the quotation must be evaluated under the
! same context the voice was authored in;
! score>factor-program sets that context itself.
: voice>factor-quotation ( voice -- string )
    0 (voice>factor) ;

! score>factor-program emits a complete runnable program
! (see the file header). The score's tonic and tuning
! table become the context pitch words resolve under, so
! ratios round-trip exactly.
:: score>factor-program ( score -- string )
    score tuning-name>> (tuning-word) :> assoc drop
    score tonic>> [ assoc [ score (score>factor) ]
                     with-tuning ] with-tonic ;
