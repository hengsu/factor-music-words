! Factor Music Words -- ABC notation export projection.
!
! Renders a score as ABC text (abcnotation.com), the reverse
! direction of the music.abc importer, and verified against
! it by round-trip tests. Header X/T/C/M/L/V/K comes from the
! score (title/subtitle/composer only when set, the
! subtitle as a second T: line, L: fixed at 1/8 so a
! quarter note is length 2, an eighth length 1, a sixteenth
! /2); every voice of every staff becomes one V: voice in
! staff order, declared with its staff clef and, when the
! staff or its group is named, name="..." (the importer
! does not read it back). Accidentals
! follow the usual state machine -- key signature plus
! bar-local memory per exact step, reset at barlines -- so a
! note carries an accidental only when its alter differs from
! the effective one, or when forced/cautionary marks demand
! it (cautionary and parenthesized both in parentheses:
! ABC has one parenthesized form, so the distinction
! between them is lost). Rehearsal marks render as
! [P:label] inline part fields (an automatic mark
! writes its computed letter, counted per voice; the
! importer skips [P:...], so the mark itself does not
! survive a round trip, the notes do). Notehead changes
! have no ABC form and are dropped. Chords, tuplets (nested
! tuplets flattened to one marker with the combined scale),
! rests (spacer = x), ties, grace notes ({..}, {/..} for an
! acciaccatura), repeats with first/second endings, and
! mid-score key/meter/clef changes ([K:..], [M:..],
! [V:n clef=..], emitted in every voice they govern, as the
! LilyPond projection prints them in every staff) all render.
! A clef-change marker inside a bar renders [V:n clef=..]
! at its position; a staff-change marker renders the
! target staff's clef the same way (ABC voices have no
! staff identity to move between, so the move itself is
! lost and only the clef follows the voice).
! A transposing staff writes written pitch and written
! key, with transpose=<semitones> on each of its voices'
! V: header lines (the ABC 2.1 voice property: playback
! transposes by that many semitones, print is unchanged).
! Only the chromatic interval survives -- the diatonic
! spelling and exact ratio are lost, and a half-integer
! chromatic interval throws. The music.abc importer does
! not read transpose= back.
! Tempo marks render as [Q:1/4=72] inline fields and
! "^rit." / "^accel." / "^a tempo" annotations (span
! ends print nothing).
! Jump signs render as !segno!/!coda! decorations and quoted
! annotations ("^D.C. al Fine").
! Lyrics render as one w: line per verse after the
! voice's music line, aligned syllable by syllable as the
! ABC standard counts: grace notes, rests and spacers take
! no syllable, tied notes count separately. A syllable
! hyphenates to the next with begin/middle syllabic, a
! note without a syllable in that verse is * (or _ while
! an extender runs), spaces inside a syllable become ~,
! and a hyphen inside the text is escaped \-. The token
! walk mirrors the music walk, including textual repeat
! expansion, so tokens count the written ABC notes. The
! music.abc importer does not read w: lines back.
!
! Documented losses. ABC has no just-intonation ratio,
! tuning table, reference pitch, opus, paper block, pickup
! declaration (the first bar is simply short), stem
! direction, or staff grouping: voices flatten to V:1..n
! and an ensemble section name is dropped with the
! grouping (part names survive as name=).
! A quarter-tone (half-integer) alter cannot be spelled and
! throws rather than rounding. A plain repeat played other
! than twice, a volta with other than two endings or an
! empty ending, and a nested repeat are written out
! textually (sounding events preserved, repeat notation
! lost), because ABC repeat barlines and the importer only
! expand the two-playing forms. A tie on some but not all
! chord heads is written inside the chord ([C-E-G]2), which
! the importer does not read back. Pedal, ottava and beam
! marks are dropped; the importer additionally skips grace
! notes, decorations, annotations and jump signs, ignores
! [M:..] and clef changes, and reads a cautionary
! accidental's following length as unit length, so those do
! not survive a round trip through music.abc (pitches,
! durations, bars and repeat expansion otherwise do).
USING: accessors arrays ascii assocs combinators kernel locals
       math math.parser music.notation.model
       sequences sequences.generalizations sets splitting
       strings vectors ;
IN: music.notation.abc

<PRIVATE

! Rendering state for one voice: the key/meter/clef in force
! and the bar-local accidental memory (step -> alter).
TUPLE: abc-state key time clef memory id staff-index
       group-indices group-clefs unions bar-index
       rehearsal-count ;

! Score-wide declarations collected by bar index: key and
! meter and jump signs govern every voice, clef governs the
! voices of one staff (clefs maps staff index to such a map).
TUPLE: abc-unions key time jumps clefs ;

! --- header fields ---

: (field-text) ( string -- string' )
    "\n" " " replace "\r" " " replace ;

:: (key>abc) ( key -- string )
    key tonic>> pitch-alter :> alter
    alter { -1 0 1 } member?
    [ "key tonic alter outside -1..1; ABC export cannot spell it"
      throw ] unless
    key mode>> H{
        { "major" "" } { "ionian" "" } { "minor" "m" }
        { "aeolian" "m" } { "dorian" "dor" }
        { "mixolydian" "mix" } { "lydian" "lyd" }
        { "phrygian" "phr" } { "locrian" "loc" }
    } at [ "unknown mode" throw ] unless* :> suffix
    key tonic>> pitch-letter >upper
    alter { { -1 "b" } { 0 "" } { 1 "#" } } at append
    suffix append ;

: (time>abc) ( time -- string )
    [ first number>string ] [ second number>string ] bi
    "/" glue ;

! --- pitches and lengths ---

! The alter the key signature gives a letter.
:: (key-alter) ( key letter -- alter )
    key key-fifths :> fifths
    fifths 0 = [ 0 ] [
        fifths abs <iota> [
            7 mod fifths 0 > "fcgdaeb" "beadgcf" ? nth
            letter first =
        ] count fifths 0 > 1 -1 ? *
    ] if ;

:: (effective-alter) ( state pitch -- alter )
    pitch step>> state memory>> at [
        state key>> pitch pitch-letter (key-alter)
    ] unless* ;

:: (accidental>abc) ( alter -- string )
    alter H{
        { -2 "__" } { -1 "_" } { 0 "=" } { 1 "^" } { 2 "^^" }
    } at [ "alter outside -2..2 in half steps; ABC export "
           "cannot spell it" append throw ] unless* ;

:: (pitch-name>abc) ( pitch -- string )
    pitch pitch-letter :> letter
    pitch pitch-octave :> octave
    octave 5 >= [
        letter octave 5 - "'" <repetition> concat append
    ] [
        letter >upper 4 octave - "," <repetition> concat append
    ] if ;

! One pitch with its accidental decided against the state;
! the bar memory updates to this alter (the importer updates
! its map the same way, chord heads included).
:: (pitch>abc) ( pitch marks state -- string )
    pitch pitch-alter :> alter
    alter integer? alter abs 2 <= and
    [ "alter outside -2..2 in half steps; ABC export "
      "cannot spell it" append throw ] unless
    marks "cautionary-accidental" has-mark?
    marks "parenthesized-accidental" has-mark? or
    :> cautionary?
    cautionary?
    marks "forced-accidental" has-mark? or
    alter state pitch (effective-alter) = not or :> show?
    show? [ alter (accidental>abc) ] [ "" ] if :> accidental
    accidental pitch (pitch-name>abc) append
    cautionary? show? and
    [ "(" swap append ")" append ] when
    alter pitch step>> state memory>> set-at ;

! Length multiplier against L:1/8: a quarter is 2, an eighth
! is omitted, a sixteenth is /2, a dotted quarter is 3.
:: (length>abc) ( duration -- string )
    duration dup number? [ 0 > ] [ drop f ] if
    [ "event duration missing; normalize before ABC export"
      throw ] unless
    duration 8 * :> multiplier
    multiplier 1 = [ "" ] [
        multiplier integer? [ multiplier number>string ] [
            multiplier numerator 1 = [
                "/" multiplier denominator number>string append
            ] [
                multiplier numerator number>string "/"
                append multiplier denominator number>string
                append
            ] if
        ] if
    ] if ;

! --- marks ---

:: (metronome>abc) ( mark -- string )
    mark value>> first2 :> bpm :> duration
    "[Q:" duration numerator number>string append
    "/" append duration denominator number>string append
    "=" append bpm number>string append "]" append ;

:: (mark>abc) ( mark st -- string )
    mark kind>> :> kind
    kind "rehearsal" = [
        mark value>> rehearsal-label [
            st rehearsal-count>> auto-rehearsal-label
            st dup rehearsal-count>> 1 +
            >>rehearsal-count drop
        ] unless*
        "[P:" swap (field-text)
        "]" "" replace "[" "" replace append "] " append
    ] [
    kind "metronome" = [ mark (metronome>abc) ] [
    kind "fingering" = [
        "!" mark value>> number>string append "!" append
    ] [
        kind "text" = [
            mark placement>> "below" = "\"_" "\"^" ?
            mark value>> (field-text) "\"" "" replace append
            "\"" append
        ] [
            kind H{
                { "staccato" "." } { "tenuto" "!tenuto!" }
                { "accent" "!>!" } { "marcato" "!^!" }
                { "fermata" "!fermata!" }
                { "down-bow" "!downbow!" } { "up-bow" "!upbow!" }
                { "pizzicato" "\"^pizz.\"" }
                { "arco" "\"^arco\"" }
                { "con-sordino" "\"^con sord.\"" }
                { "senza-sordino" "\"^senza sord.\"" }
                { "breath" "!breath!" }
                { "prall" "!prall!" } { "mordent" "!mordent!" }
                { "turn" "!turn!" } { "trill" "!trill!" }
                { "arpeggio" "!arpeggio!" }
                { "slur-start" "(" } { "slur-end" ")" }
                { "phrase-slur-start" "((" }
                { "phrase-slur-end" "))" }
                { "cresc-start" "!crescendo(!" }
                { "cresc-end" "!crescendo)!" }
                { "dim-start" "!diminuendo(!" }
                { "dim-end" "!diminuendo)!" }
                { "pp" "!pp!" } { "p" "!p!" } { "mp" "!mp!" }
                { "mf" "!mf!" } { "f" "!f!" } { "ff" "!ff!" }
                { "sfz" "!sfz!" }
                { "ritardando-start" "\"^rit.\"" }
                { "accelerando-start" "\"^accel.\"" }
                { "a-tempo" "\"^a tempo\"" }
            } at "" or
        ] if
    ] if ] if ] if ;

:: (decorations>abc) ( marks st -- string )
    marks [ st (mark>abc) ] map "" join ;

PRIVATE>

<PRIVATE

DEFER: (event>abc)
DEFER: (events>abc)

:: (note>abc) ( event state -- string )
    event marks>> state (decorations>abc)
    event pitch>> event marks>> state (pitch>abc) append
    event duration>> (length>abc) append
    event marks>> "tie" has-mark? [ "-" append ] when ;

:: (chord>abc) ( event state -- string )
    ! a tie mark on the chord event ties every head; a tie
    ! on a head ties that head alone
    event marks>> "tie" has-mark? :> event-tied?
    event heads>>
    [ marks>> "tie" has-mark? event-tied? or ] map :> tied
    tied [ ] all? tied empty? not and :> all-tied?
    event marks>> state (decorations>abc) "[" append
    event heads>> tied zip [| pair |
        pair first percussion-head? [
            "\"^" pair first instrument>> append "\"x" append
        ] [
            pair first pitch>> pair first marks>> state
            (pitch>abc)
            pair second all-tied? not and [ "-" append ] when
        ] if
    ] map "" join append "]" append
    event duration>> (length>abc) append
    all-tied? [ "-" append ] when ;

:: (rest>abc) ( event state -- string )
    event marks>> state (decorations>abc)
    event spacer-event? "x" "z" ? append
    event duration>> (length>abc) append ;

:: (clone-into) ( saved memory -- )
    memory clear-assoc
    saved [| key value | value key memory set-at ] assoc-each ;

! Grace notes render in braces; their accidentals are
! explicit in effect (the bar memory is restored after, so
! a following note re-decides against the pre-grace state,
! matching the importer, which skips grace notes entirely).
:: (grace>abc) ( event state depth -- string )
    state memory>> clone :> saved
    event clone dup marks>>
    [ kind>> "grace" = not ] filter >>marks :> inner
    "{" event marks>> "grace" find-mark value>>
    "acciaccatura" = [ "/" append ] when
    inner state depth (event>abc) append "}" append
    saved state memory>> (clone-into) ;

! A tuplet flattens to { event scale } leaves with the
! combined scale per leaf, so nested tuplets become a run
! of (p:q:r markers, one per run of equal scale: p notes in
! the time of q, r sounding leaves (grace leaves do not
! count). Durations survive nesting exactly.
:: (tuplet-leaves) ( event scale -- pairs )
    event tuplet-group? [
        event events>> [| sub |
            sub scale event scale>> * (tuplet-leaves)
        ] map concat
    ] [
        event repeat-section? event barline-marker? or
        [ "repeat or barline inside a tuplet; ABC export "
          "cannot spell it" append throw ] when
        event scale 2array 1array
    ] if ;

:: (tuplet-groups) ( pairs -- groups )
    { } :> groups!
    pairs [| pair |
        groups dup empty? [ drop f ]
        [ last first pair second = ] if [
            groups unclip-last :> group :> rest
            group first group second pair first suffix 2array
            :> group'
            rest group' suffix groups!
        ] [
            groups pair second pair first 1array 2array
            suffix groups!
        ] if
    ] each
    groups ;

:: (tuplet-group>abc) ( group state depth -- string )
    group first2 :> events :> scale
    events [| event |
        event grace-event? not
        event clef-change-marker? not and
        event staff-change-marker? not and
    ] count :> count
    scale 1 = [ "" ] [
        "(" scale denominator number>string append ":"
        append scale numerator number>string append ":"
        append count number>string append
    ] if
    events state depth (events>abc) append ;

:: (tuplet>abc) ( event state depth -- string )
    event 1 (tuplet-leaves) (tuplet-groups)
    [| group | group state depth (tuplet-group>abc) ] map
    " " join ;

! One ending of a volta repeat: the label repeats at every
! bar of the ending, so a multi-bar ending stays an ending
! for the importer (which resets its ending state per bar).
:: (ending>abc) ( events state depth label -- string )
    { } :> segments! { } :> current!
    events [| event |
        event barline-marker? [
            segments current suffix segments! { } current!
        ] [ current event suffix current! ] if
    ] each
    segments current suffix segments!
    segments [| segment |
        label segment state depth (events>abc)
        2array [ empty? not ] filter " " join
    ] map " | " join ;

! Textual expansion: body+alternative per alternative, bars
! separated so accidental memory resets between passes.
:: (repeat-expanded>abc) ( event state depth -- string )
    event alternatives>> dup empty? [
        drop event body>> state depth (events>abc)
    ] [
        [| alt |
            event body>> alt append state depth (events>abc)
        ] map " | " join
    ] if ;

:: (repeat>abc) ( event state depth -- string )
    event alternatives>> :> alts
    alts [ empty? ] all? :> plain?
    depth 0 > alts length 2 > or
    plain? not alts [ empty? ] any? and or [
        event state depth (repeat-expanded>abc)
    ] [
        H{ } clone state memory>> (clone-into)
        plain? [
            alts length 1 = [
                event body>> state depth 1 + (events>abc)
            ] [
                "|: " event body>> state depth 1 + (events>abc)
                append " :|" append
            ] if
        ] [
            "|: " event body>> state depth 1 + (events>abc)
            append " | " append
            alts first state depth 1 + "[1" (ending>abc) append
            " :| " append
            alts second state depth 1 + "[2" (ending>abc) append
        ] if
        H{ } clone state memory>> (clone-into)
    ] if ;

:: (clef-marker>abc) ( event state -- string )
    state event clef>> >>clef drop
    "[V:" state id>> number>string append " clef=" append
    event clef>> append "]" append ;

! The clef in force on a staff at the current bar: the
! latest bar-head declaration at or before it, else the
! staff's initial clef.
:: (staff-clef-at) ( state staff-index initial -- clef )
    initial :> clef!
    staff-index state unions>> clefs>> at [
        [| index declared |
            index state bar-index>> <= [ declared clef! ] when
        ] assoc-each
    ] when* clef ;

:: (staff-marker>abc) ( event state -- string )
    event staff>> state group-indices>> ?nth [
        :> staff-index
        state staff-index >>staff-index drop
        event staff>> state group-clefs>> nth :> initial
        state staff-index initial (staff-clef-at) :> clef
        state clef >>clef drop
        "[V:" state id>> number>string append " clef=" append
        clef append "]" append
    ] [ "staff-change target outside its staff group" throw ]
    if* ;

:: (event>abc) ( event state depth -- string )
    {
        { [ event grace-event? ]
          [ event state depth (grace>abc) ] }
        { [ event note-event? ] [ event state (note>abc) ] }
        { [ event chord-event? ]
          [ event marks>> "grace" has-mark?
            [ event state depth (grace>abc) ]
            [ event state (chord>abc) ] if ] }
        { [ event rest-event? ] [ event state (rest>abc) ] }
        { [ event tuplet-group? ]
          [ event state depth (tuplet>abc) ] }
        { [ event repeat-section? ]
          [ event state depth (repeat>abc) ] }
        { [ event barline-marker? ]
          [ H{ } clone state memory>> (clone-into) "|" ] }
        { [ event clef-change-marker? ]
          [ event state (clef-marker>abc) ] }
        { [ event staff-change-marker? ]
          [ event state (staff-marker>abc) ] }
        [ "" ]
    } cond ;

:: (events>abc) ( events state depth -- string )
    events [ state depth (event>abc) ] map
    [ empty? not ] filter " " join ;

PRIVATE>

<PRIVATE

! --- score-wide declarations by bar index ---

:: (collect-changes) ( voices quot eq message -- assoc )
    H{ } clone :> map
    voices [| voice |
        voice bars>> [| bar index |
            bar quot call( bar -- value/f ) :> value
            value [
                index map at :> existing
                existing [
                    existing value eq call( a b -- ? )
                    [ message throw ] unless
                ] [ value index map set-at ] if
            ] when
        ] each-index
    ] each
    map ;

:: (collect-jumps) ( voices -- assoc )
    H{ } clone :> map
    voices [| voice |
        voice bars>> [| bar index |
            bar bar-jump-markers :> kinds
            kinds empty? [
                jump-kinds [| kind |
                    kind kinds member?
                    kind index map at { } or member? or
                ] filter index map set-at
            ] unless
        ] each-index
    ] each
    map ;

! Flatten staves/groups to entries in staff order:
! { voice clef staff-index group-indices group-clefs
! transposition },
! staff-index the global flattened index (clef declarations
! group by it), group-indices/group-clefs the global
! indices and initial clefs of the voice's staff group
! (a staff-change target indexes into them; an ungrouped
! staff is a group of one).
DEFER: (collect-item)

: (item-staves) ( item -- staves )
    dup staff-group?
    [ staves>> [ (item-staves) ] map concat ] [ 1array ] if ;

:: (collect-item)
    ( item index0 group-indices group-clefs entries inherited
      inherited-name -- staff-index' )
    item transposition>> inherited effective-transposition
    :> effective
    item ensemble-group? [ inherited-name ]
    [ item name>> inherited-name or ] if :> name
    item staff-group? [
        item (item-staves) :> flat
        flat length <iota> [ index0 + ] map :> indices
        flat [ clef>> ] map :> clefs
        index0 :> staff-index!
        item staves>> [| sub |
            sub staff-index indices clefs entries effective
            name (collect-item) staff-index!
        ] each
        staff-index
    ] [
        group-indices [ ] [ index0 1array ] if* :> indices
        group-clefs [ ] [ item clef>> 1array ] if* :> clefs
        item voices>> [| voice |
            voice item clef>> index0 indices clefs effective
            name 7 narray entries push
        ] each
        index0 1 +
    ] if ;

:: (score-entries) ( score -- entries )
    V{ } clone :> entries
    0 :> staff-index!
    score staves>> [| item |
        item staff-index f f entries f f (collect-item)
        staff-index!
    ] each
    entries >array ;

:: (collect-unions) ( entries -- unions )
    entries [ first ] map :> voices
    voices [ bar-key ] [ key=? ]
    "conflicting key changes in score" (collect-changes)
    voices [ bar-time ] [ = ]
    "conflicting time changes in score" (collect-changes)
    voices (collect-jumps)
    ! Clef declarations belong to the staff the declaring
    ! voice is on at that bar (a crossed voice declares
    ! for its current staff).
    H{ } clone :> clefs
    entries [| entry |
        entry third :> current!
        entry first bars>> [| bar index |
            bar bar-clef :> clef
            clef [
                current clefs at [ ] [
                    H{ } clone dup current clefs set-at
                ] if* :> map
                index map at :> existing
                existing [
                    existing clef =
                    [ "conflicting clef changes in staff" throw ]
                    unless
                ] [ clef index map set-at ] if
            ] when
            bar events>> [| event |
                event staff-change-marker? [
                    event staff>> 3 entry nth ?nth
                    [ current! ] when*
                ] when
            ] each
        ] each-index
    ] each
    clefs abc-unions boa ;

! --- bars and voices ---

:: (jump-annotation) ( kind -- string )
    kind H{
        { "fine" "\"^Fine\"" }
        { "to-coda" "\"^To Coda\"" }
        { "dc-al-fine" "\"^D.C. al Fine\"" }
        { "dc-al-coda" "\"^D.C. al Coda\"" }
        { "ds-al-fine" "\"^D.S. al Fine\"" }
        { "ds-al-coda" "\"^D.S. al Coda\"" }
    } at "" or ;

:: (bar>abc) ( bar index id staff-index state unions -- string )
    H{ } clone state memory>> (clone-into)
    state index >>bar-index drop
    V{ } clone :> parts
    index state staff-index>> unions clefs>> at at :> clef
    clef clef state clef>> = not and [
        "[V:" id number>string append " clef=" append
        clef append "]" append parts push
        state clef >>clef drop
    ] when
    index unions time>> at :> time
    time time state time>> = not and [
        "[M:" time (time>abc) append "]" append parts push
        state time >>time drop
    ] when
    index unions key>> at :> key
    key [ key state key>> key=? not ] [ f ] if [
        "[K:" key (key>abc) append "]" append parts push
        state key >>key drop
    ] when
    index unions jumps>> at { } or :> jumps
    jumps [ jump-head-kind? ] filter
    [ "!" swap append "!" append parts push ] each
    bar events>> empty? [
        "z" state time>> [ time-signature-duration ]
        [ 1 ] if* (length>abc) append parts push
    ] [
        bar events>> state 0 (events>abc) parts push
    ] if
    jumps [ jump-head-kind? not ] filter
    [ (jump-annotation) parts push ] each
    parts >array [ empty? not ] filter " " join ;

! --- lyric lines (w:) ---
! Tokens are { text join-next? } pairs: a begin/middle
! syllable joins the next token with its hyphen and no
! space (a-men), everything else space-joins. extend?
! threads the extender state: a note without a syllable
! in this verse is _ while an extender runs, else *.
! The repeat walk mirrors (repeat>abc) exactly, textual
! expansion included, so tokens align with the written
! ABC notes.

:: (lyric-text>abc) ( text -- string )
    text "\\" "\\\\" replace
    "-" "\\-" replace
    " " "~" replace
    "\n" "~" replace ;

:: (lyric-token>abc) ( syllable -- token )
    syllable text>> (lyric-text>abc)
    syllable syllabic>> { "begin" "middle" } member? :> hyphen?
    hyphen? [ "-" append ] when hyphen? 2array ;

DEFER: (lyric-events>abc)

:: (lyric-event>abc) ( event verse depth extend? -- tokens extend?' )
    {
        { [ event tuplet-group? ]
          [ event events>> verse depth extend?
            (lyric-events>abc) ] }
        { [ event repeat-section? ]
          [ event alternatives>> :> alts
            alts [ empty? ] all? :> plain?
            depth 0 > alts length 2 > or
            plain? not alts [ empty? ] any? and or [
                alts empty? [
                    event body>> verse depth extend?
                    (lyric-events>abc)
                ] [
                    extend? :> extend1!
                    alts [| alt |
                        event body>> alt append verse depth
                        extend1 (lyric-events>abc) extend1!
                    ] map concat extend1
                ] if
            ] [
                plain? [
                    ! written once, however many playings
                    event body>> verse depth 1 + extend?
                    (lyric-events>abc)
                ] [
                    event body>> verse depth 1 + extend?
                    (lyric-events>abc) :> extend1 :> body
                    alts first verse depth 1 + extend1
                    (lyric-events>abc) :> extend2 :> alt1
                    alts second verse depth 1 + extend1
                    (lyric-events>abc) :> extend3 :> alt2
                    body alt1 append alt2 append extend3
                ] if
            ] if ] }
        { [ event note-event? event chord-event? or
            event grace-event? not and ]
          [ event event-lyric-marks
            [ lyric-mark-verse verse = ] find nip [
                value>> dup (lyric-token>abc) 1array
                swap extend>>
            ] [
                extend? "_" "*" ? f 2array 1array extend?
            ] if* ] }
        { [ event rest-event? ] [ { } f ] }
        [ { } extend? ]
    } cond ;

:: (lyric-events>abc) ( events verse depth extend? -- tokens extend?' )
    extend? :> extend1!
    events [| event |
        event verse depth extend1 (lyric-event>abc) extend1!
    ] map concat extend1 ;

:: (voice-lyric-line>abc) ( voice verse -- string )
    voice bars>> [ events>> ] map concat verse 0 f
    (lyric-events>abc) drop :> tokens!
    [ tokens empty? not
      tokens last first { "*" "_" } member? and ]
    [ tokens but-last tokens! ] while
    "" :> out! f :> join!
    tokens [| token |
        out empty? join or [ out token first append out! ]
        [ out " " append token first append out! ] if
        token second join!
    ] each
    "w: " out append ;

:: (voice>abc) ( entry id score unions -- string )
    entry first :> voice
    entry second :> clef
    entry third :> staff-index
    score score-key score time>> clef H{ } clone
    id staff-index 3 entry nth 4 entry nth unions 0 0
    abc-state boa :> state
    voice bars>> [| bar index |
        bar index id staff-index state unions (bar>abc)
    ] map-index :> bars
    "V:" id number>string append
    bars empty? [ ] [
        "\n" append bars " | " join append
        dup ":|" tail? [ "]" append ] [ " |]" append ] if
    ] if
    voice voice-lyric-verses [| verse |
        "\n" voice verse (voice-lyric-line>abc) append
    ] map concat append ;

:: (transpose>abc) ( interval -- string )
    interval [
        interval check-transposition drop
        interval dsemi>> integer?
        [ "transposition chromatic interval is not an "
          "integer; ABC cannot spell it" append throw ]
        unless
        " transpose=" interval dsemi>> number>string append
    ] [ "" ] if ;

:: (header>abc) ( score entries -- lines )
    V{ } clone :> lines
    "X:1" lines push
    score title>> [ "T:" swap (field-text) append lines push ]
    when*
    score subtitle>>
    [ "T:" swap (field-text) append lines push ] when*
    score composer>>
    [ "C:" swap (field-text) append lines push ] when*
    "M:" score time>> [ (time>abc) ] [ "none" ] if* append
    lines push
    "L:1/8" lines push
    entries [| entry index |
        "V:" index 1 + number>string append " clef=" append
        entry second append
        6 entry nth [
            swap " name=\"" append swap (field-text)
            "\"" "" replace append "\"" append
        ] when*
        5 entry nth (transpose>abc) append lines push
    ] each-index
    "K:" score score-key (key>abc) append lines push
    lines >array ;

PRIVATE>

! >abc renders a score as ABC text. See the file header for
! what ABC cannot carry and what is written out textually.
:: >abc ( score -- string )
    score score? [ ">abc needs a score" throw ] unless
    score (score-entries) :> entries
    entries (collect-unions) :> unions
    score entries (header>abc)
    entries [| entry index |
        entry index 1 + score unions (voice>abc)
    ] map-index append "\n" join "\n" append ;
