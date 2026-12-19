! Factor Music Words -- LilyPond engraving projection.
!
! Renders the notation model as LilyPond text with absolute pitch
! names. Accidental display is LilyPond's job: we emit \key and
! absolute spellings, plus ! / ? for forced/cautionary marks.
! Bar key/meter/clef changes emit once per staff at their
! bar; a key declared at bar 0 becomes the staff's initial
! key signature (a second \key at the same moment would
! conflict in LilyPond and be discarded), which is how a
! concert staff in a written-key score declares its own
! key. A clef-change marker inside a bar emits \clef at
! its position in its voice. A staff-change marker emits
! \change Staff to a named staff of its group (staves are
! named only when a group contains a cross-staff voice,
! so other output is unchanged). A staff or plain
! staff-group name prints as instrumentName; an ensemble
! group emits \new StaffGroup (barlines connected) or
! \new ChoirStaff (not) with a systemStartDelimiter
! override for its bracket/brace/no delimiter, nested as
! authored, and its name engraves as a bold section
! label (instrumentName = \markup { \bold "..." } on
! the group context), which LilyPond places clear of the
! part names inside the bracket; it also serves
! extraction and the MusicXML group-name. Rehearsal
! marks emit \mark \default (automatic A, B, C, ...) or
! \mark \markup { \bold "label" } before their event;
! a parenthesized accidental emits an Accidental
! parenthesized override (\once on a note, \tweak on a
! chord head) and forces the accidental to print (!
! unless cautionary ? is also marked -- LilyPond prints
! a cautionary accidental in parentheses too, so the two
! look alike here and differ in the model and MusicXML);
! a notehead change emits a NoteHead.style tweak
! (cross/diamond/harmonic/default) on the note or head. A score header emits
! \header/\paper only when set (title, subtitle, composer,
! opus). When the score asks for rest compression
! (compress-rests?, set by part extraction), a whole-bar
! rest prints as a multi-measure rest R and consecutive
! ones merge into a counted R1*4, the whole body wrapped
! in \compressMMRests so LilyPond actually counts them;
! a key, meter or clef
! change or head jump sign prints before the run it
! starts, while a tail jump sign, any mark on the rest
! (tempo, a rehearsal mark), or the pickup bar breaks
! compression. Compression is projection-level: the
! model keeps one rest per bar.
! Tempo marks emit as \tempo for a metronome mark
! (prefix, like ottava) and ^\markup "rit." / "accel."
! / "a tempo" for tempo spans; span ends print nothing.
! Jump signs emit once per staff where declared:
! \segnoMark/\codaMark at the head of their bar and
! \textEndMark "Fine"/"To Coda"/"D.C. al Fine" etc. at
! the tail (LilyPond 2.24 commands).
! Lyrics: a voice carrying lyric marks is named
! (voice-<item path>-<voice index>) and each verse gets a
! \new Lyrics \lyricsto line after the staff's voices;
! a standalone voice gets \addlyrics per verse. The voice
! sets melismaBusyProperties to #'() so ties, slurs and
! beams do not create automatic melismata: alignment is
! exactly the model's, one token per pitched event --
! the syllable (with -- for begin/middle hyphenation and
! __ for the extender), _ for a tied continuation or a
! note under an extender, \skip 1 for any other note
! without a syllable in that verse. Rests and grace notes
! take no token. Repeat-sections mirror into the lyric
! line (\repeat volta with \alternative), so endings
! align as written. A staff with no lyrics renders
! byte-identically to before.
! A transposing staff renders written pitch by default,
! with \transposition <pitch> after the clef (the pitch
! written middle C sounds: bes for B-flat, f for F horn,
! ees for E-flat alto), so LilyPond's own MIDI output also
! sounds at concert pitch. >lilypond-concert instead
! renders concert pitch: every note spelling and every
! key signature (initial and changes) transposed by the
! staff's interval, no \transposition declaration, cents
! annotation (when on) reading the concert pitch. The
! authored key is the written key in both renderings.
! A standalone voice/bar/event has no staff transposition
! and renders the same either way.
! Exact ratios are not representable in ordinary spelling; they
! stay in the model and in the sounding projection.
! Quarter-tone spellings (half-integer alter) emit the Dutch
! ih/eh/isih/eseh suffixes. The opt-in >lilypond-cents words
! annotate each note whose ratio deviates from its spelling
! by more than a threshold (default 5 cents) with a markup
! like ^\markup { "-14¢" }; the default >lilypond output is
! byte-identical with the annotation off.
USING: accessors arrays assocs combinators kernel locals math
       math.functions math.order math.parser music.notation.model
       namespaces sequences splitting strings ;
IN: music.notation.lilypond

<PRIVATE

:: (alter-suffix) ( letter alter -- string )
    alter {
        { -2 [ letter { "e" "a" } member?
               [ letter "e" = "ses" "seses" ? ] [ "eses" ] if ] }
        { -3/2 [ "eseh" ] }
        { -1 [ "es" ] }
        { -1/2 [ "eh" ] }
        { 0 [ "" ] }
        { 1/2 [ "ih" ] }
        { 1 [ "is" ] }
        { 3/2 [ "isih" ] }
        { 2 [ "isis" ] }
        [ "alter outside -2..2 in half steps" throw ]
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
    "\\" "\\\\" replace "\"" "\\\"" replace
    "\n" "\\n" replace ;

:: (mark>lilypond) ( mark -- string )
    mark kind>> :> kind
    kind "fingering" = [
        mark value>> number>string "-" swap append
    ] [
        kind "text" = [
            mark placement>> "below" = "_" "^" ?
            "\\markup { \"" append
            mark value>> (escape-text) append
            "\" }" append
        ] [
            kind H{
                { "tie" "~" }
                { "tenuto" "--" } { "staccato" "-." }
                { "accent" "->" } { "marcato" "-^" }
                { "fermata" "\\fermata" }
                { "down-bow" "\\downbow" } { "up-bow" "\\upbow" }
                { "pizzicato" "^\\markup { \"pizz.\" }" }
                { "arco" "^\\markup { \"arco\" }" }
                { "con-sordino"
                  "^\\markup { \"con sord.\" }" }
                { "senza-sordino"
                  "^\\markup { \"senza sord.\" }" }
                { "breath" "\\breathe" }
                { "prall" "\\prall" } { "mordent" "\\mordent" }
                { "turn" "\\turn" } { "trill" "\\trill" }
                { "arpeggio" "\\arpeggio" }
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
                { "ritardando-start"
                  "^\\markup { \"rit.\" }" }
                { "accelerando-start"
                  "^\\markup { \"accel.\" }" }
                { "a-tempo" "^\\markup { \"a tempo\" }" }
            } at "" or
        ] if
    ] if ;

! Forced/cautionary accidental signs go before the duration;
! every other mark is a suffix in authoring order. A
! parenthesized accidental forces the accidental to print
! (like forced) unless cautionary is also marked; forced
! keeps its old priority over cautionary when both are
! marked, so existing output is unchanged.
: (accidental-sign) ( marks -- string )
    dup "forced-accidental" has-mark? [
        drop "!"
    ] [
        dup "cautionary-accidental" has-mark? [
            drop "?"
        ] [
            "parenthesized-accidental" has-mark? "!" "" ?
        ] if
    ] if ;

! A rehearsal mark is a prefix command, like ottava and
! tempo: \mark \default for the automatic sequence, a
! bold markup label otherwise (a numeric label as markup
! text, since \mark #12 would read as the 12th letter).
:: (rehearsal-prefix) ( marks -- string )
    marks "rehearsal" find-mark [
        value>> rehearsal-label [
            "\\mark \\markup { \\bold \""
            swap (escape-text) append "\" } " append
        ] [ "\\mark \\default " ] if*
    ] [ "" ] if* ;

! NoteHead.style tweak for a notehead mark, or "".
:: (notehead-tweak) ( marks -- string )
    marks "notehead" find-mark [
        value>> H{
            { "x" "cross" } { "diamond" "diamond" }
            { "harmonic" "harmonic" } { "normal" "default" }
        } at [
            "\\tweak NoteHead.style #'" swap append " " append
        ] [ "" ] if*
    ] [ "" ] if* ;

! Parenthesized-accidental override prefix for a whole
! note (\once \override) or a chord head (\tweak, the
! only form that reaches one head's accidental).
:: (parenthesized-prefix) ( marks head? -- string )
    marks "parenthesized-accidental" has-mark? [
        head?
        "\\tweak Accidental.parenthesized ##t "
        "\\once \\override Accidental.parenthesized = ##t "
        ?
    ] [ "" ] if ;

: (marks>lilypond) ( marks -- string )
    [ (mark>lilypond) ] map "" join ;

! Cents annotation (opt-in, see >lilypond-cents below): the
! dynamic threshold is f when off, so default output is
! byte-identical. A note is annotated when its ratio deviates
! from the equal-tempered spelling (pitch-cents-deviation,
! positive = sharper than spelled) by strictly more than the
! threshold; the label is that deviation rounded to the
! nearest cent with an explicit sign: "+14¢", "-14¢", "0¢".
SYMBOL: cents-threshold
cents-threshold [ f ] initialize

! Concert rendering state: concert? selects concert pitch
! for the whole rendering; concert-interval is the
! effective transposition of the staff being rendered
! (f outside one, and for a concert staff).
SYMBOL: concert?
concert? [ f ] initialize
SYMBOL: concert-interval
concert-interval [ f ] initialize

! Rest-compression state, set from the score being
! rendered: compress-multi-rests? mirrors the score
! compress-rests? slot, pickup-duration its partial (the
! pickup bar never compresses). Both f outside a score
! rendering, so standalone voices render as before.
SYMBOL: compress-multi-rests?
compress-multi-rests? [ f ] initialize
SYMBOL: pickup-duration
pickup-duration [ f ] initialize

! The pitch to engrave for a written pitch.
: (display-pitch) ( pitch -- pitch' )
    concert? get
    [ concert-interval get concert-pitch ] when ;

:: (cents-label) ( pitch -- string/f )
    cents-threshold get :> threshold
    threshold [
        pitch pitch-cents-deviation :> deviation
        deviation abs threshold > [
            deviation round >integer :> cents
            cents 0 > "+" "" ? cents number>string append
            "¢" append
        ] [ f ] if
    ] [ f ] if ;

: (cents-markup) ( pitch -- string )
    (cents-label)
    [ "^\\markup { \"" swap append "\" }" append ] [ "" ] if* ;

! LilyPond cannot attach text scripts to individual chord
! heads (it warns and drops them), so a chord gets one markup
! after its duration naming each deviating head by letter:
! <c' e' g'>4^\markup { "e -14¢" }.
:: (chord-cents-markup) ( heads -- string )
    heads [ note-head? ] filter [| head |
        head pitch>> (display-pitch) (cents-label) :> label
        label [
            head pitch>> (display-pitch) pitch-letter
            " " append label append
        ] [ f ] if
    ] map sift :> labels
    labels empty? [ "" ] [
        "^\\markup { \"" labels ", " join append "\" }" append
    ] if ;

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
    [ (ottava-mark>lilypond) ] map "" join ;

! Metronome marks are prefix commands: \tempo 4 = 72,
! dotted beat values as \tempo 4. = 72.
:: (tempo-prefix) ( marks -- string )
    marks "metronome" find-mark [
        value>> first2 :> bpm :> duration
        "\\tempo " duration (duration>lilypond) append
        " = " append bpm number>string append " " append
    ] [ "" ] if* ;

! A percussion head in \drummode: the LilyPond drum
! word, a staff-position tweak when the head overrides
! the default position, and for instruments LilyPond
! has no word for, a snare head at the default position
! carrying the instrument name as markup.
:: (percussion-head>lilypond) ( head -- string )
    head marks>> (notehead-tweak)
    head position>> [
        "\\tweak NoteHead.staff-position #"
        head percussion-head-position 34 - number>string
        append " " append append
    ] [ ] if
    head instrument>> percussion-lilypond-name [
        append
    ] [
        "sn" append
        "^\\markup { \"" append
        head instrument>> append "\" }" append
    ] if*
    head marks>> (marks>lilypond) append ;

:: (head>lilypond) ( head -- string )
    head percussion-head? [
        head (percussion-head>lilypond)
    ] [
        head marks>> (notehead-tweak)
        head marks>> t (parenthesized-prefix) append
        head pitch>> (display-pitch) pitch>lilypond append
        head marks>> (accidental-sign) append
        head marks>> (marks>lilypond) append
    ] if ;

DEFER: (event>lilypond)
DEFER: (jump>lilypond)

! Names of the staves of the group being rendered, by
! staff-change target index, or f outside a cross-staff
! group. Set by (staff-group>lilypond) below.
SYMBOL: staff-names
staff-names [ f ] initialize

:: (staff-change>lilypond) ( event -- string )
    staff-names get :> names
    names [
        event staff>> names ?nth [
            "\\change Staff = \"" swap append "\"" append
        ] [ "staff-change target outside its staff group" throw ]
        if*
    ] [ "staff-change outside a staff group" throw ] if ;

: (events>lilypond) ( events -- string )
    [ (event>lilypond) ] map " " join ;

! Cue notes print small.
: (cue-prefix) ( event -- string )
    cue-event? "\\tweak font-size #-3 " "" ? ;

:: (note>lilypond) ( event -- string )
    event pitch>> (display-pitch) :> pitch
    event marks>> (rehearsal-prefix)
    event marks>> (ottava-prefix) append
    event marks>> (tempo-prefix) append
    event marks>> f (parenthesized-prefix) append
    event (cue-prefix) append
    event marks>> (notehead-tweak) append
    pitch pitch>lilypond append
    event marks>> (accidental-sign) append
    event duration>> (duration>lilypond) append
    pitch (cents-markup) append
    event marks>> (marks>lilypond) append ;

:: (grace>lilypond) ( event -- string )
    event marks>> "grace" find-mark value>> :> kind
    event marks>> (rehearsal-prefix)
    event marks>> (ottava-prefix) append
    kind {
        { "acciaccatura" [ "\\acciaccatura" ] }
        { "appoggiatura" [ "\\appoggiatura" ] }
        [ drop "\\grace" ]
    } case append
    " { " append
    event clone dup marks>>
    [ kind>> { "grace" "ottava-start" "ottava-end" "metronome" "rehearsal" } member? not ]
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

! Flam/drag grace strokes before a percussion hit, and
! the roll tremolo suffix after its duration.
:: (percussion-grace>lilypond) ( event -- string )
    event event-percussion-heads :> heads
    heads empty? [ "" ] [
        heads first (percussion-head>lilypond) :> drum
        event marks>> "flam" has-mark? [
            "\\grace { " drum append "16 } " append
        ] [
            event marks>> "drag" has-mark? [
                "\\grace { " drum append "32 " append
                drum append "32 } " append
            ] [ "" ] if
        ] if
    ] if ;

:: (chord>lilypond) ( event -- string )
    event (percussion-grace>lilypond)
    event marks>> (rehearsal-prefix) append
    event marks>> (ottava-prefix) append
    event marks>> (tempo-prefix) append
    event (cue-prefix) append "<" append
    event heads>> [ (head>lilypond) ] map " " join append
    ">" append
    event duration>> (duration>lilypond) append
    event marks>> "roll" has-mark? [ ":32" append ] when
    event heads>> (chord-cents-markup) append
    event marks>> (marks>lilypond) append ;

:: (rest>lilypond) ( event -- string )
    event marks>> (rehearsal-prefix)
    event marks>> (ottava-prefix) append
    event marks>> (tempo-prefix) append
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
        { [ dup clef-change-marker? ]
          [ "\\clef " swap clef>> append ] }
        { [ dup staff-change-marker? ]
          [ (staff-change>lilypond) ] }
        { [ dup jump-marker? ] [ kind>> (jump>lilypond) ] }
        [ drop "" ]
    } cond ;

:: (key-signature>lilypond) ( key -- string )
    concert? get
    [ key concert-interval get concert-key ] [ key ] if :> key'
    "\\key " key' [ tonic>> (pitch-name) ] [ mode>> ] bi
    " \\" glue append " " append ;

: (clef>lilypond) ( clef -- string )
    "\\clef " swap append " " append ;

:: (time-signature>lilypond) ( time -- string )
    "\\time " time first number>string append "/" append
    time second number>string append " " append ;

: (jump>lilypond) ( kind -- string )
    {
        { "segno" "\\segnoMark \\default" }
        { "coda" "\\codaMark \\default" }
        { "fine" "\\textEndMark \"Fine\"" }
        { "to-coda" "\\textEndMark \"To Coda\"" }
        { "dc-al-fine" "\\textEndMark \"D.C. al Fine\"" }
        { "dc-al-coda" "\\textEndMark \"D.C. al Coda\"" }
        { "ds-al-fine" "\\textEndMark \"D.S. al Fine\"" }
        { "ds-al-coda" "\\textEndMark \"D.S. al Coda\"" }
    } at "" or ;

! Head signs print before the bar's events, tail signs
! after them, each in canonical jump-kinds order.
:: (jumps>lilypond) ( kinds head? -- string )
    jump-kinds [| kind |
        kind kinds member?
        kind jump-head-kind? head? = and
    ] filter [ (jump>lilypond) ] map " " join ;

! The changes taking effect at one bar, and the state in
! force. assigned is what this voice must print, union is
! everything the staff declares at the bar (state follows
! the union even in voices that stay silent), current is
! the state before the bar. A change repeating the state
! in force is suppressed.
TUPLE: bar-changes clef key time jumps ;

: (no-changes) ( -- changes ) f f f { } bar-changes boa ;

: (bar-changes) ( bar -- changes )
    { [ bar-clef ] [ bar-key ] [ bar-time ]
      [ bar-jump-markers ] } cleave bar-changes boa ;

:: (change-prefix) ( assigned union current render eq -- string current' )
    "" :> prefix! current :> current'!
    union [
        union current'!
        assigned [
            current [ assigned current eq call( a b -- ? ) ]
            [ f ] if not [
                assigned render call( v -- string ) prefix!
            ] when
        ] when
    ] when
    prefix current' ;

! Prefix order matches the staff opening: clef, key, time.
:: (bar>lilypond) ( bar assigned union current -- string current' )
    current clone :> current'
    assigned clef>> union clef>> current clef>>
    [ (clef>lilypond) ] [ = ] (change-prefix)
    :> new-clef :> clef-prefix
    current' new-clef >>clef drop
    assigned key>> union key>> current key>>
    [ (key-signature>lilypond) ] [ key=? ] (change-prefix)
    :> new-key :> key-prefix
    current' new-key >>key drop
    assigned time>> union time>> current time>>
    [ (time-signature>lilypond) ] [ = ] (change-prefix)
    :> new-time :> time-prefix
    current' new-time >>time drop
    clef-prefix key-prefix append time-prefix append
    assigned jumps>> t (jumps>lilypond) :> head-jumps
    head-jumps empty? [ head-jumps " " append append ] unless
    dup " " tail? [ but-last ] when
    bar events>> (events>lilypond)
    assigned jumps>> f (jumps>lilypond)
    3array [ empty? not ] filter " " join current' ;

! assigned-map/union-map are assocs of bar index to
! bar-changes (staff rendering), or f to emit each bar's
! own changes (standalone voice). The distinction matters:
! in a staff, a voice whose change another voice emits
! must stay silent, not fall back to its own bar attribute.
! The last mid-bar clef change in an event sequence, in
! authored order, or f. It moves the clef state in force
! for the following bars, so a later bar-head change back
! is not suppressed as a repeat of the state before it.
DEFER: (last-clef-change)

:: (last-clef-change) ( events -- clef/f )
    f :> found!
    events [| event |
        {
            { [ event clef-change-marker? ]
              [ event clef>> found! ] }
            { [ event tuplet-group? ]
              [ event events>> (last-clef-change)
                [ found! ] when* ] }
            { [ event repeat-section? ]
              [ event body>> (last-clef-change)
                [ found! ] when*
                event alternatives>> [| alt |
                    alt (last-clef-change) [ found! ] when*
                ] each ] }
            [ ]
        } cond
    ] each found ;

! A bar that compresses into a multi-measure rest: one
! unmarked rest filling the meter in force, no jump sign
! at its tail (a tempo or rehearsal mark rides on
! the rest, so the empty-marks test breaks the run there
! too), and not the pickup bar. A key, meter or clef
! change or a head jump sign at its head does not break
! compression: it prints before the multi-measure rest,
! and only a further change inside the run starts a new
! one. Returns the rest duration, or f.
:: (whole-bar-rest) ( bar assigned union time index -- duration/f )
    compress-multi-rests? get time and
    index 0 = pickup-duration get and not and
    assigned jumps>> [ jump-tail-kind? ] any? not and
    union jumps>> [ jump-tail-kind? ] any? not and
    bar events>> length 1 = and [
        bar events>> first :> event
        event rest-event? event spacer-event? not and
        event marks>> empty? and
        event duration>> time time-signature-duration = and
        [ event duration>> ] [ f ] if
    ] [ f ] if ;

! Merge consecutive whole-bar-rest entries
! { prefix duration } into one counted multi-measure
! rest carrying the first entry's prefix (its key, meter
! or clef change); a later entry with a prefix of its
! own starts a new run. Other entries { string f } pass
! through. A single whole-bar rest still prints as R,
! the part style.
:: (multi-rest>lilypond) ( duration count -- string )
    "R" duration (duration>lilypond) append
    count 1 > [ "*" append count number>string append ] when ;

DEFER: (merge-rest-runs)

:: (merge-rest-runs) ( entries -- strings )
    entries empty? [ { } ] [
        entries first second [
            entries first first2 :> duration :> prefix
            0 :> count!
            [ count entries length <
              [ count entries nth first2 duration =
                swap count 0 = swap empty? or and ]
              [ f ] if ]
            [ count 1 + count! ] while
            prefix duration count (multi-rest>lilypond)
            append 1array
            entries count tail (merge-rest-runs) append
        ] [
            entries first first 1array
            entries rest (merge-rest-runs) append
        ] if
    ] if ;

! One bar as a merge entry: { prefix duration } for a
! whole-bar rest (the rendered bar minus its trailing
! rest, which is exactly the change prefix), else
! { string f }.
:: (bar-entry) ( rendered rest-duration -- entry )
    rest-duration [
        "r" rest-duration (duration>lilypond) append
        :> rest-string
        rendered rest-string tail? [
            rendered rendered length rest-string length -
            head rest-duration 2array
        ] [ rendered f 2array ] if
    ] [ rendered f 2array ] if ;

:: (voice-bars>lilypond) ( voice assigned-map union-map initial -- string )
    initial :> current!
    voice bars>> [| bar index |
        assigned-map [ index assigned-map at (no-changes) or ]
        [ bar (bar-changes) ] if :> assigned
        union-map [ index union-map at (no-changes) or ]
        [ bar (bar-changes) ] if :> union
        union time>> current time>> or :> time
        bar assigned union time index (whole-bar-rest)
        :> rest-duration
        bar assigned union current (bar>lilypond) current!
        bar events>> (last-clef-change) [
            current clone swap >>clef current!
        ] when*
        rest-duration (bar-entry)
    ] map-index (merge-rest-runs) " | " join ;

! --- lyric lines ---
! One token per pitched event, threading tied? (the
! previous pitched event ties into this one) and extend?
! (the previous syllable carries an extender) so skipped
! notes print _ under a melisma and \skip 1 elsewhere.

:: (lyric-text>lilypond) ( text -- string )
    text first CHAR: 0 CHAR: 9 between?
    text [ " \t\n\"\\{}~_^-|<>=*" member? ] any? or [
        "\"" text (escape-text) append "\"" append
    ] [ text ] if ;

:: (lyric-token) ( syllable -- string )
    syllable text>> (lyric-text>lilypond)
    syllable syllabic>> { "begin" "middle" } member?
    [ " --" append ] when
    syllable extend>> [ " __" append ] when ;

:: (event-tie-out?) ( event -- ? )
    {
        { [ event note-event? ]
          [ event marks>> "tie" has-mark? ] }
        { [ event chord-event? ]
          [ event marks>> "tie" has-mark?
            event heads>> [ marks>> "tie" has-mark? ] all?
            event heads>> empty? not and or ] }
        [ f ]
    } cond ;

DEFER: (lyric-events-tokens)

:: (lyric-event-tokens) ( event verse tied? extend? -- tokens tied?' extend?' )
    {
        { [ event tuplet-group? ]
          [ event events>> verse tied? extend?
            (lyric-events-tokens) ] }
        { [ event repeat-section? ]
          [ event body>> verse tied? extend?
            (lyric-events-tokens)
            :> body-extend :> body-tied :> body
            body-extend :> extend1! body-tied :> tied1!
            event alternatives>> [| alt |
                alt verse body-tied body-extend
                (lyric-events-tokens) extend1! tied1!
            ] map :> alternatives
            event alternatives>> [ empty? ] all? [
                "\\repeat volta "
                event alternatives>> length number>string append
                " { " append body " " join append " }" append
            ] [
                "\\repeat volta "
                event alternatives>> length number>string append
                " { " append body " " join append
                " } \\alternative { " append
                alternatives
                [ "{ " swap " " join append " }" append ] map
                " " join append " }" append
            ] if 1array tied1 extend1 ] }
        { [ event note-event? event chord-event? or
            event grace-event? not and ]
          [ event event-lyric-marks
            [ lyric-mark-verse verse = ] find nip [
                value>> dup (lyric-token) 1array
                event (event-tie-out?) rot extend>>
            ] [
                tied? extend? or "_" "\\skip 1" ? 1array
                event (event-tie-out?) extend?
            ] if* ] }
        { [ event rest-event? ] [ { } f f ] }
        [ { } tied? extend? ]
    } cond ;

:: (lyric-events-tokens) ( events verse tied? extend? -- tokens tied?' extend?' )
    tied? :> tied1! extend? :> extend1!
    events [| event |
        event verse tied1 extend1 (lyric-event-tokens)
        extend1! tied1!
    ] map concat tied1 extend1 ;

! Tokens of one verse of a voice, trailing blank skips
! trimmed (notes after the last syllable need no token;
! a trailing _ stays, it is a melisma slot).
:: (voice-lyric-tokens) ( voice verse -- tokens )
    voice bars>> [ events>> ] map concat verse f f
    (lyric-events-tokens) drop drop :> tokens!
    [ tokens empty? not
      tokens last "\\skip 1" = and ]
    [ tokens but-last tokens! ] while
    tokens ;

:: (lyric-line>lilypond) ( voice verse -- string )
    "\\lyricmode { "
    voice verse (voice-lyric-tokens) " " join append
    " }" append ;

! One \new Lyrics line per verse, in verse order.
:: (lyrics>lilypond) ( voice name -- string )
    voice voice-lyric-verses [| verse |
        "\\new Lyrics \\lyricsto \"" name append "\" { " append
        voice verse (lyric-line>lilypond) append " }" append
    ] map " " join ;

:: (voice>lilypond) ( voice -- string )
    voice voice-lyric-verses empty? [
        voice f f (no-changes) (voice-bars>lilypond)
    ] [
        "{ \\set melismaBusyProperties = #'() "
        voice f f (no-changes) (voice-bars>lilypond)
        append " }" append
        voice voice-lyric-verses [| verse |
            " \\addlyrics { " voice verse
            (lyric-line>lilypond) append " }" append
        ] map concat append
    ] if ;

! Key, meter and clef changes are staff-wide in LilyPond
! engraving (meter timing is really score-wide; see
! (check-score-time-changes)): collect them from every
! voice by bar index, conflicting values at one bar are an
! error, and let the earliest voice that reaches each bar
! emit them, so a multi-voice staff prints each once.
:: (merge-change) ( existing new eq message -- value )
    new [
        existing [
            existing new eq call( a b -- ? )
            [ message throw ] unless existing
        ] [ new ] if
    ] [ existing ] if ;

! Jump signs merge by union: the same sign declared in
! several voices prints once, different signs at one bar
! all print (in canonical order).
:: (merge-jumps) ( existing new -- merged )
    jump-kinds [| kind |
        kind existing member? kind new member? or
    ] filter ;

:: (merge-changes) ( existing new -- merged )
    existing clef>> new clef>> [ = ]
    "conflicting clef changes in staff" (merge-change)
    existing key>> new key>> [ key=? ]
    "conflicting key changes in staff" (merge-change)
    existing time>> new time>> [ = ]
    "conflicting time changes in staff" (merge-change)
    existing jumps>> new jumps>> (merge-jumps)
    bar-changes boa ;

DEFER: (events-cross-staff?)

:: (events-cross-staff?) ( events -- ? )
    events [| event |
        {
            { [ event staff-change-marker? ] [ t ] }
            { [ event tuplet-group? ]
              [ event events>> (events-cross-staff?) ] }
            { [ event repeat-section? ]
              [ event body>> (events-cross-staff?)
                event alternatives>>
                [ (events-cross-staff?) ] any? or ] }
            [ f ]
        } cond
    ] any? ;

! A bar-head clef declaration by a voice that has crossed
! to another staff belongs to that voice's current staff,
! not this one: it stays out of the union and the voice
! emits it itself.
:: (staff-change-maps) ( staff -- maps union )
    H{ } clone :> union
    staff voices>> [| voice |
        f :> crossed!
        voice bars>> [| bar index |
            bar (bar-changes) :> changes!
            crossed [ changes clone f >>clef changes! ] when
            index union at (no-changes) or
            changes (merge-changes)
            index union set-at
            bar events>> (events-cross-staff?)
            [ t crossed! ] when
        ] each-index
    ] each
    staff voices>> [| voice vindex |
        H{ } clone :> own
        union [| index changes |
            staff voices>> [ bars>> length index > ] find drop
            vindex = [ changes index own set-at ] when
        ] assoc-each
        f :> crossed!
        voice bars>> [| bar index |
            crossed bar bar-clef and [
                index own at (no-changes) or clone
                bar bar-clef >>clef index own set-at
            ] when
            bar events>> (events-cross-staff?)
            [ t crossed! ] when
        ] each-index
        own
    ] map-index union ;

! Meter is score-wide: staves declaring different meters
! at the same bar index conflict, and a meter declared in
! any one staff prints once in every staff (see
! (apply-score-time)). Bar indices are compared as
! authored, so voices must be bar-aligned for this
! (the same assumption staff key/clef collection makes).
:: (score-time-union) ( score -- union )
    H{ } clone :> union
    score score-voices [| voice |
        voice bars>> [| bar index |
            bar bar-time :> time
            time [
                index union at :> existing
                existing [
                    existing time =
                    [ "conflicting time changes in score" throw ]
                    unless
                ] [ time index union set-at ] if
            ] when
        ] each-index
    ] each
    union ;

! Fold the score-wide meter union into one staff's maps:
! the earliest voice reaching each bar emits \time there,
! whether or not this staff declared the change.
:: (apply-score-time) ( staff maps union time-union -- maps union )
    time-union [
        time-union [| index time |
            staff voices>> [ bars>> length index > ] find drop
            :> vindex
            vindex [
                index union at (no-changes) or clone
                time >>time index union set-at
                vindex maps nth :> own
                index own at (no-changes) or clone
                time >>time index own set-at
            ] when
        ] assoc-each
    ] when
    maps union ;

! Cross-staff rendering state: names is the sequence of
! staff names of the enclosing cross-staff group (by
! staff-change target index, flattened staves in order)
! or f, counter the next flattened staff to name. A
! group with no staff-change marker renders unnamed,
! byte-identical to before.
TUPLE: render-state names counter ;

: <render-state> ( -- state ) f 0 render-state boa ;

DEFER: (item-staves)
DEFER: (item-voices)

: (item-staves) ( item -- staves )
    dup staff-group?
    [ staves>> [ (item-staves) ] map concat ] [ 1array ] if ;

: (item-voices) ( item -- voices )
    dup staff-group?
    [ staves>> [ (item-voices) ] map concat ] [ voices>> ] if ;

: (item-cross-staff?) ( item -- ? )
    (item-voices)
    [ bars>> [ events>> (events-cross-staff?) ] any? ] any? ;

! Explicit voice contexts for a staff with lyrics: a
! lyric voice is named voice-<prefix>-<index> so its
! \lyricsto lines can find it, and sets
! melismaBusyProperties off. An explicit stem slot wins;
! otherwise several voices take \voiceOne..\voiceFour by
! index (what the \\ form implied), a single voice keeps
! automatic stems.
:: (lyric-voice>lilypond) ( voice index count prefix music -- string )
    voice voice-lyric-verses empty? not :> lyric?
    "\\new Voice"
    lyric? [
        " = \"voice-" append prefix append "-" append
        index number>string append "\"" append
    ] when
    " { " append
    lyric? [ "\\set melismaBusyProperties = #'() " append ]
    when
    voice stem>> {
        { "up" [ "\\stemUp " ] }
        { "down" [ "\\stemDown " ] }
        [ drop count 1 > [
              index { "\\voiceOne " "\\voiceTwo "
                      "\\voiceThree " "\\voiceFour " }
              ?nth "" or
          ] [ "" ] if ]
    } case append
    music append " }" append ;

! \transposition names the concert pitch of written
! middle C; written rendering only.
:: (transposition>lilypond) ( interval -- string )
    concert? get interval not or [ "" ] [
        "\\transposition "
        28 0 1 pitch boa interval concert-pitch pitch>lilypond
        append " " append
    ] if ;

! The part name of a staff or staff-group as an
! instrumentName context modifier, or "" when unnamed.
:: (instrument>lilypond) ( item -- string )
    item name>> [
        " \\with { instrumentName = \"" swap (escape-text)
        append "\" }" append
    ] [ "" ] if* ;

! The \with block of a staff-group: a plain group keeps the
! instrumentName form above byte-identical; an ensemble
! group declares its system start delimiter
! (bracket/brace, or SystemStartBar for none), overriding
! the context default so delimiter and barline connection
! (the StaffGroup/ChoirStaff kind) stay independent, and
! its name, when set, as a bold section label in the
! instrumentName slot: LilyPond sets a group context's
! instrument name outside the bracket, clear of the part
! names inside, so the section label and the part names
! do not collide. An unnamed ensemble group renders
! byte-identically to before.
:: (group-with>lilypond) ( group -- string )
    group ensemble-group? [
        " \\with { systemStartDelimiter = #'"
        group delimiter>> {
            { "bracket" [ "SystemStartBracket" ] }
            { "brace" [ "SystemStartBrace" ] }
            { f [ "SystemStartBar" ] }
            [ drop "ensemble delimiter is not bracket, brace or f"
              throw ]
        } case append
        group name>> [
            swap
            " instrumentName = \\markup { \\bold \""
            append swap (escape-text) append "\" }" append
        ] when*
        " }" append
    ] [ group (instrument>lilypond) ] if ;

DEFER: (events-percussion?)

: (event-percussion-deep?) ( event -- ? )
    {
        { [ dup chord-event? ] [ event-percussion? ] }
        { [ dup tuplet-group? ]
          [ events>> (events-percussion?) ] }
        { [ dup repeat-section? ]
          [ [ body>> (events-percussion?) ]
            [ alternatives>> [ (events-percussion?) ] any? ]
            bi or ] }
        [ drop f ]
    } cond ;

: (events-percussion?) ( events -- ? )
    [ (event-percussion-deep?) ] any? ;

: (staff-percussion?) ( staff -- ? )
    voices>> [ bars>> [ events>> (events-percussion?) ]
               any? ] any? ;

:: (staff>lilypond/inner)
    ( staff name prefix context initial time-union effective key
      -- string )
    staff (staff-change-maps) time-union
    [ staff ] 3dip (apply-score-time) :> union :> maps
    ! A key declared at bar 0 is this staff's initial key,
    ! replacing the score key in the staff prefix; the
    ! voice then suppresses it as the state in force.
    0 union at dup [ key>> ] when key or :> initial-key
    staff (staff-percussion?) :> percussion?
    percussion? "\\new DrumStaff" "\\new Staff" ?
    name [ " = \"" append name append "\"" append ] when
    staff (instrument>lilypond) append
    staff clef>> "percussion-1" = [
        " \\with { \\override StaffSymbol.line-count = #1 }"
        append
    ] when
    " { \\clef " append
    percussion? "percussion" staff clef>> ? append " " append
    effective (transposition>lilypond) append
    percussion? [ "" ] [
        initial-key [ (key-signature>lilypond) ] [ "" ] if*
    ] if append
    context append :> staff-prefix
    initial clone staff clef>> >>clef
    initial-key >>key :> initial'
    staff voices>> maps zip [| pair |
        pair first pair second union initial'
        (voice-bars>lilypond)
    ] map :> raw-voices
    ! Stem direction prints only inside a named
    ! (cross-staff) group, where a crossed voice meets
    ! the staff's own voices; elsewhere output is
    ! byte-identical to before. Rest direction follows
    ! the stem there, or LilyPond cannot resolve rest
    ! collisions between the crossed and resident voices.
    ! (The lyric branch below re-derives stems for
    ! explicit voices from the raw music and does not
    ! use this prefix.)
    staff voices>> raw-voices zip [| pair |
        pair first stem>> {
            { "up" [ "\\stemUp \\override Rest.direction = #UP " ] }
            { "down"
              [ "\\stemDown \\override Rest.direction = #DOWN " ] }
            [ drop "" ]
        } case name [ ] [ drop "" ] if pair second append
    ] map :> voices
    staff voices>> [ voice-lyric-verses empty? not ] any? [
        staff voices>> raw-voices zip [| pair index |
            pair first index staff voices>> length prefix
            pair second (lyric-voice>lilypond)
        ] map-index :> contexts
        staff voices>> [| voice index |
            voice voice-lyric-verses empty? [ "" ] [
                voice "voice-" prefix append "-" append
                index number>string append (lyrics>lilypond)
            ] if
        ] map-index [ empty? not ] filter :> lyric-lines
        ! Lyrics contexts are siblings after the staff,
        ! not children of it: nested inside \new Staff,
        ! LilyPond hoists them below every following staff
        ! of an ensemble (a song's verses landed under the
        ! piano instead of between voice and piano).
        "<< " contexts " " join append " >>" append
        " " lyric-lines " " join append
    ] [
        voices length 1 = [
            "{ " voices first append " }" append
        ] [
            "<< { " voices first append " }" append
            voices rest [ " \\\\ { " swap append " }" append ]
            map concat append " >>" append
        ] if ""
    ] if :> suffix :> body
    staff-prefix
    percussion? [ "\\drummode " append ] when
    body append " }" append suffix append ;

:: (staff>lilypond)
    ( staff name prefix context initial time-union inherited key
      -- string )
    staff transposition>> inherited effective-transposition
    :> effective
    effective concert-interval [
        staff name prefix context initial time-union
        effective key (staff>lilypond/inner)
    ] with-variable ;

:: (key>lilypond) ( score -- string )
    score score-key (key-signature>lilypond) ;

: (time>lilypond) ( score -- string )
    time>> [ (time-signature>lilypond) ] [ "" ] if* ;

! \partial goes in every staff before the first bar, so bar
! numbering starts at the first full bar.
:: (partial>lilypond) ( score -- string )
    score partial>> [
        (duration>lilypond) "\\partial " swap append " " append
    ] [ "" ] if* ;

! Score header and paper: emitted only when set, so a
! score without them renders byte-identically to before.
! Header strings are escaped; paper contents are raw
! LilyPond, passed through verbatim (trusted text).
:: (header-field) ( name value -- string/f )
    value [
        name " = \"" append value (escape-text) append
        "\"" append
    ] [ f ] if ;

:: (header>lilypond) ( score -- string )
    "title" score title>> (header-field)
    "subtitle" score subtitle>> (header-field)
    "composer" score composer>> (header-field)
    "opus" score opus>> (header-field) 4array sift :> fields
    fields empty? [ "" ] [
        "\\header { " fields " " join append " }" append
    ] if ;

: (paper>lilypond) ( score -- string )
    paper>> [ "\\paper { " swap append " }" append ]
    [ "" ] if* ;

DEFER: (score-item>lilypond)

! A cross-staff group names its flattened staves
! staff-<prefix>-<index>, prefix the item path from the
! score root, so names are unique score-wide and
! deterministic. A nested group inside a cross-staff
! group shares the outer names (targets index the outer
! group's flattened staves); a cross-staff group nested
! in a plain group names its own.
:: (staff-group>lilypond)
    ( group prefix context initial time-union state inherited key
      -- string )
    group transposition>> inherited effective-transposition
    :> effective
    group (item-cross-staff?) state names>> not and [
        group (item-staves) length <iota> [| i |
            "staff-" prefix append "-" append
            i number>string append
        ] map 0 render-state boa :> inner
        "\\new " group kind>> append group (group-with>lilypond)
        append " << " append
        group staves>> [| item index |
            item prefix "-" append index number>string append
            context initial time-union inner effective key
            (score-item>lilypond)
        ] map-index " " join append " >>" append
        state dup counter>>
        group (item-staves) length + >>counter drop
    ] [
        "\\new " group kind>> append group (group-with>lilypond)
        append " << " append
        group staves>> [| item index |
            item prefix "-" append index number>string append
            context initial time-union state effective key
            (score-item>lilypond)
        ] map-index " " join append " >>" append
    ] if ;

:: (score-item>lilypond)
    ( item prefix context initial time-union state inherited key
      -- string )
    item staff-group? [
        item prefix context initial time-union state
        inherited key (staff-group>lilypond)
    ] [
        state names>> [
            state counter>> swap ?nth
        ] [ f ] if* :> name
        state dup counter>> 1 + >>counter drop
        state names>> staff-names [
            item name prefix context initial time-union
            inherited key (staff>lilypond)
        ] with-variable
    ] if ;

:: (score>lilypond) ( score -- string )
    score (score-time-union) :> time-union
    score [ (time>lilypond) ] [ (partial>lilypond) ] bi
    append :> context
    f score score-key score time>> { } bar-changes boa :> initial
    <render-state> :> state
    score compress-rests?>> compress-multi-rests? [
        score partial>> pickup-duration [
            score staves>> [| item index |
                item index number>string context initial
                time-union state f score score-key
                (score-item>lilypond)
            ] map-index "\n" join
        ] with-variable
    ] with-variable :> body!
    score compress-rests?>> [
        "\\compressMMRests { " body append " }" append body!
    ] when
    score (header>lilypond) score (paper>lilypond) body 3array
    [ empty? not ] filter "\n" join ;

PRIVATE>

! >lilypond renders a score, staff, voice, bar, event, or a
! sequence of events.
: >lilypond ( x -- string )
    {
        { [ dup score? ] [ (score>lilypond) ] }
        { [ dup staff-group? ]
          [ "0" "" (no-changes) f <render-state> f f
            (staff-group>lilypond) ] }
        { [ dup staff? ]
          [ f "0" "" (no-changes) f f f (staff>lilypond) ] }
        { [ dup voice-part? ] [ (voice>lilypond) ] }
        { [ dup bar? ]
          [ dup (bar-changes) dup (no-changes) (bar>lilypond) drop ] }
        { [ dup sequence? ] [ (events>lilypond) ] }
        [ (event>lilypond) ]
    } cond ;

! Default cents-annotation threshold: 5 cents. The just major
! third (-14) and sixth (-16) annotate, the fifth (+2) and
! fourth (-2) do not, and a quarter-tone spelling (+0.184 by
! construction) does not.
CONSTANT: default-cents-threshold 5

! >lilypond-cents-with is >lilypond plus a cents markup on
! every note (chord heads named by letter in one markup)
! whose ratio deviates from its equal-tempered spelling by
! strictly more than threshold cents. The sign is the
! deviation's: positive is sharper than spelled. Grace notes
! annotate too; rests never do.
:: >lilypond-cents-with ( x threshold -- string )
    threshold dup number? [ 0 >= ] [ drop f ] if
    [ "cents threshold must be a non-negative number" throw ]
    unless
    threshold cents-threshold [ x >lilypond ] with-variable ;

: >lilypond-cents ( x -- string )
    default-cents-threshold >lilypond-cents-with ;

! >lilypond-concert renders concert pitch (see the file
! header): transposing staves' notes and key signatures
! transposed, no \transposition declaration. The cents
! variants annotate the concert pitch's deviation.
: >lilypond-concert ( x -- string )
    t concert? [ >lilypond ] with-variable ;

:: >lilypond-concert-cents-with ( x threshold -- string )
    threshold dup number? [ 0 >= ] [ drop f ] if
    [ "cents threshold must be a non-negative number" throw ]
    unless
    threshold cents-threshold
    [ x >lilypond-concert ] with-variable ;

: >lilypond-concert-cents ( x -- string )
    default-cents-threshold >lilypond-concert-cents-with ;
