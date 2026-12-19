! Factor Music Words -- MusicXML to notation model input.
!
! The reverse of music.notation.musicxml: reads score-partwise
! MusicXML into the canonical notation model, preserving what
! the event importer (music.musicxml) discards -- spelling,
! voices, staves, bars, ties, grace notes, tuplets, repeats,
! key/meter/clef changes (mid-measure clef attributes
! become clef-change markers at their position), cross-staff
! voices (one voice number continuing on another staff
! becomes staff-change markers), dynamics and other marks, and the
! score header. A part with several staves becomes a
! staff-group (PianoStaff when the part is named Piano or has
! two staves, StaffGroup otherwise); an ungrouped part becomes
! one staff; part-group boundaries in the part-list become
! ensemble groups (group-name, group-symbol and group-barline
! read back; square reads as bracket, line/none/absent symbol
! as no delimiter, absent group-barline as connected,
! unclosed groups close at the end, a group of fewer than
! two parts dissolves, group numbers are not matched).
!
! MusicXML carries spelling, not the just-intonation ratio.
! Ratios are re-derived, not recovered: each part's pitches
! resolve through the triadic tuning table under the tonic
! of that part's own initial key signature (its written key,
! so a transposing part written in C major inside an A-major
! score re-derives under a C tonic; a part declaring no key
! inherits the first part's). The score header tonic and
! mode come from the first part's initial key signature. A
! mid-score key
! change changes engraving and accidental display only, as in
! the model generally; it does not move the tonic context.
! The score header records tuning-name "triadic" and
! reference 440 as that provenance.
!
! Losses and ignored input (unknown elements never crash the
! import; they are skipped):
! - exact ratios, tuning choice, reference pitch, paper, and
!   plain staff-group kind beyond Piano/StaffGroup are not in
!   the file and cannot come back;
! - harmony/chord symbols, figured bass, print/layout
!   elements, credit layout and glissando/slide are
!   ignored;
! - an attributes/transpose element reads back as the
!   staff's transposition (written pitch stays written;
!   sounding applies the interval), its ratio re-derived
!   from the spelling (music.notation.tuning
!   transposition-interval, so the presets round-trip
!   exactly and a custom ratio does not). The model holds
!   one transposition per staff, so a mid-part instrument
!   change keeps the first declaration and ignores later
!   ones; a transpose element whose spelling the tuning
!   table does not cover is ignored;
! - lyric elements read back as lyric marks (number =
!   verse, syllabic, text, extend); a syllable on any
!   chord head moves to the chord event, identical
!   syllables duplicated on several heads collapse to
!   one, and elision, extra text elements and lyric
!   print/placement attributes are ignored;
! - rehearsal directions read back as rehearsal marks
!   (a numeric label as an integer, an empty one as the
!   automatic mark; an automatic mark exports as its
!   computed letter, so it returns explicit);
!   accidental parentheses="yes" and cautionary="yes"
!   read back as the distinct parenthesized-accidental
!   and cautionary-accidental marks, combining when both
!   attributes are present; a notehead element reads
!   back as a notehead mark (x, diamond, normal, and
!   diamond with a technical/harmonic element as
!   harmonic; other notehead values are ignored);
! - tempo directions read back as tempo marks: a
!   metronome element (or a bare sound tempo, as a
!   quarter-note metronome), rit./accel./a tempo words,
!   and an empty-words direction as a span end whose
!   sound tempo, when present, becomes the span target;
! - beam begin/end become beam-start/beam-end marks, so an
!   engraver's automatic beaming imports as manual beaming;
! - a direction attaches to the next event of its voice (or
!   staff); direction offset is ignored;
! - key/meter/clef changes inside a repeat body are kept
!   only on the collapsed repeat bar (the first measure's);
! - multi-number time signatures ("3+2") keep the first
!   number; a key with mode "none" reads as major;
! - a voice absent from a measure, or stopping short of a
!   meter-full measure (engravers omit trailing rests in
!   secondary voices), is padded with a spacer rest to the
!   measure total, so bar totals and repeat ranges align
!   across voices; a spelling the triadic table does not
!   cover resolves as the natural degree's ratio times
!   (25/24)^alter instead of failing the import.
!
! musicxml-file>notation-score also reads compressed .mxl
! archives. Hardened against a 244-file public corpus
! (tools/musicxml-corpus.md): every file imports,
! re-exports and re-imports.
USING: accessors arrays ascii assocs byte-arrays combinators
       compression.inflate continuations io.encodings.binary
       io.encodings.string io.encodings.utf8
       io.files kernel locals math math.functions math.order math.parser
       music.notation.model music.notation.tuning namespaces ranges
       sequences sequences.generalizations sets sorting splitting strings vectors xml xml.data
       xml.traversal ;
IN: music.notation.from-musicxml

<PRIVATE

! --- XML helpers ---

: (tag-name) ( tag -- string ) name>> main>> ;

:: (child) ( tag name -- tag/f )
    tag name tags-named ?first ;

:: (child-text) ( tag name -- string/f )
    tag name (child) [ children>string ] [ f ] if* ;

:: (child-number) ( tag name -- n/f )
    tag name (child-text) [ string>number ] [ f ] if* ;

! Decimal text to an exact rational ("0.5" -> 1/2, "-1.5" ->
! -3/2); plain integers stay integers. Alter elements are
! decimal, and quarter-tone alters must not become floats.
:: (decimal>rational) ( string -- rational )
    string "." split1 :> frac :> whole
    frac [
        whole string>number :> w
        frac string>number 10 frac length ^ / :> f
        w 0 < whole "-" head? or [ w f - ] [ w f + ] if
    ] [ string string>number ] if ;


! --- spelling ---

CONSTANT: letter-index
    H{ { "C" 0 } { "D" 1 } { "E" 2 } { "F" 3 }
       { "G" 4 } { "A" 5 } { "B" 6 } }

! Tonic pitch for a letter index and alter, octave 4, ratio
! resolved under a C tonic so that spelled under this tonic
! reproduces the C-anchored ratios (A minor anchors A4=5/3,
! as authoring under the default context does).
:: (tonic-pitch) ( letter alter -- pitch )
    28 letter + :> step
    step natural-semi alter + :> semi
    28 0 1 pitch boa [
        triadic-tuning [ step semi spelled ] with-tuning
    ] with-tonic ;

CONSTANT: mode-letter-offsets
    H{ { "major" 0 } { "ionian" 0 } { "dorian" 1 }
       { "phrygian" 2 } { "lydian" 3 } { "mixolydian" 4 }
       { "minor" 5 } { "aeolian" 5 } { "locrian" 6 } }
CONSTANT: mode-pc-offsets
    H{ { "major" 0 } { "ionian" 0 } { "dorian" 2 }
       { "phrygian" 4 } { "lydian" 5 } { "mixolydian" 7 }
       { "minor" 9 } { "aeolian" 9 } { "locrian" 11 } }

! Key signature from a MusicXML fifths count and mode: the
! major tonic letter advances four letter steps per fifth,
! the mode's tonic sits at its letter/pitch-class offset
! from that major tonic, and alter closes the gap.
:: (fifths>key) ( fifths mode -- key )
    mode mode-letter-offsets at [ drop mode ] [ "major" ] if* :> mode'
    fifths 4 * 7 floored-mod
    mode' mode-letter-offsets at + 7 floored-mod :> letter
    fifths 7 * mode' mode-pc-offsets at + 12 floored-mod :> pc
    pc letter natural-semis nth - :> alter!
    alter 6 > [ alter 12 - alter! ] when
    alter -6 < [ alter 12 + alter! ] when
    letter alter (tonic-pitch) mode' key-signature boa ;

:: (key-element>key) ( key-el -- key )
    key-el "fifths" (child-number) 0 or
    key-el "mode" (child-text) "major" or (fifths>key) ;

! Alter the key signature gives each letter (for accidental
! display reconstruction).
:: (key-alters) ( fifths -- assoc )
    H{ } clone :> alters
    fifths abs <iota> [| i |
        i 7 mod fifths 0 > "fcgdaeb" "beadgcf" ? nth 1string
        :> letter
        letter alters at 0 or fifths 0 > 1 -1 ? +
        letter alters set-at
    ] each
    alters ;

CONSTANT: clef-names
    H{ { "G2" "treble" } { "F4" "bass" } { "C3" "alto" }
       { "C4" "tenor" } { "C1" "soprano" }
       { "C2" "mezzo-soprano" } { "F3" "baritone" }
       { "C5" "baritone" } { "G1" "french" }
       { "TAB5" "tab" } { "percussion2" "percussion" }
       { "none2" "none" } }

:: (clef-element>name) ( clef-el -- string )
    clef-el "sign" (child-text) "G" or
    clef-el "line" (child-text) "2" or append
    clef-names at "treble" or ;

! --- durations ---

CONSTANT: type-durations
    H{ { "long" 4 } { "breve" 2 } { "whole" 1 }
       { "half" 1/2 } { "quarter" 1/4 } { "eighth" 1/8 }
       { "16th" 1/16 } { "32nd" 1/32 } { "64th" 1/64 }
       { "128th" 1/128 } { "256th" 1/256 }
       { "512th" 1/512 } { "1024th" 1/1024 } }

! Notated duration from type and dots, or f when the note
! carries no usable type.
:: (type-duration) ( note -- duration/f )
    note "type" (child-text) type-durations at [
        note "dot" tags-named length :> dots
        2 1 2 dots ^ / - *
    ] [ f ] if* ;

! Time-modification as { actual normal }, or f.
:: (time-modification) ( note -- pair/f )
    note "time-modification" (child) [
        dup "actual-notes" (child-number) 1 or
        swap "normal-notes" (child-number) 1 or 2array
    ] [ f ] if* ;

! --- parse state ---
! One part is parsed measure by measure. A measure-info
! holds, per voice key "staff:voice", the wrapped events
! { event time-modification tuplet-start tuplet-stop }
! (wrapping is tuplet grouping metadata, stripped later),
! the attributes declared in the measure, its barlines,
! jump signs, and whether it is implicit (pickup).
TUPLE: barline-info repeat times endings ending-type ;
TUPLE: measure-info events key time clefs left right jumps
       implicit mid-clefs ;
TUPLE: voice-info staff voice stem current-staff ;
TUPLE: part-info name measures voices voice-order staves ;

:: (voice-key) ( staff voice -- string )
    staff number>string ":" append voice number>string append ;

:: (state-get) ( state key -- value ) key state at ;
:: (state-set) ( value key state -- ) value key state set-at ;

:: (register-voice) ( state staff voice -- key )
    staff voice (voice-key) :> key
    key state "voices" (state-get) key? not [
        staff voice f staff voice-info boa
        key state "voices" (state-get) set-at
        key state "voice-order" (state-get) push
    ] when
    key ;

! Resolve a note's voice: an existing voice with this
! number currently on this staff, else one continuing
! onto this staff (its cursor has not passed the note's
! onset, so the streams do not overlap -- a separate
! voice reusing the number on another staff overlaps
! after a backup and registers separately), else a new
! voice. Returns the registry key and whether a
! staff-change marker must precede the note.
:: (resolve-voice) ( state staff voice cursor -- key cross? )
    state "voice-order" (state-get) [| key |
        key state "voices" (state-get) at voice>> voice =
    ] filter :> candidates
    candidates [| key |
        key state "voices" (state-get) at
        current-staff>> staff =
    ] find nip :> same
    same [ same f ] [
        candidates [| key |
            key state "voice-cursors" (state-get) at 0 or
            cursor <=
        ] find nip :> continuing
        continuing [ continuing t ] [
            state staff voice (register-voice) f
        ] if
    ] if ;

:: (measure-events) ( state key -- vector )
    state "measure-events" (state-get) :> events
    key events at [ ] [
        V{ } clone dup key events set-at
    ] if* ;

:: (add-marker) ( state key marker -- )
    marker f f f 4array state key (measure-events) push ;

! Mid-measure clef attributes wait for the next note of
! the voice stream they appeared in; that note's voice
! carries the clef-change marker before it. One left at
! the measure end (a clef change after the last note)
! appends to that voice's events there.
:: (take-pending-clefs) ( state key -- )
    state "pending-clefs" (state-get) :> pending
    pending [ third key = ] filter [| entry |
        state key entry second clef-change-marker boa
        (add-marker)
    ] each
    pending [ third key = not ] filter >vector
    "pending-clefs" state (state-set) ;

:: (flush-pending-clefs) ( state measure -- )
    state "pending-clefs" (state-get) [| entry |
        entry third [
            state entry third
            entry second clef-change-marker boa (add-marker)
        ] [
            entry second entry first measure clefs>> set-at
        ] if
    ] each
    V{ } clone "pending-clefs" state (state-set) ;

:: (pending-vector) ( state key -- vector )
    state "pending" (state-get) :> pending
    key pending at [ ] [
        V{ } clone dup key pending set-at
    ] if* ;

:: (add-pending) ( state key mark -- )
    mark state key (pending-vector) push ;

! Pending direction marks for an event: exact voice, then
! staff wildcard, voice wildcard, global. A wedge stop
! followed by a dynamic in the same batch is dropped (the
! dynamic closes the hairpin, as in the model); a stop
! after the dynamic is an explicit end and becomes
! cresc-end/dim-end from the open wedge kind.
:: (take-pending) ( state staff voice -- marks )
    state "pending" (state-get) :> pending
    staff voice (voice-key)
    staff number>string ":*" append
    "*:" voice number>string append "*:*" 4array
    [| key | key pending at [ >array ] [ { } ] if*
             V{ } clone key pending set-at ]
    map concat :> marks
    marks [| mark index |
        mark kind>> "wedge-stop" = [
            marks index 1 + tail
            [ kind>> dynamic-kinds member? ] any?
            [ f ] [
                mark value>> "crescendo" = "cresc-end" "dim-end" ?
                <mark>
            ] if
        ] [ mark ] if
    ] map-index sift ;

! --- attributes ---

:: (parse-attributes) ( state measure tag -- )
    tag "divisions" (child-number) [
        "divisions" state (state-set)
    ] when*
    tag "staves" (child-number) [
        state "staves" (state-get) max "staves" state (state-set)
    ] when*
    tag "key" (child) [
        (key-element>key) :> key
        measure key >>key drop
        key "key" state (state-set)
    ] when*
    tag "time" (child) [
        dup "beats" (child-text) "4" or "+" split1 drop
        string>number 4 or
        swap "beat-type" (child-number) 4 or 2array :> time
        time valid-time-signature? [
            measure time >>time drop
            time "time" state (state-set)
        ] when
    ] when*
    tag "transpose" tags-named [| transpose-el |
        transpose-el "number" attr string>number 1 or :> staff
        transpose-el "octave-change" (child-number) 0 or
        :> octaves
        transpose-el "diatonic" (child-number) 0 or
        octaves 7 * + :> dstep
        transpose-el "chromatic" (child-number) 0 or
        octaves 12 * + :> dsemi
        [ dstep dsemi transposition-interval ]
        [ drop f ] recover :> interval
        interval dup valid-transposition? [ drop f ] unless
        :> interval'
        interval' staff state "transpositions" (state-get)
        key? not and [
            interval' staff
            state "transpositions" (state-get) set-at
            staff state "staves" (state-get) max
            "staves" state (state-set)
        ] when
    ] each
    tag "clef" tags-named [| clef-el |
        clef-el "number" attr string>number 1 or :> staff
        clef-el (clef-element>name) :> name
        state "cursor" (state-get) 0 =
        state "measure-notes?" (state-get) not or [
            name staff measure clefs>> set-at
        ] [
            staff name state "last-key" (state-get) 3array
            state "pending-clefs" (state-get) push
            name staff measure mid-clefs>> set-at
        ] if
        name staff state "clefs" (state-get) set-at
        staff state "staves" (state-get) max
        "staves" state (state-set)
    ] each ;

! --- barlines and jumps ---

:: (ending-numbers) ( string -- seq )
    string "," split [ "-" split1
        [ string>number ] bi@ dup [
            [a..b] >array
        ] [ drop 1array ] if
    ] map concat sift [ integer? ] filter ;

:: (parse-barline) ( measure tag -- )
    tag "repeat" (child) :> repeat-el
    tag "ending" (child) :> ending-el
    repeat-el [ "direction" attr ] [ f ] if*
    repeat-el [ "times" attr string>number ] [ f ] if*
    ending-el [ "number" attr "" or (ending-numbers) ]
              [ { } ] if*
    ending-el [ "type" attr ] [ f ] if*
    barline-info boa :> info
    tag "location" attr "left" =
    [ measure info >>left ] [ measure info >>right ] if drop ;

CONSTANT: jump-words
    H{ { "Fine" "fine" } { "To Coda" "to-coda" }
       { "D.C. al Fine" "dc-al-fine" }
       { "D.C. al Coda" "dc-al-coda" }
       { "D.S. al Fine" "ds-al-fine" }
       { "D.S. al Coda" "ds-al-coda" } }

:: (jump-kind-of) ( direction words -- kind/f )
    direction "direction-type" (child) :> dtype
    dtype "segno" (child) [ "segno" ] [
    dtype "coda" (child) [ "coda" ] [
    words jump-words at [ ] [
    direction "sound" (child) [
        dup "fine" attr [ drop "fine" ] [
        dup "tocoda" attr [ drop "to-coda" ] [
        dup "segno" attr [ drop "segno" ] [
        dup "coda" attr [ drop "coda" ] [
        dup "dalsegno" attr [ drop "ds-al-fine" ] [
        "dacapo" attr [ "dc-al-fine" ] [ f ] if
        ] if ] if ] if ] if ] if
    ] [ f ] if*
    ] if* ] if ] if ;

! --- directions ---

CONSTANT: dynamic-names
    H{ { "ppp" "pp" } { "pp" "pp" } { "p" "p" }
       { "mp" "mp" } { "mf" "mf" } { "f" "f" }
       { "ff" "ff" } { "fff" "ff" } { "sfz" "sfz" }
       { "sf" "sfz" } { "rfz" "sfz" } }

:: (direction-target) ( tag -- staff voice key )
    tag "staff" (child-number) :> staff
    tag "voice" (child-number) :> voice
    staff voice and [ staff voice staff voice (voice-key) ] [
    staff [ staff 0 staff number>string ":*" append ] [
    voice [ 0 voice "*:" voice number>string append ] [
        0 0 "*:*"
    ] if ] if ] if ;


CONSTANT: beat-unit-durations
    H{ { "whole" 1 } { "half" 1/2 } { "quarter" 1/4 }
       { "eighth" 1/8 } { "16th" 1/16 } { "32nd" 1/32 }
       { "64th" 1/64 } { "breve" 2 } { "long" 4 } }

:: (metronome-value) ( el -- value/f )
    el "beat-unit" (child-text) beat-unit-durations at :> base
    el "per-minute" (child-text) :> per-minute
    base per-minute and [
        el "beat-unit-dot" tags-named length :> dots
        dots { 1 3/2 7/4 } ?nth [ base * ] [ base ] if*
        per-minute (decimal>rational) 2array
    ] [ f ] if ;

CONSTANT: tempo-words
    H{ { "rit." "ritardando-start" }
       { "ritardando" "ritardando-start" }
       { "accel." "accelerando-start" }
       { "accelerando" "accelerando-start" }
       { "a tempo" "a-tempo" } { "a tempo." "a-tempo" } }

:: (parse-direction) ( state measure tag -- )
    tag "direction-type" (child) :> dtype
    dtype [ ] [ tag ] if* :> dtype
    dtype "words" tags-named
    [ children>string ] map " " join :> words
    tag words (jump-kind-of) :> jump
    jump [
        jump measure jumps>> push
    ] [
        tag (direction-target) :> key! :> voice :> staff
        staff 0 > voice 0 > and [
            state "voice-order" (state-get) [| cand |
                cand state "voices" (state-get) at :> info
                info voice>> voice =
                info current-staff>> staff = info staff>> staff =
                or and
            ] find nip [
                key!
            ] [
                state staff voice (register-voice) key!
            ] if*
        ] when
        tag "sound" (child) [
            "tempo" attr [ (decimal>rational) ] [ f ] if*
        ] [ f ] if* :> sound-tempo
        dtype "metronome" (child) :> metronome-el
        metronome-el [
            metronome-el (metronome-value) [
                "metronome" swap <mark-value>
                state key rot (add-pending)
                f key state "tempo-span" (state-get) set-at
            ] when*
        ] when
        dtype children-tags [| el |
            el (tag-name) :> name
            {
                { [ name "dynamics" = ]
                  [ el children-tags ?first [
                        (tag-name) dynamic-names at [
                            <mark> state key rot (add-pending)
                        ] when*
                    ] when* ] }
                { [ name "wedge" = ]
                  [ el "type" attr :> type
                    type "stop" = [
                        key state "wedge" (state-get) at
                        "crescendo" or :> open
                        f key state "wedge" (state-get) set-at
                        "wedge-stop" open <mark-value>
                        state key rot (add-pending)
                    ] [
                        type key state "wedge" (state-get) set-at
                        type "crescendo" = "cresc-start"
                        "dim-start" ? <mark>
                        state key rot (add-pending)
                    ] if ] }
                { [ name "octave-shift" = ]
                  [ el "type" attr :> type
                    type "stop" = [
                        0 key state "ottava" (state-get) set-at
                        "ottava-end" <mark>
                        state key rot (add-pending)
                    ] [
                        el "size" attr string>number 8 or :> size
                        size 8 = 1 size 15 = 2 3 ? ? :> mag
                        type "up" = mag mag neg ? :> level
                        level key state "ottava" (state-get) set-at
                        "ottava-start" level <mark-value>
                        state key rot (add-pending)
                    ] if ] }
                { [ name "pedal" = ]
                  [ el "type" attr :> type
                    type "start" = type "change" = or [
                        type "change" = [
                            "pedal-end" <mark>
                            state key rot (add-pending)
                        ] when
                        "pedal-start" <mark>
                        state key rot (add-pending)
                    ] [
                        "pedal-end" <mark>
                        state key rot (add-pending)
                    ] if ] }
                { [ name "words" = ]
                  [ ] }
                { [ name "rehearsal" = ]
                  [ el children>string :> label
                    label empty? [ f ] [
                        label string>number dup integer?
                        [ ] [ drop label ] if
                    ] if :> value
                    "rehearsal" value f mark boa
                    state key rot (add-pending) ] }
                [ ]
            } cond
        ] each
        words " " split [ empty? not ] filter " " join
        :> words'
        words' >lower { { "pizz." "pizzicato" }
            { "pizzicato" "pizzicato" } { "arco" "arco" }
            { "con sord." "con-sordino" }
            { "con sordino" "con-sordino" }
            { "senza sord." "senza-sordino" }
            { "senza sordino" "senza-sordino" } }
        at :> technique
        technique [
            technique <mark> state key rot (add-pending)
        ] when
        words' >lower tempo-words at :> tempo-kind
        tempo-kind [
            tempo-kind <mark> :> tempo-mark
            tempo-kind { "ritardando-start"
                "accelerando-start" } member? [
                tempo-kind tempo-mark 2array key
                state "tempo-span" (state-get) set-at
            ] [
                f key state "tempo-span" (state-get) set-at
            ] if
            state key tempo-mark (add-pending)
        ] [
            technique [
                ! pizz./arco already recorded as a mark
            ] [
            words' empty? [
                key state "tempo-span" (state-get) at :> open
                open [
                    sound-tempo [
                        open second swap >>value drop
                    ] when*
                    open first "ritardando-start" =
                    "ritardando-end" "accelerando-end" ?
                    <mark> state key rot (add-pending)
                    f key state "tempo-span" (state-get) set-at
                ] [
                    sound-tempo metronome-el not and [
                        "metronome" 1/4 sound-tempo 2array
                        <mark-value> state key rot (add-pending)
                    ] when
                ] if
            ] [
                "text" words
                tag "placement" attr "below" =
                "below" "above" ?
                mark boa state key rot (add-pending)
                sound-tempo metronome-el not and [
                    "metronome" 1/4 sound-tempo 2array
                    <mark-value> state key rot (add-pending)
                ] when
            ] if
            ] if
        ] if
    ] if ;

! --- notes ---

CONSTANT: articulation-names
    H{ { "accent" "accent" } { "strong-accent" "marcato" }
       { "staccato" "staccato" } { "tenuto" "tenuto" }
       { "breath-mark" "breath" } }

! Ornament element names to mark kinds (prall is the
! MusicXML inverted-mordent).
CONSTANT: ornament-names
    H{ { "inverted-mordent" "prall" } { "mordent" "mordent" }
       { "turn" "turn" } { "trill-mark" "trill" } }

! Marks from one note's notations element, plus tuplet
! start/stop flags. Tie stop is not a model mark (the tie
! mark sits on the first note); tied start is.
:: (notation-marks) ( note -- marks tuplet-start tuplet-stop )
    V{ } clone :> marks f :> tstart! f :> tstop!
    note "notations" tags-named [| notations |
        notations children-tags [| el |
            el (tag-name) :> name
            {
                { [ name "tied" = ]
                  [ el "type" attr "start" =
                    [ "tie" <mark> marks push ] when ] }
                { [ name "slur" = ]
                  [ el "number" attr "2" = "phrase-slur" "slur" ?
                    el "type" attr "start" = "-start" "-end" ?
                    append <mark> marks push ] }
                { [ name "tuplet" = ]
                  [ el "type" attr "start" =
                    [ t tstart! ] [ t tstop! ] if ] }
                { [ name "articulations" = ]
                  [ el children-tags [| art |
                        art (tag-name) articulation-names at [
                            <mark> marks push
                        ] when*
                    ] each ] }
                { [ name "fermata" = ]
                  [ "fermata" <mark> marks push ] }
                { [ name "ornaments" = ]
                  [ el children-tags [| orn |
                        orn (tag-name) "tremolo" = [
                            "roll" <mark> marks push
                        ] [
                            orn (tag-name) ornament-names at [
                                <mark> marks push
                            ] when*
                        ] if
                    ] each ] }
                { [ name "arpeggiate" = ]
                  [ "arpeggio" <mark> marks push ] }
                { [ name "technical" = ]
                  [ el "fingering" (child-text) [
                        string>number [
                            "fingering" swap <mark-value>
                            marks push
                        ] when*
                    ] when*
                    el "down-bow" (child)
                    [ "down-bow" <mark> marks push ] when
                    el "up-bow" (child)
                    [ "up-bow" <mark> marks push ] when ] }
                [ ]
            } cond
        ] each
    ] each
    marks >array tstart tstop ;

! Lyric marks from one note's lyric elements. The number
! attribute is the verse (absent or not a positive
! integer reads as verse 1); syllabic defaults to single;
! a lyric with no text (an extender stop, an elision-only
! syllable) is skipped. An extend element of any type
! sets the extender flag.
:: (lyric-marks) ( note -- marks )
    note "lyric" tags-named [| lyric |
        lyric "text" (child-text) :> text
        text text empty? not and [
            lyric "number" attr [ string>number ] [ f ] if*
            :> verse
            verse dup integer? [ 0 > ] [ drop f ] if
            [ verse ] [ 1 ] if
            text
            lyric "syllabic" (child-text)
            dup lyric-syllabic-kinds member?
            [ ] [ drop "single" ] if
            lyric "extend" (child) >boolean
            make-lyric-mark
        ] [ f ] if
    ] map sift ;

:: (beam-marks) ( note -- marks )
    note "beam" tags-named
    [ "number" attr dup [ "1" = ] [ drop t ] if ] filter
    [ children>string ] map :> beams
    V{ } clone :> marks
    "begin" beams member?
    [ "beam-start" <mark> marks push ] when
    "end" beams member?
    [ "beam-end" <mark> marks push ] when
    marks >array ;

! Apply deferred accidental-memory updates (chord heads are
! judged against the pre-chord memory, then update in bulk).
:: (apply-acc-pending) ( state -- )
    state "acc-pending" (state-get) :> pending
    pending [| key alter |
        alter key state "acc-memory" (state-get) set-at
    ] assoc-each
    pending clear-assoc ;

! Accidental marks for a pitch: cautionary and
! parenthesized when the element's attributes say so
! (the two are distinct and combine), else forced when
! an accidental prints where key signature plus bar
! memory already imply the alter.
:: (accidental-marks) ( state staff pitch note -- marks )
    note "accidental" (child) [
        :> accidental
        { } :> marks!
        accidental "cautionary" attr "yes" = [
            marks "cautionary-accidental" <mark> suffix marks!
        ] when
        accidental "parentheses" attr "yes" = [
            marks "parenthesized-accidental" <mark> suffix
            marks!
        ] when
        marks empty? [
            staff number>string ":" append
            pitch step>> number>string append :> mem-key
            mem-key state "acc-memory" (state-get) at [
            ] [
                state "key" (state-get) key-fifths (key-alters)
                pitch pitch-letter of 0 or
            ] if* :> expected
            pitch pitch-alter expected =
            [ "forced-accidental" <mark> 1array ] [ { } ] if
        ] [ marks ] if
    ] [ { } ] if* ;

! Notehead mark for a note, or f: x, diamond and normal
! read back directly, diamond with a technical/harmonic
! element as harmonic; other notehead values (slash,
! cross, ...) have no model kind and are ignored.
:: (notehead-mark) ( note -- mark/f )
    note "notehead" (child-text) [
        :> kind
        kind { "x" "diamond" "normal" } member? [
            kind "diamond" =
            note "notations" tags-named
            [ "technical" tags-named
              [ "harmonic" (child) ] map sift empty? not ]
            map [ ] any? and
            [ "harmonic" ] [ kind ] if
            "notehead" swap <mark-value>
        ] [ f ] if
    ] [ f ] if* ;

:: (remember-accidental) ( state staff pitch -- )
    pitch pitch-alter
    staff number>string ":" append
    pitch step>> number>string append
    state "acc-pending" (state-get) set-at ;

! Sounding pitch from a pitch element under the voice's
! ottava level (the file writes the displayed pitch).
:: (note-pitch) ( state key pitch-el -- pitch )
    pitch-el "step" (child-text) "C" or >upper
    letter-index at 0 or :> letter
    pitch-el "octave" (child-number) 4 or :> octave
    pitch-el "alter" (child-text)
    [ (decimal>rational) ] [ 0 ] if* :> alter
    key state "ottava" (state-get) at 0 or :> level
    octave 7 * letter + level 7 * + :> step
    octave 7 * letter + natural-semi alter + level 12 * +
    :> semi
    state "tonic" (state-get) [
        triadic-tuning [
            [ step semi spelled ] [
                drop
                ! A spelling the triadic table does not
                ! cover (double-sharp degrees and the
                ! like): the natural degree's ratio times
                ! the chromatic semitone 25/24 per alter
                ! step, so the pitch sounds near its
                ! spelling instead of failing the import.
                step step natural-semi spelled :> natural
                semi step natural-semi - :> alter
                step semi
                natural ratio>> 25/24 alter ^ *
                pitch boa
            ] recover
        ] with-tuning
    ] with-tonic ;

! Insert a spacer rest for a time gap in this voice.
:: (add-gap) ( state key staff voice gap forward? -- )
    gap 0 > [
        state staff voice (take-pending) :> marks
        marks "spacer" <mark> suffix
        forward? [ "forward-spacer" <mark> suffix ] when
        gap state "divisions" (state-get) / 4 /
        swap rest-event boa
        1array { f f f } append
        state key (measure-events) push
    ] when ;

! One unpitched percussion note: instrument from the
! instrument reference id (a table name, a short name,
! else snare at the printed position), position from
! display-step/octave (f when it is the default).
:: (parse-unpitched-note)
    ( state key tag unpitched-el duration marks
      tm tstart tstop pending chord-el -- )
        tag "instrument" (child) [
            "id" attr
        ] [ f ] if* :> instrument-id
        instrument-id percussion-instrument? [
            instrument-id
        ] [
            instrument-id [ percussion-full-name ] [ f ] if*
            "snare" or
        ] if :> instrument
        unpitched-el "display-step" (child-text)
        "C" or >upper :> display-step
        unpitched-el "display-octave" (child-number)
        4 or :> display-octave
        display-octave 7 *
        { "C" "D" "E" "F" "G" "A" "B" } display-step
        index 0 or + :> position
        position instrument
        percussion-default-position = [ f ] [ position ]
        if :> head-position
        instrument head-position
        tag (notehead-mark) [ 1array ] [ { } ] if*
        percussion-head boa :> head
        chord-el key state "last" (state-get) at and [
            key state "last" (state-get) at :> last
            last second last first nth first :> event
            event note-event? [
                event pitch>> { } note-head boa
                head 2array event duration>>
                event marks>> chord-event boa :> chord
                chord 1array
                last second last first nth rest append
                last first last second set-nth
            ] [
                event heads>> head suffix event swap >>heads
                drop
            ] if
        ] [
            head 1array duration marks chord-event boa
            tm tstart tstop 4array :> wrapped
            state key (measure-events) :> events
            wrapped events push
            events events length 1 - pending length
            3array key state "last" (state-get) set-at
        ] if ;

:: (parse-note) ( state measure tag -- )
    tag "voice" (child-number) 1 or :> voice
    tag "staff" (child-number) 1 or :> staff
    state "cursor" (state-get) :> cursor
    state staff voice cursor (resolve-voice)
    :> cross? :> key
    key state "voices" (state-get) at staff>> :> home
    staff state "staves" (state-get) max
    "staves" state (state-set)
    key "last-key" state (state-set)
    t "measure-notes?" state (state-set)
    tag "stem" (child-text) :> stem
    stem stem "none" = not and [
        key state "voices" (state-get) at stem>>
        [ key state "voices" (state-get) at stem >>stem drop ]
        unless
    ] when
    tag "chord" (child) :> chord-el
    tag "grace" (child) :> grace-el
    key state "voice-cursors" (state-get) at 0 or :> vcursor
    chord-el grace-el or not cursor vcursor > and [
        state key home voice cursor vcursor - f (add-gap)
    ] when
    chord-el [
        state key (take-pending-clefs)
        cross? [
            state key staff 1 - staff-change-marker boa
            (add-marker)
            key state "voices" (state-get) at
            staff >>current-staff drop
        ] when
    ] unless
    tag "duration" (child-number) 0 or :> units
    tag (type-duration) :> typed
    tag (time-modification) :> tm
    typed [
    ] [
        units state "divisions" (state-get) / 4 /
        tm [ first2 / * ] when*
    ] if* :> duration
    state home voice (take-pending) :> pending
    tag (notation-marks) :> tstop :> tstart :> nmarks
    tag (beam-marks) :> bmarks
    tag "pitch" (child) :> pitch-el
    tag "rest" (child) :> rest-el
    pitch-el [
        chord-el [ state (apply-acc-pending) ] unless
        state key pitch-el (note-pitch) :> pitch
        state staff pitch tag (accidental-marks) :> acc-marks
        state staff pitch (remember-accidental)
        grace-el [
            "grace" grace-el "slash" attr "yes" =
            [ "acciaccatura" ] [ f ] if <mark-value>
        ] [ f ] if :> gmark
        tag "cue" (child) [ "cue" <mark> ] [ f ] if :> cmark
        pending nmarks append bmarks append acc-marks append
        tag (notehead-mark) [ suffix ] when*
        gmark [ suffix ] when*
        cmark [ suffix ] when*
        tag (lyric-marks) append :> marks
        chord-el [
            key state "last" (state-get) at :> last
            last [
                last second last first nth :> wrapped
                wrapped first :> event
                event note-event? [
                    event pitch>> event marks>>
                    last third tail note-head boa
                    pitch marks note-head boa 2array
                    event duration>>
                    event marks>> last third head
                    chord-event boa :> chord
                    chord 1array wrapped rest append
                    last second last first set-nth
                ] [
                    event dup heads>> pitch marks note-head boa
                    suffix >>heads drop
                    event dup marks>> pending append >>marks drop
                ] if
            ] [
                pitch duration marks note-event boa
                tm tstart tstop 4array :> wrapped
                state key (measure-events) :> events
                wrapped events push
                events events length 1 - 2array
                key state "last" (state-get) set-at
            ] if
        ] [
            pitch duration marks note-event boa
            tm tstart tstop 4array :> wrapped
            state key (measure-events) :> events
            wrapped events push
            events events length 1 - pending length 3array
            key state "last" (state-get) set-at
        ] if
    ] [
        tag "unpitched" (child) :> unpitched-el
        unpitched-el [
            state key tag unpitched-el duration
            pending nmarks append bmarks append
            tm tstart tstop pending chord-el
            (parse-unpitched-note)
        ] [
        rest-el [
            pending nmarks append bmarks append
            tag (lyric-marks) append :> marks!
            tag "print-object" attr "no" = [
                marks "spacer" <mark> suffix marks!
            ] when
            duration marks rest-event boa
            tm tstart tstop 4array :> wrapped
            state key (measure-events) :> events
            wrapped events push
            events events length 1 - pending length 3array
            key state "last" (state-get) set-at
        ] [
            ! other note kinds: time passes, nothing
            ! enters the model
            f key state "last" (state-get) set-at
        ] if
        ] if
    ] if
    grace-el chord-el or not [
        cursor units + :> new-cursor
        new-cursor "cursor" state (state-set)
        new-cursor key state "voice-cursors" (state-get) set-at
    ] when ;

:: (parse-forward) ( state tag -- )
    tag "duration" (child-number) 0 or :> units
    tag "voice" (child-number) :> voice
    tag "staff" (child-number) :> staff
    voice staff and [
        state "cursor" (state-get) :> cursor
        state staff voice cursor (resolve-voice)
        :> cross? :> key
        key state "voices" (state-get) at staff>> :> home
        key "last-key" state (state-set)
        t "measure-notes?" state (state-set)
        state key (take-pending-clefs)
        cross? [
            state key staff 1 - staff-change-marker boa
            (add-marker)
            key state "voices" (state-get) at
            staff >>current-staff drop
        ] when
        key state "voice-cursors" (state-get) at 0 or :> vcursor
        state key home voice
        cursor units + vcursor - t (add-gap)
        cursor units + key
        state "voice-cursors" (state-get) set-at
    ] when
    state "cursor" (state-get) units +
    "cursor" state (state-set) ;

:: (parse-backup) ( state tag -- )
    state "cursor" (state-get)
    tag "duration" (child-number) 0 or -
    0 max "cursor" state (state-set) ;

! Tuplet grouping over wrapped events: a run sharing one
! time-modification (actual != normal), bounded by tuplet
! start/stop notations when present. Nested tuplets arrive
! as one combined modification and become one group.
:: (group-tuplets) ( wrapped -- events )
    V{ } clone :> out
    0 :> i!
    wrapped length :> n
    [ i n < ] [
        i wrapped nth :> w
        w second :> tm
        tm [ first2 = ] [ f ] if* :> plain-tm?
        w first grace-event? tm not or plain-tm? or [
            w first out push i 1 + i!
        ] [
            V{ } clone :> group
            f :> stopped!
            [ i n < stopped not and ] [
                i wrapped nth :> w2
                w2 second tm = w2 first grace-event? not and [
                    w2 first group push
                    i 1 + i!
                    w2 fourth [
                        ! stop flags repeat over the last
                        ! sub-group of a nested tuplet: keep
                        ! going while the next event also stops
                        i n < [
                            i wrapped nth fourth not stopped!
                        ] [ t stopped! ] if
                    ] when
                ] [ t stopped! ] if
            ] while
            group >array tm second tm first /
            tm first number>string "/" append
            tm second number>string append
            tuplet-group boa out push
        ] if
    ] while
    out >array ;

! Strip trailing forward-padding spacers and the internal
! forward-spacer mark from the rest.
! Notations the exporter duplicates onto every chord head
! (event-level slur, articulations, ...) come back as head
! marks; marks common to all heads move back to the event.
! Ties stay on the heads: an event-level chord tie and
! per-head ties export identically, and head ties are the
! form the from-events conversion produces. Lyric
! syllables ride on the first head only in the file, so
! they are not common marks: lyric marks on any head move
! to the chord event, identical duplicates collapsing.
:: (finalize-chord) ( event -- event' )
    event chord-event? [
        event heads>> :> heads
        heads [ marks>> lyric-marks ] map concat
        { } [| kept mark |
            mark kept member? [ kept ] [ kept mark suffix ] if
        ] reduce :> lyrics
        heads [| head |
            head clone
            head marks>> [ lyric-mark? not ] filter >>marks
        ] map :> heads'
        heads' first marks>> [| mark |
            mark kind>> { "tie" "notehead"
                "parenthesized-accidental" } member? not
            heads' [ marks>> mark swap member? ] all? and
        ] filter :> common
        common empty? lyrics empty? and [ event ] [
            heads' [| head |
                head clone
                head marks>> common diff >>marks
            ] map event duration>>
            event marks>> common append lyrics append
            chord-event boa
        ] if
    ] [ event ] if ;

:: (clean-events) ( events -- events' )
    events >array :> evts!
    [ evts empty? not [
          evts last spacer-event? [
              evts last marks>> "forward-spacer" has-mark?
          ] [ f ] if
      ] [ f ] if ] [
        evts but-last evts!
    ] while
    evts [| event! |
        event (finalize-chord) event!
        event rest-event? [
            event clone
            event marks>>
            [ kind>> "forward-spacer" = not ] filter >>marks
        ] [ event ] if
    ] map ;

:: (parse-measure) ( state tag -- measure )
    H{ } clone f f H{ } clone f f V{ } clone
    tag "implicit" attr "yes" = H{ } clone
    measure-info boa :> measure
    V{ } clone "pending-clefs" state (state-set)
    f "last-key" state (state-set)
    f "measure-notes?" state (state-set)
    measure events>> "measure-events" state (state-set)
    0 "cursor" state (state-set)
    H{ } clone "voice-cursors" state (state-set)
    H{ } clone "last" state (state-set)
    H{ } clone "acc-memory" state (state-set)
    H{ } clone "acc-pending" state (state-set)
    tag children-tags [| child |
        child (tag-name) :> name
        {
            { [ name "note" = ]
              [ state measure child (parse-note) ] }
            { [ name "backup" = ] [ state child (parse-backup) ] }
            { [ name "forward" = ]
              [ state child (parse-forward) ] }
            { [ name "attributes" = ]
              [ state measure child (parse-attributes) ] }
            { [ name "direction" = ]
              [ state measure child (parse-direction) ] }
            { [ name "barline" = ]
              [ measure child (parse-barline) ] }
            { [ name "sound" = ]
              [ child "fine" attr [ "fine" ] [
                child "tocoda" attr [ "to-coda" ] [
                child "segno" attr [ "segno" ] [
                child "coda" attr [ "coda" ] [
                child "dalsegno" attr [ "ds-al-fine" ] [
                child "dacapo" attr [ "dc-al-fine" ] [ f ] if
                ] if ] if ] if ] if ] if
                [ measure jumps>> push ] when* ] }
            [ ]
        } cond
    ] each
    state measure (flush-pending-clefs)
    measure events>> [| key wrapped |
        wrapped >array (group-tuplets) (clean-events)
        key measure events>> set-at
    ] assoc-each
    ! A voice that stops short of the measure's longest
    ! voice (engravers omit trailing rests in secondary
    ! voices) is padded with a spacer rest: the measure
    ! is a time container and the missing time is an
    ! implicit rest. Sounding is unchanged; bar totals
    ! and exporter onsets stay aligned across voices.
    measure events>> values
    [ [ event-duration ] map sum ] map
    dup empty? [ drop 0 ] [ supremum ] if :> target
    ! Only a measure whose longest voice fills the meter
    ! in force is padded: pickup, cadenza and meterless
    ! measures keep their authored totals.
    state "time" (state-get) [
        time-signature-duration target =
    ] [ f ] if* :> pad?
    measure events>> [| key events |
        target events [ event-duration ] map sum - :> gap
        pad? gap 0 > and [
            events gap "spacer" <mark> 1array
            rest-event boa suffix
            key measure events>> set-at
        ] when
    ] assoc-each
    measure ;

! --- repeat reconstruction ---
! Barlines are part-wide; each voice collapses the same
! measure ranges into repeat-section bars, so voices stay
! aligned. A repeat body or ending spanning measures joins
! them with barline markers, the inverse of the exporter.

:: (forward-at?) ( measures i -- ? )
    i measures nth left>> [
        repeat>> "forward" =
    ] [ f ] if*
    i 0 > [
        i 1 - measures nth right>> [
            repeat>> "forward" = or
        ] when*
    ] when ;

:: (backward-at?) ( measures i -- ? )
    i measures nth right>> [
        repeat>> "backward" =
    ] [ f ] if* ;

:: (ending-start-at?) ( measures i -- ? )
    i measures nth left>> [
        ending-type>> "start" =
    ] [ f ] if*
    i 0 > [
        i 1 - measures nth right>> [
            ending-type>> "start" = or
        ] when*
    ] when ;

:: (ending-stop-at?) ( measures i -- ? )
    i measures nth right>> [
        ending-type>> { "stop" "discontinue" } member?
    ] [ f ] if* ;

:: (ending-numbers-at) ( measures i -- seq )
    i measures nth left>> :> left
    left [
        left endings>> empty? not
    ] [ f ] if [
        left endings>>
    ] [
        i 0 > [
            i 1 - measures nth right>> :> right
            right [
                right endings>> empty? not
            ] [ f ] if [
                right endings>>
            ] [ { 1 } ] if
        ] [ { 1 } ] if
    ] if ;

DEFER: (build-bars)

:: (flatten-bars) ( bars -- events )
    bars [ events>> ] map
    { } [| acc events |
        acc empty? [ events ] [
            acc barline-marker new suffix events append
        ] if
    ] reduce >array ;

:: (range-events) ( measures bars lo hi jumps? -- events )
    measures bars lo hi jumps? f (build-bars) (flatten-bars) ;

:: (collapsed-bar) ( bars lo hi jumps measures -- bar )
    lo bars nth clone :> bar
    jumps [
        hi lo - 1 + <iota> [ lo + measures nth jumps>> ] map
        concat >array sift :> kinds
        kinds empty? not [
            bar attributes>> [ clone ] [ H{ } clone ] if*
            :> attrs
            kinds "jumps" attrs set-at
            bar attrs >>attributes drop
        ] when
    ] when
    bar ;

! Find a repeat starting at i: { kind body-end alt-ranges
! times next-index } or f. kind is "plain" or "volta";
! alt-ranges are { lo hi count } triples.
:: (find-repeat) ( measures i hi implicit? -- spec/f )
    i measures swap (forward-at?) implicit? or not [ f ] [
        f :> spec!
        i :> j!
        [ j hi < spec not and ] [
            j i > j measures swap (forward-at?) and [
                ! a later forward start: bars before it are plain
                hi j! f spec!
            ] [
                j measures swap (ending-start-at?) j i > and [
                    ! volta: body i..j-1, then endings
                    V{ } clone :> alts
                    j :> e!
                    [ e hi < [
                          e measures swap (ending-start-at?)
                      ] [ f ] if ] [
                        e measures swap (ending-numbers-at)
                        length 1 max :> count
                        e :> e-start
                        [ e hi < [
                              e measures swap
                              (ending-stop-at?) not [
                                  e 1 + hi < [
                                      e 1 + measures swap
                                      (ending-start-at?) not
                                  ] [ f ] if
                              ] [ f ] if
                          ] [ f ] if ] [
                            e 1 + e!
                        ] while
                        e-start e count 3array alts push
                        e 1 + e!
                    ] while
                    alts empty? not [
                        "volta" j 1 - alts >array f e 5 narray spec!
                    ] when
                    hi j!
                ] [
                    j measures swap (backward-at?) [
                        j measures nth right>> times>> 2 or
                        1 max :> times
                        "plain" j { } times j 1 + 5 narray spec!
                    ] [
                        j 1 + j!
                    ] if
                ] if
            ] if
        ] while
        spec
    ] if ;

! span? is f when recursing into a repeat body or ending:
! a repeat spanning the whole range there is the one being
! built, not a nested one.
:: (build-bars) ( measures bars lo hi jumps? span? -- bars' )
    V{ } clone :> out
    lo :> i!
    t :> implicit-allowed!
    [ i hi < ] [
        measures i hi implicit-allowed (find-repeat) :> spec!
        spec span? not and i lo = and [
            4 spec nth hi = [ f spec! ] when
        ] when
        spec [
            spec first :> kind
            spec second :> body-end
            spec third :> alts
            spec 3 swap nth :> times
            4 spec nth :> next
            measures bars i body-end 1 + jumps?
            (range-events) :> body
            kind "volta" = [
                alts [| alt |
                    measures bars alt first alt second 1 +
                    jumps? (range-events) :> alt-events
                    alt third alt-events <repetition>
                ] map concat >array
            ] [
                times { } <repetition> >array
            ] if :> alternatives
            body alternatives repeat-section boa 1array
            bars i next 1 - jumps? measures
            (collapsed-bar) clone swap >>events out push
            next i! t implicit-allowed!
        ] [
            i bars nth clone :> plain-bar
            jumps? [
                i measures nth jumps>> >array sift :> kinds
                kinds empty? not [
                    plain-bar attributes>>
                    [ clone ] [ H{ } clone ] if* :> attrs
                    kinds "jumps" attrs set-at
                    plain-bar attrs >>attributes drop
                ] when
            ] when
            plain-bar out push
            i 1 + i! f implicit-allowed!
        ] if
    ] while
    out >array ;

! --- part and score assembly ---

! The key a part declares in its first measure, or f.
:: (initial-key) ( part-el -- key/f )
    part-el children-tags [ (tag-name) "measure" = ] filter
    ?first [
        "attributes" tags-named ?first [
            "key" (child) [ (key-element>key) ] [ f ] if*
        ] [ f ] if*
    ] [ f ] if* ;

:: (initial-attributes) ( part-el -- key time )
    part-el children-tags [ (tag-name) "measure" = ] filter
    ?first [
        "attributes" tags-named ?first [
            dup "key" (child) [
                (key-element>key)
            ] [ 0 "major" (fifths>key) ] if*
            swap "time" (child) [
                dup "beats" (child-text) "4" or "+" split1 drop
                string>number 4 or
                swap "beat-type" (child-number) 4 or 2array
            ] [ f ] if*
        ] [ 0 "major" (fifths>key) f ] if*
    ] [ 0 "major" (fifths>key) f ] if* ;

:: (new-part-state) ( tonic -- state )
    H{ } clone :> state
    1 "divisions" state (state-set)
    0 "major" (fifths>key) "key" state (state-set)
    f "time" state (state-set)
    H{ } clone "clefs" state (state-set)
    H{ } clone "transpositions" state (state-set)
    1 "staves" state (state-set)
    tonic "tonic" state (state-set)
    H{ } clone "ottava" state (state-set)
    H{ } clone "wedge" state (state-set)
    H{ } clone "tempo-span" state (state-set)
    H{ } clone "pending" state (state-set)
    H{ } clone "voices" state (state-set)
    V{ } clone "voice-order" state (state-set)
    V{ } clone "pending-clefs" state (state-set)
    f "last-key" state (state-set)
    f "measure-notes?" state (state-set)
    state ;

! Change attributes per measure: declared key/time/clef
! values that differ from the state in force. Measure 0
! declarations are initial, except in later parts where a
! key/time differing from the score's is a bar-0 change.
:: (measure-changes) ( measures score-key score-time first-part?
                       -- changes )
    score-key :> current-key!
    score-time :> current-time!
    H{ } clone :> current-clefs
    measures [| measure index |
        H{ } clone :> change
        measure key>> :> key
        key [
            index 0 = first-part? and [
                key current-key!
            ] [
                key current-key key=? not [
                    key "key" change set-at
                ] when
                key current-key!
            ] if
        ] when
        measure time>> :> time
        time [
            index 0 = first-part? and [
                time current-time!
            ] [
                time current-time = not [
                    time "time" change set-at
                ] when
                time current-time!
            ] if
        ] when
        H{ } clone :> clef-changes
        measure clefs>> [| staff clef |
            staff current-clefs at :> existing
            index 0 > existing clef = not and [
                clef staff clef-changes set-at
            ] when
            clef staff current-clefs set-at
        ] assoc-each
        clef-changes assoc-empty? not [
            clef-changes "clefs" change set-at
        ] when
        measure mid-clefs>> [| staff clef |
            clef staff current-clefs set-at
        ] assoc-each
        change
    ] map-index ;

:: (bar-attributes) ( change staff -- attributes/f )
    H{ } clone :> attrs
    "key" change at [ "key" attrs set-at ] when*
    "time" change at [ "time" attrs set-at ] when*
    "clefs" change at [
        staff swap at [ "clef" attrs set-at ] when*
    ] when*
    attrs assoc-empty? [ f ] [ attrs ] if ;

:: (part-voices) ( part measures changes jumps? -- voices )
    part voices>> :> registry
    part staves>> :> staff-count
    jumps? :> jumps-pending!
    staff-count <iota> [| s |
        s 1 + :> staff
        part voice-order>> [
            registry at staff>> staff =
        ] filter :> keys
        keys empty? [
            { f } 
        ] [
            keys
        ] if [| key |
            key [
                key registry at :> info
                measures [| measure index |
                    key measure events>> at { } or :> events
                    events empty? [
                        ! A voice absent from this measure
                        ! still occupies its time: a spacer
                        ! of the measure's longest voice keeps
                        ! bar totals, repeat ranges and
                        ! segment alignment across voices.
                        measure events>> values
                        [ [ event-duration ] map sum ] map
                        dup empty? [ drop 0 ] [ supremum ] if
                        dup 0 > [
                            "spacer" <mark> 1array
                            rest-event boa 1array
                        ] [ drop { } ] if
                    ] [ events ] if
                    index changes nth staff (bar-attributes)
                    bar boa
                ] map-index :> plain
                measures plain 0 measures length
                jumps-pending dup [ f jumps-pending! ] when t
                (build-bars) info stem>> voice-part boa
            ] [
                f
            ] if
        ] map
    ] map :> by-staff
    ! fill empty staves with empty voices matching the
    ! collapsed bar count and attributes of a sibling voice
    by-staff concat sift ?first :> sibling
    by-staff [| voices |
        voices [| voice |
            voice [ voice ] [
                sibling [
                    sibling bars>> [| sibling-bar |
                        { } sibling-bar attributes>> bar boa
                    ] map f voice-part boa
                ] [
                    measures [ drop { } f bar boa ] map
                    f voice-part boa
                ] if
            ] if
        ] map
    ] map ;

! The part-name as a model part name, dropping the
! exporter's defaults ("Staff N" for an unnamed staff,
! "Piano"/the group kind for an unnamed group) so an
! unnamed score round-trips unnamed. A real part actually
! called "Staff 2" or "Piano" loses its name the same way.
:: (default-part-name?) ( name -- ? )
    name length 6 > [
        name "Staff " head?
        name 6 tail [ digit? ] all? and
    ] [ f ] if ;

:: (imported-part-name) ( name -- name/f )
    name [
        name empty? name (default-part-name?) or
    ] [ t ] if [ f ] [ name ] if ;

:: (imported-group-name) ( name -- name/f )
    name (imported-part-name)
    dup { "Piano" "PianoStaff" "StaffGroup" } member?
    [ drop f ] when ;

:: (parse-part) ( part-el name tonic score-key score-time
                  first-part? -- part-info staves-items )
    tonic (new-part-state) :> state
    part-el children-tags [ (tag-name) "measure" = ] filter
    [ state swap (parse-measure) ] map :> measures
    state "staves" (state-get) :> staff-count
    measures score-key score-time first-part?
    (measure-changes) :> changes
    name measures state "voices" (state-get)
    state "voice-order" (state-get) staff-count part-info boa :> part
    part measures changes first-part? (part-voices) :> by-staff
    measures ?first [ clefs>> ] [ H{ } clone ] if* :> clefs
    by-staff [| voices index |
        index 1 + clefs at
        [ ] [ index 0 = "treble" "bass" ? ] if*
        voices
        index 1 + state "transpositions" (state-get) at
        staff-count 1 = name (imported-part-name) f ?
        staff boa
    ] map-index :> staves
    part
    staff-count 1 > [
        name "Piano" = staff-count 2 = or
        "PianoStaff" "StaffGroup" ? staves f
        name (imported-group-name) staff-group boa 1array
    ] [ staves ] if ;

:: (part-names) ( root -- assoc )
    H{ } clone :> names
    root "part-list" (child) [
        "score-part" tags-named [| score-part |
            score-part "part-name" (child-text) [
                score-part "id" attr names set-at
            ] when*
        ] each
    ] when*
    names ;

:: (header-text) ( root -- title composer opus )
    root "work" (child) :> work
    work [ "work-title" (child-text) ] [ f ] if*
    root "movement-title" (child-text) or :> title!
    work [ "work-number" (child-text) ] [ f ] if* :> opus
    root "identification" (child) [
        "creator" tags-named
        dup [ "type" attr "composer" = ] filter ?first
        swap ?first or [ children>string ] [ f ] if*
    ] [ f ] if* :> composer
    title [
        root "credit" tags-named
        [ "credit-words" tags-named ] map concat
        ?first [ children>string title! ] when*
    ] unless
    title composer opus ;

! The part-list in order, as entries: { "part" id } for a
! score-part, { "start" delimiter barline? name } and
! { "stop" } for part-group boundaries. group-symbol
! bracket/brace map to the delimiter, square reads as
! bracket and line/none/absent as f; group-barline
! yes/no map to barline?, absent reads as connected (the
! MusicXML default). A group-name is kept as the ensemble
! name.
:: (part-list-entries) ( root -- entries )
    root "part-list" (child) [
        children-tags [| el |
            el (tag-name) {
                { "score-part" [ "part" el "id" attr 2array ] }
                { "part-group" [
                    el "type" attr "stop" = [
                        { "stop" }
                    ] [
                        "start"
                        el "group-symbol" (child-text) {
                            { "bracket" [ "bracket" ] }
                            { "square" [ "bracket" ] }
                            { "brace" [ "brace" ] }
                            [ drop f ]
                        } case
                        el "group-barline" (child-text)
                        "no" = not
                        el "group-name" (child-text)
                        4 narray
                    ] if
                ] }
                [ drop f ]
            } case
        ] map sift
    ] [ { } ] if* ;

! Assemble parsed part items (id -> item) under the
! part-list's part-group boundaries as ensemble-groups.
! Stack discipline: a stop closes the innermost open
! group (numbers are not matched), unclosed groups close
! at the end, a stop with nothing open is ignored, and a
! group holding fewer than two items dissolves into its
! item. Parts missing from the part-list append at the
! end in document order.
! Push an item into the innermost frame; frames are
! { info items }, info f at the root and
! { delimiter barline? name } inside a part-group.
:: (frame-push) ( frames item -- frames' )
    frames last first
    frames last second item suffix 2array
    frames but-last swap suffix ;

! Close the innermost frame into its parent as an
! ensemble-group (dissolving under two items).
:: (frame-close) ( frames -- frames' )
    frames last :> frame
    frames but-last :> rest
    frame second length 2 >= [
        frame first second "StaffGroup" "ChoirStaff" ?
        frame second f frame first third
        frame first first frame first second
        ensemble-group boa
    ] [ frame second ?first ] if
    [ rest swap (frame-push) ] [ rest ] if* ;

:: (assemble-items) ( entries by-id order -- items )
    { { f { } } } :> frames!
    { } :> seen!
    entries [| entry |
        entry first {
            { "part" [
                entry second by-id at [
                    seen entry second suffix seen!
                    frames swap (frame-push) frames!
                ] when*
            ] }
            { "start" [
                frames entry rest { } 2array suffix frames!
            ] }
            { "stop" [
                frames length 1 > [
                    frames (frame-close) frames!
                ] when
            ] }
            [ drop ]
        } case
    ] each
    [ frames length 1 > ]
    [ frames (frame-close) frames! ] while
    frames first second
    order [ seen member? not ] filter
    [ by-id at ] map sift append ;

:: (pickup-duration) ( part time -- duration/f )
    part measures>> ?first [
        dup implicit>> [
            events>> values
            [ [ event-duration ] map sum ] map
            dup empty? [ drop 0 ] [ supremum ] if :> longest
            longest 0 > time
            [ longest time time-signature-duration < ]
            [ t ] if and [ longest ] [ f ] if
        ] [ drop f ] if
    ] [ f ] if* ;

:: (doc>notation-score) ( doc -- score )
    doc body>> :> root
    root (tag-name) "score-partwise" =
    [ "not a score-partwise MusicXML document" throw ] unless
    root children-tags [ (tag-name) "part" = ] filter :> parts
    parts empty? [ "no parts in MusicXML document" throw ] when
    parts first (initial-attributes) :> score-time :> score-key
    root (part-names) :> names
    root (header-text) :> opus :> composer :> title
    V{ } clone :> parsed
    parts [| part-el index |
        part-el part-el "id" attr names at
        part-el (initial-key) [ tonic>> ]
        [ score-key tonic>> ] if*
        score-key score-time index 0 =
        (parse-part) 2array parsed push
    ] each-index
    H{ } clone :> by-id
    parts parsed zip [| pair |
        pair second second first
        pair first "id" attr by-id set-at
    ] each
    root (part-list-entries) by-id
    parts [ "id" attr ] map (assemble-items) :> items
    parsed first first score-time (pickup-duration) :> partial
    score-key tonic>> score-key mode>> "triadic" 440
    score-time { 4 4 } or partial items title f composer opus
    f f f score boa ;

! --- compressed MusicXML (.mxl) ---
! A .mxl file is a zip archive whose META-INF/container.xml
! names the score document (rootfile full-path). Entries
! are read through the central directory, so data
! descriptors and entry order do not matter; stored and
! deflated entries are supported (raw deflate through
! compression.inflate with a zlib header prepended).
:: (u16) ( offset bytes -- n )
    offset bytes nth offset 1 + bytes nth 8 shift + ;

:: (u32) ( offset bytes -- n )
    offset bytes (u16) offset 2 + bytes (u16) 16 shift + ;

:: (zip-entries) ( bytes -- assoc )
    bytes length 22 - :> start!
    [ start 0 >=
      start bytes (u32) 0x06054b50 = not and ]
    [ start 1 - start! ] while
    start 0 < [ "not a zip archive" throw ] when
    start 16 + bytes (u32) :> central
    start 10 + bytes (u16) :> count
    H{ } clone :> entries
    central :> pos!
    count <iota> [ drop
        pos bytes (u32) 0x02014b50 =
        [ "bad zip central directory" throw ] unless
        pos 10 + bytes (u16) :> method
        pos 20 + bytes (u32) :> size
        pos 28 + bytes (u16) :> name-length
        pos 30 + bytes (u16) :> extra-length
        pos 32 + bytes (u16) :> comment-length
        pos 42 + bytes (u32) :> local
        pos 46 + dup name-length + bytes <slice>
        utf8 decode :> name
        local 26 + bytes (u16) :> local-name-length
        local 28 + bytes (u16) :> local-extra-length
        local 30 + local-name-length + local-extra-length +
        :> data-start
        data-start dup size + bytes <slice> >byte-array
        :> data
        method {
            { 0 [ data ] }
            { 8 [ B{ 0x78 0x9c } data append
                  ! trailing zeros: the bit reader
                  ! looks ahead past the final block
                  B{ 0 0 0 0 0 0 0 0 } append
                  zlib-inflate ] }
            [ "unsupported zip compression method" throw ]
        } case name entries set-at
        pos 46 + name-length + extra-length +
        comment-length + pos!
    ] each
    entries ;

:: (mxl-score-text) ( bytes -- string )
    bytes (zip-entries) :> entries
    "META-INF/container.xml" entries at [
        utf8 decode string>xml body>>
        "rootfile" deep-tags-named ?first [
            "full-path" attr
        ] [ f ] if*
    ] [ f ] if* :> rootfile
    rootfile [ rootfile entries at ] [ f ] if [
    ] [
        entries keys
        [ dup ".xml" tail? swap ".musicxml" tail? or ]
        filter
        [ "META-INF/" head? not ] filter ?first
        [ entries at ]
        [ "no score document in .mxl archive" throw ] if*
    ] if* utf8 decode ;

PRIVATE>

! musicxml>notation-score reads score-partwise MusicXML
! text into the notation model, preserving spelling,
! voices, staves, bars, marks and repeats. Ratios are
! re-derived under each part's initial key tonic with the
! triadic tuning table; see the file header for losses.
: musicxml>notation-score ( string -- score )
    string>xml (doc>notation-score) ;

! musicxml-file>notation-score reads a .musicxml/.xml
! text file or a compressed .mxl archive (detected by the
! zip magic, not the extension).
:: musicxml-file>notation-score ( path -- score )
    path binary file-contents :> bytes
    bytes length 4 >=
    0 4 bytes <slice> >byte-array B{ 0x50 0x4b 0x03 0x04 } =
    and [
        bytes (mxl-score-text)
    ] [
        bytes utf8 decode
    ] if musicxml>notation-score ;
