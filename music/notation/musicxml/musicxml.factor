! Factor Music Words -- MusicXML engraving projection.
!
! Renders a score as score-partwise MusicXML 4.0 text, the
! interchange counterpart of the LilyPond projection. A plain
! staff group (piano grand staff) becomes one part with
! several staves, as MuseScore writes piano music; an
! ungrouped staff becomes its own part; an ensemble group
! keeps each part inside separate and wraps them in
! part-group start/stop elements in the part-list
! (group-name, group-symbol from the delimiter, group-barline
! from barline?), nested groups numbered outer-first.
! Voices within a part are written measure by measure with
! <backup> between them.
!
! Spelling drives pitch step/alter/octave; the exact
! just-intonation ratio is not representable in MusicXML and
! stays in the model (the sounding projection keeps it).
! A spacer rest is an invisible rest (print-object="no") that
! still advances time. Ottava spans write the displayed pitch
! (sounding pitch shifted by the ottava level) plus an
! octave-shift direction, per MusicXML convention.
!
! Bar key/meter/clef changes become one attributes element
! in their measure; a clef-change marker inside a bar
! becomes an attributes element at its position, numbered
! for the staff the voice is then on, and a staff-change
! marker moves the voice's following notes (and
! directions) to that staff number of the part. The score
! header becomes work,
! movement-title and identification/creator when set.
!
! Lyric syllables become lyric elements on their note
! (number = verse, syllabic, text, extend for a melisma
! extender), after notations as the schema orders them;
! a chord's syllables ride on its first head note only.
! Jump signs become directions at their measure edge:
! segno/coda direction-types at the left, words
! (Fine/To Coda/D.C. al Fine/...) at the right, each with
! a sound element (segno/coda/fine/tocoda/dacapo/
! dalsegno) so playback follows the jump. Signs declared
! in several voices of a part emit once per measure.
!
! A transposing staff writes written pitch and written
! key, with an attributes/transpose element in the first
! measure (diatonic/chromatic, plus octave-change when
! the interval spans an octave or more, so a B-flat tenor
! is diatonic -1, chromatic -2, octave-change -1; numbered
! per staff when a part's staves transpose differently).
! The exact interval ratio is not in MusicXML; the
! importer re-derives it from the spelling.
!
! Rehearsal marks become rehearsal directions above the
! staff (an automatic mark writes its computed letter,
! A, B, C, ... per voice, so the file always carries
! explicit text). A parenthesized accidental writes
! parentheses="yes" on the accidental element, distinct
! from cautionary="yes"; the two combine. A notehead
! change writes a notehead element (x, diamond, normal;
! harmonic as diamond plus a technical/harmonic element,
! the MusicXML spelling of a harmonic head).
!
! A nonstandard duration (no type+dots spelling, e.g. a
! 5/8 note or a whole-measure rest in 5/4) is split into
! tied standard pieces, rests in sequence; types go to
! 1024th. Key signatures beyond +-7 fifths and
! french/tab/percussion/none clefs are written as declared.
!
! Repeat-sections become repeat/ending barlines. They should
! start at a bar boundary (fold-repeats and repeat-volta
! authored as a whole bar do); a repeat starting mid-bar is
! written as its own measures. Repeat barlines are part-wide:
! if only one voice of a part is folded, the other voices are
! padded with empty measures, so fold voices consistently.
USING: accessors arrays ascii assocs combinators continuations
       kernel locals math
       math.functions math.order math.parser music.notation.model
       sequences sequences.generalizations sorting splitting
       strings vectors ;
IN: music.notation.musicxml

<PRIVATE

! Divisions per quarter note. 1920 = 2^7 * 3 * 5 keeps
! 64th notes, triplets and quintuplets exact in duration units.
CONSTANT: divisions 1920

TUPLE: barline-spec style repeat-direction repeat-times
       ending-number ending-type ;
! jumps-left/right are the jump sign kinds at the
! measure's left/right edge (head/tail signs of its bar).
TUPLE: segment events left right key time clef
       jumps-left jumps-right ;
TUPLE: part-spec name staves transpositions ;
TUPLE: voice-spec voice staff-num voice-num stem ;
TUPLE: tuplet-info actual normal first? last? ;
TUPLE: event-ctx voice scale tuplets ;
TUPLE: export-ctx score state time-changes ;

! --- text helpers ---

: (escape) ( string -- string' )
    "&" "&amp;" replace
    "<" "&lt;" replace
    ">" "&gt;" replace
    "\"" "&quot;" replace
    "'" "&apos;" replace ;

:: (el) ( name content -- string )
    "<" name append ">" append content append
    "</" append name append ">" append ;

: (num-el) ( name n -- string )
    number>string (el) ;


! --- pitch, key, clef ---

:: (key>xml) ( key -- string )
    "<key>"
    "fifths" key key-fifths (num-el) append
    "mode" key mode>> (escape) (el) append
    "</key>" append ;

:: (time>xml) ( time -- string )
    "<time>"
    "beats" time first (num-el) append
    "beat-type" time second (num-el) append
    "</time>" append ;

! Alter the key signature gives each letter.
:: (key-alters) ( fifths -- assoc )
    H{ } clone :> alters
    fifths abs <iota> [| i |
        i 7 mod fifths 0 > "fcgdaeb" "beadgcf" ? nth 1string
        :> letter
        letter alters at 0 or fifths 0 > 1 -1 ? +
        letter alters set-at
    ] each
    alters ;

CONSTANT: clef-signs
    H{ { "treble" { "G" 2 } } { "bass" { "F" 4 } }
       { "alto" { "C" 3 } } { "tenor" { "C" 4 } }
       { "soprano" { "C" 1 } } { "mezzo-soprano" { "C" 2 } }
       { "baritone" { "F" 3 } } { "french" { "G" 1 } }
       { "tab" { "TAB" 5 } }
       { "percussion" { "percussion" 2 } }
       { "percussion-1" { "percussion" 2 } }
       { "none" { "none" 2 } } }

:: (clef>xml) ( clef number staves -- string )
    clef clef-signs at [
        first2 :> line :> sign
        "<clef" staves 1 > [
            " number=\"" append number number>string append
            "\"" append
        ] when ">" append
        "sign" sign (el) append
        "line" line (num-el) append "</clef>" append
    ] [ "unknown clef" throw ] if* ;

! Transpose element for one staff: written to concert.
! The octave part is split out (truncating division, so
! -14 semitones is chromatic -2 with octave-change -1,
! while -9 stays whole). A half-integer chromatic
! interval has no MusicXML spelling and throws.
:: (transpose>xml) ( interval number staves -- string )
    interval [
        interval check-transposition drop
        interval dsemi>> integer?
        [ "transposition chromatic interval is not an "
          "integer; MusicXML cannot spell it" append throw ]
        unless
        interval dsemi>> abs 12 >=
        [ interval dsemi>> 12 /i ] [ 0 ] if :> octaves
        "<transpose"
        staves 1 > [
            " number=\"" append number number>string append
            "\"" append
        ] when ">" append
        "diatonic" interval dstep>> octaves 7 * -
        (num-el) append
        "chromatic" interval dsemi>> octaves 12 * -
        (num-el) append
        octaves 0 = not [
            "octave-change" octaves (num-el) append
        ] when
        "</transpose>" append
    ] [ "" ] if ;

! --- duration type ---

CONSTANT: type-table
    { { 4 "long" } { 2 "breve" } { 1 "whole" } { 1/2 "half" }
      { 1/4 "quarter" } { 1/8 "eighth" } { 1/16 "16th" }
      { 1/32 "32nd" } { 1/64 "64th" } { 1/128 "128th" }
      { 1/256 "256th" } { 1/512 "512th" }
      { 1/1024 "1024th" } }

! (type-dots) = notated duration split as base type + dot count,
! the same standard values the LilyPond projection accepts.
:: (type-dots) ( duration -- type dots )
    type-table
    [| pair | pair second duration pair first / 2array ] map
    [ second { 1 3/2 7/4 } member? ] find nip [
        first2 :> factor :> type
        type factor { { 1 0 } { 3/2 1 } { 7/4 2 } } at
    ] [ "nonstandard duration; write it as tied notes" throw ] if* ;

: (standard-duration?) ( duration -- ? )
    [ (type-dots) 2drop t ] [ 2drop f ] recover ;

! A nonstandard duration as standard pieces, largest first
! (5/8 = 1/2 + 1/8). The exporter writes the pieces tied
! (notes) or in sequence (rests), so an imported whole-
! measure rest or a 5/8 note re-exports instead of
! throwing. Durations with no binary decomposition down
! to a 1024th still throw.
:: (split-duration) ( duration -- pieces )
    type-table keys
    [ { 7/4 3/2 1 } [ * ] with map ] map concat
    sort reverse :> values
    duration :> rest! V{ } clone :> pieces
    [ rest 0 > ] [
        values [ rest <= ] find nip [
            dup pieces push rest swap - rest!
        ] [ "nonstandard duration; write it as tied notes"
            throw ] if*
        pieces length 64 >
        [ "nonstandard duration; write it as tied notes"
          throw ] when
    ] while
    pieces >array ;

! Duration in divisions units, tuplet scale applied. Exact for
! standard values under the chosen divisions; anything else
! (septuplets) rounds to the nearest unit.
:: (units) ( duration scale -- n )
    duration 4 * divisions * scale * round >integer ;

DEFER: (events-units)

:: (event-units) ( event scale -- n )
    {
        { [ event grace-event? ] [ 0 ] }
        { [ event note-event? event chord-event? or
            event rest-event? or ]
          [ event duration>> scale (units) ] }
        { [ event tuplet-group? ]
          [ event events>> scale event scale>> * (events-units) ] }
        { [ event repeat-section? ]
          [ event body>> scale (events-units)
            event alternatives>> [ scale (events-units) ] map sum + ] }
        [ 0 ]
    } cond ;

: (events-units) ( events scale -- n )
    [ (event-units) ] curry map sum ;

! --- segmentation: voice bars -> measures with barlines ---
! A repeat-section expands into the measures its body and
! endings occupy (barline markers inside split them), carrying
! repeat/ending barline specs on the edge measures.

: (split-markers) ( events -- seqs )
    { { } } [| acc event |
        event barline-marker? [
            acc { } suffix
        ] [
            acc unclip-last event suffix suffix
        ] if
    ] reduce ;

: (plain-segment) ( events -- segment )
    f f f f f { } { } segment boa ;

:: (forward-spec) ( -- spec )
    "heavy-light" "forward" f f f barline-spec boa ;

:: (backward-spec) ( times -- spec )
    "light-heavy" "backward" times f f barline-spec boa ;

:: (ending-start-spec) ( number -- spec )
    f f f number "start" barline-spec boa ;

:: (ending-stop-spec) ( number repeat? -- spec )
    "light-heavy" repeat? "backward" f ?
    f number "stop" barline-spec boa ;

:: (add-plain-repeat) ( segs repeat -- )
    repeat body>> (split-markers) [ (plain-segment) ] map :> body
    body empty? not [
        body first clone (forward-spec) >>left 0 body set-nth
        repeat alternatives>> length :> times
        body last clone times (backward-spec) >>right
        body length 1 - body set-nth
        body segs push-all
    ] when ;

:: (add-volta-repeat) ( segs repeat -- )
    repeat body>> (split-markers) [ (plain-segment) ] map :> body
    body empty? not [
        body first clone (forward-spec) >>left 0 body set-nth
        body segs push-all
    ] when
    repeat alternatives>> [| alt j |
        alt (split-markers) [ (plain-segment) ] map :> ending!
        ending empty? [
            { } (plain-segment) 1array ending!
        ] when
        ending first clone j 1 + (ending-start-spec) >>left
        0 ending set-nth
        j 1 + repeat alternatives>> length < :> more?
        ending last clone
        j 1 + more? (ending-stop-spec) >>right
        ending length 1 - ending set-nth
        ending segs push-all
    ] each-index ;

:: (add-repeat) ( segs repeat -- )
    repeat alternatives>> [ empty? ] all?
    [ segs repeat (add-plain-repeat) ]
    [ segs repeat (add-volta-repeat) ] if ;

! One authored bar: plain runs become one measure each, a
! repeat-section becomes its own measures. An empty bar stays
! an empty measure.
:: (add-bar-events) ( segs events current saw-repeat? -- )
    events empty? [
        current empty? not saw-repeat? not or [
            current (plain-segment) segs push
        ] when
    ] [
        events first repeat-section? [
            current empty? not [
                current (plain-segment) segs push
            ] when
            segs events first (add-repeat)
            segs events rest { } t (add-bar-events)
        ] [
            segs events rest
            current events first suffix saw-repeat?
            (add-bar-events)
        ] if
    ] if ;

! The bar's key/time/clef changes ride on the first
! segment the bar produces (a repeat bar: the first body
! measure).
:: (add-bar) ( segs bar -- )
    segs length :> before
    segs bar events>> { } f (add-bar-events)
    segs length before > [
        bar bar-jump-markers :> jumps
        before segs nth clone
        bar bar-key >>key
        bar bar-time >>time
        bar bar-clef >>clef
        jumps [ jump-head-kind? ] filter >>jumps-left
        before segs set-nth
        segs length 1 - :> last-index
        last-index segs nth clone
        jumps [ jump-tail-kind? ] filter >>jumps-right
        last-index segs set-nth
    ] when ;

:: (voice>segments) ( voice -- segments )
    V{ } clone :> segs
    voice bars>> [| bar | segs bar (add-bar) ] each
    segs >array ;

! --- parts and voices ---

: (item>staves) ( item -- staves )
    dup staff-group?
    [ staves>> [ (item>staves) ] map concat ] [ 1array ] if ;

DEFER: (item-transpositions)

:: (item-transpositions) ( item inherited -- intervals )
    item transposition>> inherited effective-transposition
    :> effective
    item staff-group? [
        item staves>>
        [ effective (item-transpositions) ] map concat
    ] [ effective 1array ] if ;

! A part is a staff or a plain staff-group (one part,
! several staves): its name is the item's part name when
! declared, else "Piano" for a PianoStaff, the group kind,
! or f (rendered "Staff N" by (part-name)). An
! ensemble-group is not a part: its items become parts of
! their own, and the ensemble itself becomes a part-group
! span over them in the part-list -- engraving grouping
! separated from part identity. Group spans are
! { start end delimiter barline? name } with 0-based part
! indices, outer groups before inner ones (preorder).
DEFER: (item>parts)

:: (item>parts) ( item inherited -- parts groups )
    item ensemble-group? [
        item transposition>> inherited
        effective-transposition :> effective
        { } :> parts! { } :> groups!
        item staves>> [| sub |
            sub effective (item>parts) :> sub-groups :> sub-parts
            groups sub-groups [| group |
                group first parts length + group second
                parts length + group third group fourth
                4 group nth 5 narray
            ] map append groups!
            parts sub-parts append parts!
        ] each
        parts
        0 parts length 1 - item delimiter>> item barline?>>
        item name>> 5 narray 1array groups append
    ] [
        item staff-group? [
            item name>> dup [ ] [
                drop item kind>> "PianoStaff" = "Piano"
                item kind>> ?
            ] if
            item (item>staves)
            item inherited (item-transpositions)
            part-spec boa 1array { }
        ] [
            item name>> item 1array
            item inherited (item-transpositions)
            part-spec boa 1array { }
        ] if
    ] if ;

:: (score>part-list) ( score -- parts groups )
    { } :> parts! { } :> groups!
    score staves>> [| item |
        item f (item>parts) :> item-groups :> item-parts
        groups item-groups [| group |
            group first parts length + group second
            parts length + group third group fourth
            4 group nth 5 narray
        ] map append groups!
        parts item-parts append parts!
    ] each
    parts groups ;

: (score>parts) ( score -- parts )
    (score>part-list) drop ;

:: (part>voices) ( part -- voices )
    part staves>> [| staff staff-index |
        staff voices>> [| voice | voice staff-index 1 + 2array ] map
    ] map-index concat
    [| pair index |
        pair first pair second index 1 + pair first stem>>
        voice-spec boa
    ] map-index ;


! --- export state ---
! Per part: accidental memory (reset each measure), pending
! ties, ottava level and open hairpin per voice. Key alters
! are the accidental defaults.

:: (new-state) ( score part -- state )
    H{ } clone :> state
    H{ } clone "accidentals" state set-at
    H{ } clone "ties" state set-at
    H{ } clone "ottava" state set-at
    H{ } clone "wedge" state set-at
    H{ } clone "tempo-target" state set-at
    H{ } clone "rehearsal" state set-at
    score score-key key-fifths (key-alters) "key-alters" state set-at
    score score-key "key" state set-at
    score time>> "time" state set-at
    H{ } clone :> clefs
    part staves>> [| staff index |
        staff clef>> index 1 + clefs set-at
    ] each-index
    clefs "clefs" state set-at
    H{ } clone "staff" state set-at
    H{ } clone "measure-staff" state set-at
    part staves>> length "staves-count" state set-at
    0 "onset" state set-at
    state ;

: (state-at) ( ctx key -- value ) swap state>> at ;

:: (voice-key) ( vctx -- n ) vctx voice>> voice-num>> ;

! The staff number this voice is currently on: its home
! staff until a staff-change marker moves it (cross-staff
! voice), then the marker's target, across measures.
:: (current-staff) ( ctx vctx -- n )
    ctx "staff" (state-at) vctx (voice-key) of
    vctx voice>> staff-num>> or ;

:: (ottava-level) ( ctx vctx -- n )
    ctx "ottava" (state-at) vctx (voice-key) of 0 or ;

! --- directions: dynamics, hairpins, ottava, text, pedal ---

:: (direction>xml) ( ctx vctx placement inner -- string )
    "<direction placement=\"" placement append "\">" append
    "<direction-type>" append inner append "</direction-type>" append
    "voice" vctx voice>> voice-num>> (num-el) append
    "staff" ctx vctx (current-staff) (num-el) append
    "</direction>" append ;

CONSTANT: dynamic-kinds { "pp" "p" "mp" "mf" "f" "ff" "sfz" }

:: (direction-sound>xml) ( ctx vctx placement inner sound -- string )
    "<direction placement=\"" placement append "\">" append
    "<direction-type>" append inner append "</direction-type>" append
    "voice" vctx voice>> voice-num>> (num-el) append
    "staff" ctx vctx (current-staff) (num-el) append
    sound append "</direction>" append ;

: (bpm-text) ( bpm -- string )
    dup integer? [ number>string ] [ >float number>string ] if ;

CONSTANT: beat-units
    H{ { 1 "whole" } { 1/2 "half" } { 1/4 "quarter" }
       { 1/8 "eighth" } { 1/16 "16th" } { 1/32 "32nd" }
       { 1/64 "64th" } }

:: (metronome-direction) ( ctx vctx mark -- string )
    mark value>> first2 :> bpm :> duration
    duration beat-units at :> unit
    duration 2/3 * beat-units at :> dotted-unit
    unit dotted-unit or
    [ "metronome beat value cannot be spelled" throw ]
    unless
    "<metronome><beat-unit>"
    unit dotted-unit or append "</beat-unit>" append
    dotted-unit [ "<beat-unit-dot/>" append ] when
    "<per-minute>" append bpm (bpm-text) append
    "</per-minute></metronome>" append :> inner
    "<sound tempo=\"" mark value>> metronome-quarter-bpm
    (bpm-text) append "\"/>" append :> sound
    ctx vctx "above" inner sound (direction-sound>xml) ;

:: (tempo-words-direction) ( ctx vctx words -- string )
    ctx vctx "above" "words" words (el) (direction>xml) ;

:: (tempo-end-direction) ( ctx vctx -- string )
    ctx "tempo-target" (state-at)
    vctx (voice-key) of :> target
    f vctx (voice-key) ctx "tempo-target" (state-at) set-at
    target [
        "<sound tempo=\"" target (bpm-text) append "\"/>"
        append
    ] [ "" ] if :> sound
    ctx vctx "above" "<words/>" sound
    (direction-sound>xml) ;

:: (wedge-direction) ( ctx vctx type -- string )
    "<wedge type=\"" type append "\"/>" append :> inner
    ctx vctx "below" inner (direction>xml) ;

! A dynamic closes an open hairpin first (the model's span
! validation already treats it that way).
:: (dynamic-directions) ( ctx vctx kind -- string )
    "" :> out!
    ctx "wedge" (state-at) vctx (voice-key) of [
        ctx vctx "stop" (wedge-direction) out!
        f vctx (voice-key) ctx "wedge" (state-at) set-at
    ] when
    "<dynamics><" kind append "/></dynamics>" append :> inner
    out ctx vctx "below" inner (direction>xml) append ;

:: (ottava-direction) ( ctx vctx level -- string )
    level 0 = [
        ctx vctx "above" "<octave-shift type=\"stop\"/>"
        (direction>xml)
    ] [
        "<octave-shift type=\""
        level 0 > "up" "down" ? append
        "\" size=\"" append
        level abs 1 = "8" "15" ? append "\"/>" append :> inner
        ctx vctx level 0 > "above" "below" ? inner (direction>xml)
    ] if ;

! Process one mark for direction output, updating ottava and
! hairpin state. Non-direction marks produce "".
:: (mark-direction) ( ctx vctx mark -- string )
    mark kind>> :> kind
    {
        { [ kind dynamic-kinds member? ]
          [ ctx vctx kind (dynamic-directions) ] }
        { [ kind "cresc-start" = kind "dim-start" = or ]
          [ t vctx (voice-key) ctx "wedge" (state-at) set-at
            ctx vctx kind "cresc-start" = "crescendo" "diminuendo" ?
            (wedge-direction) ] }
        { [ kind "cresc-end" = kind "dim-end" = or ]
          [ f vctx (voice-key) ctx "wedge" (state-at) set-at
            ctx vctx "stop" (wedge-direction) ] }
        { [ kind "ottava-start" = ]
          [ mark value>> :> level
            level vctx (voice-key) ctx "ottava" (state-at) set-at
            ctx vctx level (ottava-direction) ] }
        { [ kind "ottava-end" = ]
          [ 0 vctx (voice-key) ctx "ottava" (state-at) set-at
            ctx vctx 0 (ottava-direction) ] }
        { [ kind "rehearsal" = ]
          [ mark value>> rehearsal-label [
                "rehearsal" swap (escape) (el)
            ] [
                ctx "rehearsal" (state-at)
                vctx (voice-key) of 0 or :> n
                n 1 + vctx (voice-key)
                ctx "rehearsal" (state-at) set-at
                "rehearsal" n auto-rehearsal-label (el)
            ] if* :> inner
            ctx vctx "above" inner (direction>xml) ] }
        { [ kind "text" = ]
          [ ctx vctx mark placement>> "below" = "below" "above" ?
            "words" mark value>> (escape) (el) (direction>xml) ] }
        { [ kind "metronome" = ]
          [ ctx vctx mark (metronome-direction) ] }
        { [ kind { "ritardando-start" "accelerando-start" }
            member? ]
          [ mark value>> vctx (voice-key)
            ctx "tempo-target" (state-at) set-at
            ctx vctx
            kind "ritardando-start" = "rit." "accel." ?
            (tempo-words-direction) ] }
        { [ kind { "ritardando-end" "accelerando-end" }
            member? ]
          [ ctx vctx (tempo-end-direction) ] }
        { [ kind "a-tempo" = ]
          [ ctx vctx "a tempo" (tempo-words-direction) ] }
        { [ kind { "pizzicato" "arco" } member? ]
          [ ctx vctx "above"
            "words" kind "pizzicato" = "pizz." "arco" ? (el)
            "<sound pizzicato=\""
            kind "pizzicato" = "yes" "no" ? append "\"/>" append
            (direction-sound>xml) ] }
        { [ kind "pedal-start" = kind "pedal-end" = or ]
          [ "<pedal type=\""
            kind "pedal-start" = "start" "stop" ? append "\"/>"
            append :> inner
            ctx vctx "below" inner (direction>xml) ] }
        [ "" ]
    } cond ;

! Hairpin-end directions print after the event's other
! directions: a wedge stop before a dynamic reads as the
! dynamic closing the hairpin, so an explicit end sharing
! the event with a dynamic must follow it to round-trip.
:: (directions>xml) ( ctx vctx marks -- string )
    marks [| mark |
        mark kind>> { "cresc-end" "dim-end" } member?
        ctx vctx mark (mark-direction) 2array
    ] map dup [ first not ] filter [ second ] map
    swap [ first ] filter [ second ] map append "" join ;

! --- accidentals ---
! Display when the alter differs from the bar memory (key
! signature by default), or when forced, cautionary or
! parenthesized. Memory is per staff and exact step,
! reset each measure.

:: (accidental-key) ( ctx vctx pitch -- string )
    ctx vctx (current-staff) number>string ":" append
    pitch step>> number>string append ;

:: (accidental-display?) ( ctx vctx pitch marks -- ? )
    marks "forced-accidental" has-mark?
    marks "cautionary-accidental" has-mark? or
    marks "parenthesized-accidental" has-mark? or [
        t
    ] [
        ctx "accidentals" (state-at)
        ctx vctx pitch (accidental-key) of [
            pitch pitch-alter =
            not
        ] [
            ctx "key-alters" (state-at)
            pitch pitch-letter of 0 or
            pitch pitch-alter = not
        ] if*
    ] if ;

:: (remember-accidental) ( ctx vctx pitch -- )
    pitch pitch-alter ctx vctx pitch (accidental-key)
    ctx "accidentals" (state-at) set-at ;

! Quarter-tone alters use the MusicXML accidental names;
! the <alter> element itself is decimal (0.5, -1.5).
CONSTANT: accidental-names
    H{ { -2 "flat-flat" } { -3/2 "three-quarters-flat" }
       { -1 "flat" } { -1/2 "quarter-flat" } { 0 "natural" }
       { 1/2 "quarter-sharp" } { 1 "sharp" }
       { 3/2 "three-quarters-sharp" } { 2 "double-sharp" } }

:: (accidental>xml) ( pitch marks display? -- string )
    display? [
        pitch pitch-alter accidental-names at [
            "<accidental"
            marks "cautionary-accidental" has-mark? [
                " cautionary=\"yes\"" append
            ] when
            marks "parenthesized-accidental" has-mark? [
                " parentheses=\"yes\"" append
            ] when
            ">" append swap append "</accidental>" append
        ] [ "alter outside -2..2 in half steps" throw ] if*
    ] [ "" ] if ;

! --- notations: ties, slurs, tuplets, articulations ---

:: (tie-key) ( vctx pitch -- string )
    vctx (voice-key) number>string ":" append
    pitch step>> number>string append ":" append
    pitch semi>> number>string append ;

! Returns tie-stop? and updates the pending set for tie-start.
:: (tie-flags) ( ctx vctx pitch marks -- stop? start? )
    ctx "ties" (state-at) :> ties
    vctx pitch (tie-key) :> key
    key ties key? :> stop?
    stop? [ key ties delete-at ] when
    marks "tie" has-mark? :> start?
    start? [ t key ties set-at ] when
    stop? start? ;

:: (slur>xml) ( marks -- string )
    "" :> out!
    marks "slur-start" has-mark?
    [ out "<slur type=\"start\" number=\"1\"/>" append out! ] when
    marks "slur-end" has-mark?
    [ out "<slur type=\"stop\" number=\"1\"/>" append out! ] when
    marks "phrase-slur-start" has-mark?
    [ out "<slur type=\"start\" number=\"2\"/>" append out! ] when
    marks "phrase-slur-end" has-mark?
    [ out "<slur type=\"stop\" number=\"2\"/>" append out! ] when
    out ;

:: (tuplet-notations>xml) ( tuplets -- string )
    tuplets [| info index |
        "" :> out!
        info first?>> [
            out "<tuplet type=\"start\" number=\"" append
            index 1 + number>string append "\"/>" append out!
        ] when
        info last?>> [
            out "<tuplet type=\"stop\" number=\"" append
            index 1 + number>string append "\"/>" append out!
        ] when
        out
    ] map-index concat ;

! Ornament marks: prall is MusicXML inverted-mordent.
:: (ornaments>xml) ( marks -- string )
    { { "prall" "inverted-mordent" } { "mordent" "mordent" }
      { "turn" "turn" } { "trill" "trill-mark" } }
    [ first marks swap has-mark? ] filter
    [ second "<" swap append "/>" append ] map concat :> inner
    inner empty? [ "" ] [ "ornaments" inner (el) ] if ;

:: (articulations>xml) ( marks -- string )
    { { "accent" "accent" } { "marcato" "strong-accent" }
      { "staccato" "staccato" } { "tenuto" "tenuto" }
      { "breath" "breath-mark" } }
    [ first marks swap has-mark? ] filter
    [ second "<" swap append "/>" append ] map concat :> inner
    inner empty? [ "" ] [ "articulations" inner (el) ] if ;

:: (notations>xml) ( marks tuplets stop? start? -- string )
    "" :> out!
    stop? [ out "<tied type=\"stop\"/>" append out! ] when
    start? [ out "<tied type=\"start\"/>" append out! ] when
    out marks (slur>xml) append out!
    out tuplets (tuplet-notations>xml) append out!
    out marks (ornaments>xml) append out!
    marks "fingering" find-mark :> fingering
    marks "down-bow" has-mark? :> down?
    marks "up-bow" has-mark? :> up?
    marks "notehead" find-mark [
        value>> "harmonic" =
    ] [ f ] if* :> harmonic?
    fingering down? or up? or harmonic? or [
        out "<technical>" append out!
        fingering [
            out "<fingering>" append
            fingering value>> number>string append
            "</fingering>" append out!
        ] when
        down? [ out "<down-bow/>" append out! ] when
        up? [ out "<up-bow/>" append out! ] when
        harmonic? [
            out "<harmonic><natural/></harmonic>" append out!
        ] when
        out "</technical>" append out!
    ] when
    out marks (articulations>xml) append out!
    marks "fermata" has-mark?
    [ out "<fermata/>" append out! ] when
    marks "arpeggio" has-mark?
    [ out "<arpeggiate/>" append out! ] when
    out empty? [ "" ] [ "notations" out (el) ] if ;

:: (gcd2) ( a b -- g ) b 0 = [ a ] [ b a b mod (gcd2) ] if ;

! Combined time-modification for nested tuplets, reduced.
:: (time-modification>xml) ( tuplets -- string )
    tuplets empty? [ "" ] [
        tuplets [ actual>> ] map product :> actual
        tuplets [ normal>> ] map product :> normal
        actual normal (gcd2) :> g
        "<time-modification>"
        "actual-notes" actual g /i (num-el) append
        "normal-notes" normal g /i (num-el) append
        "</time-modification>" append
    ] if ;

: (beam>xml) ( marks -- string )
    dup "beam-start" has-mark? [
        drop "<beam number=\"1\">begin</beam>"
    ] [
        "beam-end" has-mark?
        "<beam number=\"1\">end</beam>" "" ?
    ] if ;

! --- notes ---

! Displayed pitch under an ottava span: step and semi shift
! together, alter unchanged.
:: (display-pitch) ( p level -- pitch' )
    p step>> level 7 * -
    p semi>> level 12 * -
    p ratio>> pitch boa ;

:: (pitch>xml) ( pitch -- string )
    "<pitch>"
    "step" pitch pitch-letter >upper (el) append
    pitch pitch-alter 0 = not [
        "alter" pitch pitch-alter dup integer?
        [ number>string ] [ >float number>string ] if (el)
        append
    ] when
    "octave" pitch pitch-octave (num-el) append
    "</pitch>" append ;

! Lyric elements for a note's marks, in verse order.
! Invalid syllables are skipped (validate-score reports
! them); a lyric on a rest never reaches here.
:: (lyrics>xml) ( marks -- string )
    marks lyric-marks
    [ value>> valid-lyric-syllable? ] filter
    [ value>> verse>> ] sort-by
    [| mark |
        mark value>> :> syllable
        "<lyric number=\"" syllable verse>> number>string
        append "\">" append
        "syllabic" syllable syllabic>> (el) append
        "text" syllable text>> (escape) (el) append
        syllable extend>> [ "<extend/>" append ] when
        "</lyric>" append
    ] map concat ;

! One <note>. chord? adds <chord/>, grace? omits duration.
:: (note>xml) ( ctx vctx pitch duration marks display? chord? grace? -- string )
    ctx vctx pitch marks (tie-flags) :> start? :> stop?
    "<note>" :> out!
    marks "cue" has-mark? [
        out "<cue/>" append out!
    ] when
    grace? [
        out marks "grace" find-mark value>> "acciaccatura" =
        "<grace slash=\"yes\"/>" "<grace/>" ? append out!
    ] when
    out chord? "<chord/>" "" ? append out!
    out pitch (pitch>xml) append out!
    grace? not [
        out "duration" duration vctx scale>> (units)
        (num-el) append out!
    ] when
    stop? [ out "<tie type=\"stop\"/>" append out! ] when
    start? [ out "<tie type=\"start\"/>" append out! ] when
    out "voice" vctx voice>> voice-num>> (num-el) append out!
    ! A grace note's type is display only (no duration
    ! element); a nonstandard grace duration falls back
    ! to a quarter type instead of throwing.
    grace? [
        [ duration (type-dots) ] [ drop "quarter" 0 ] recover
    ] [ duration (type-dots) ] if :> dots :> type
    out "type" type (el) append out!
    out dots "<dot/>" <repetition> concat append out!
    out pitch marks display? (accidental>xml) append out!
    out vctx tuplets>> (time-modification>xml) append out!
    vctx voice>> stem>> :> stem
    stem [ out "stem" stem (el) append out! ] when
    marks "notehead" find-mark [
        value>> :> head-kind
        head-kind valid-notehead? [
            out "notehead"
            head-kind "harmonic" = "diamond" head-kind ?
            (el) append out!
        ] when
    ] when*
    out "staff" ctx vctx (current-staff) (num-el) append out!
    out marks (beam>xml) append out!
    out marks vctx tuplets>> stop? start?
    (notations>xml) append out!
    out marks (lyrics>xml) append out!
    out "</note>" append ;

:: (rest>xml) ( ctx vctx event -- string )
    "<note" event spacer-event?
    [ " print-object=\"no\"" append ] when ">" append :> out!
    out "<rest/>" append out!
    out "duration" event duration>> vctx scale>> (units)
    (num-el) append out!
    out "voice" vctx voice>> voice-num>> (num-el) append out!
    event duration>> (type-dots) :> dots :> type
    out "type" type (el) append out!
    out dots "<dot/>" <repetition> concat append out!
    out "staff" ctx vctx (current-staff) (num-el) append out!
    out event marks>> { } f f (notations>xml) append out!
    out "</note>" append ;

DEFER: (event>xml)
DEFER: (event>xml*)
DEFER: (events>xml)
DEFER: (jump-direction>xml)

! A mid-bar clef change: an attributes element at this
! position, numbered for the staff the voice is on. It
! always prints (the marker is explicit), and moves the
! clef state so a later bar-head change back prints.
:: (clef-marker>xml) ( ctx vctx event -- string )
    ctx vctx (current-staff) :> staff
    event clef>> staff ctx "clefs" (state-at) set-at
    "<attributes>" event clef>> staff
    ctx "staves-count" (state-at) (clef>xml) append
    "</attributes>" append ;

! A staff change moves the voice within its part; the
! target is a 0-based index into the part's staves.
:: (staff-marker>xml) ( ctx vctx event -- string )
    event staff>> dup integer?
    [ dup 0 >= swap ctx "staves-count" (state-at) < and ]
    [ drop f ] if
    [ "staff-change target outside its staff group" throw ]
    unless
    event staff>> 1 + vctx (voice-key)
    ctx "staff" (state-at) set-at "" ;

:: (note-event>xml) ( ctx vctx event -- string )
    ctx vctx event marks>> (directions>xml) :> directions
    ctx vctx (ottava-level) :> level
    event pitch>> :> pitch
    ctx vctx pitch event marks>> (accidental-display?) :> display?
    ctx vctx pitch (remember-accidental)
    directions ctx vctx pitch level (display-pitch)
    event duration>> event marks>> display? f
    event grace-event? (note>xml) append ;

! One unpitched percussion <note>: display step/octave
! from the head's staff position, the instrument
! reference, and the table's default notehead unless
! the head marks another. Roll is a tremolo notation.
:: (percussion-note>xml)
    ( ctx vctx head duration marks chord? -- string )
    head percussion-head-position :> step
    "<note>" :> out!
    out chord? "<chord/>" "" ? append out!
    out "<unpitched>" append out!
    out "display-step"
    step 7 floored-mod { "C" "D" "E" "F" "G" "A" "B" } nth
    (el) append out!
    out "display-octave" step 7 /i (num-el) append out!
    out "</unpitched>" append out!
    out "duration" duration vctx scale>> (units)
    (num-el) append out!
    out "<instrument id=\"" append
    head instrument>> append "\"/>" append out!
    out "voice" vctx voice>> voice-num>> (num-el)
    append out!
    duration (type-dots) :> dots :> type
    out "type" type (el) append out!
    out dots "<dot/>" <repetition> concat append out!
    marks "notehead" find-mark
    [ value>> ] [ head instrument>>
      percussion-default-notehead ] if*
    :> head-kind
    out head-kind "normal" = [ "" ]
    [ "notehead" head-kind (el) ] if append out!
    out "staff" ctx vctx (current-staff) (num-el)
    append out!
    out marks (beam>xml) append out!
    out marks "roll" has-mark? [
        "<notations><ornaments>"
        "<tremolo type=\"single\">3</tremolo>" append
        "</ornaments></notations>" append
    ] [ "" ] if append out!
    out "</note>" append ;

:: (chord-event>xml) ( ctx vctx event -- string )
    ctx vctx event marks>> (directions>xml) :> directions
    ctx vctx (ottava-level) :> level
    event heads>> [| head |
        head percussion-head? [ f ] [
            ctx vctx head pitch>> head marks>>
            (accidental-display?)
        ] if
    ] map :> displays
    event heads>> [| head |
        head percussion-head? [
            ctx vctx head pitch>> (remember-accidental)
        ] unless
    ] each
    directions event heads>> displays zip
    [| pair index |
        pair first :> head pair second :> display?
        head percussion-head? [
            ctx vctx head event duration>>
            head marks>>
            index 0 = [ event marks>> ]
            [ event marks>> [ lyric-mark? not ] filter ] if
            append index 0 > (percussion-note>xml)
        ] [
        ctx vctx head pitch>> level (display-pitch)
        event duration>>
        ! Event marks duplicate onto every head (the
        ! importer moves common marks back), except lyric
        ! syllables, which ride on the first head only.
        head marks>>
        index 0 = [ event marks>> ]
        [ event marks>> [ lyric-mark? not ] filter ] if
        append
        display? index 0 > f (note>xml)
        ] if
    ] map-index concat append ;

:: (tuplet>xml) ( ctx vctx event -- string )
    event scale>> :> scale
    scale denominator scale numerator
    f f tuplet-info boa :> info
    vctx voice>> vctx scale>> scale *
    vctx tuplets>> info suffix event-ctx boa :> inner
    event events>> [| sub index |
        info clone
        index 0 = >>first?
        index event events>> length 1 - = >>last?
        vctx tuplets>> length inner tuplets>> set-nth
        ctx inner sub (event>xml)
    ] map-index concat ;

! A repeat-section reaching event emission is nested inside a
! segment (top-level repeats became barlines); write body and
! endings in sequence, barlines lost.
:: (repeat-event>xml) ( ctx vctx event -- string )
    ctx vctx event body>> (events>xml)
    event alternatives>> [| alt | ctx vctx alt (events>xml) ] map
    concat append ;


! Marks that belong on the last piece of a split event;
! everything else (dynamics, articulations, lyrics, span
! starts) rides on the first piece.
CONSTANT: split-end-kinds
    { "tie" "slur-end" "phrase-slur-end" "hairpin-end"
      "ottava-end" "pedal-end" "beam-end" }

:: (split-marks) ( marks index count -- marks' )
    index 0 = [
        marks [ kind>> split-end-kinds member? not ] filter
    ] [
        index count 1 - = [
            marks [ kind>> split-end-kinds member? ] filter
        ] [ { } ] if
    ] if
    index count 1 - < [
        "tie" <mark> suffix
    ] when ;

:: (split-event) ( event -- events )
    event duration>> (split-duration) :> pieces
    pieces [| piece index |
        event clone piece >>duration
        event rest-event? [
            event spacer-event?
            [ "spacer" <mark> 1array ] [ { } ] if
            index 0 = [ event marks>> append ] when
            >>marks
        ] [
            event marks>> index pieces length (split-marks)
            >>marks
            event chord-event? [
                event heads>> [| head |
                    head clone
                    head marks>> index pieces length
                    (split-marks) >>marks
                ] map >>heads
            ] when
        ] if
    ] map-index ;

:: (event>xml) ( ctx vctx event -- string )
    event note-event? event chord-event? or
    event rest-event? or [
        event grace-event? not
        event duration>> (standard-duration?) not and [
            event (split-event)
            [| piece | ctx vctx piece (event>xml) ] map concat
        ] [
            ctx vctx event (event>xml*)
        ] if
    ] [
        ctx vctx event (event>xml*)
    ] if ;

: (event>xml*) ( ctx vctx event -- string )
    {
        { [ dup note-event? ] [ (note-event>xml) ] }
        { [ dup chord-event? ] [ (chord-event>xml) ] }
        { [ dup rest-event? ]
          [ [ marks>> (directions>xml) ] [ (rest>xml) ]
            3bi append ] }
        { [ dup tuplet-group? ] [ (tuplet>xml) ] }
        { [ dup repeat-section? ] [ (repeat-event>xml) ] }
        { [ dup clef-change-marker? ]
          [ (clef-marker>xml) ] }
        { [ dup staff-change-marker? ]
          [ (staff-marker>xml) ] }
        { [ dup jump-marker? ]
          [ nip nip kind>> (jump-direction>xml) ] }
        [ 3drop "" ]
    } cond ;

:: (events>xml) ( ctx vctx events -- string )
    events [| event | ctx vctx event (event>xml) ] map concat ;

! --- measures and parts ---

! One jump sign as a direction with its playback sound.
! The token values name the jump: segno pairs with
! dalsegno, coda with tocoda.
: (jump-direction>xml) ( kind -- string )
    {
        { "segno"
          "<direction placement=\"above\"><direction-type><segno/></direction-type><sound segno=\"segno\"/></direction>" }
        { "coda"
          "<direction placement=\"above\"><direction-type><coda/></direction-type><sound coda=\"coda\"/></direction>" }
        { "fine"
          "<direction placement=\"above\"><direction-type><words>Fine</words></direction-type><sound fine=\"fine\"/></direction>" }
        { "to-coda"
          "<direction placement=\"above\"><direction-type><words>To Coda</words></direction-type><sound tocoda=\"coda\"/></direction>" }
        { "dc-al-fine"
          "<direction placement=\"above\"><direction-type><words>D.C. al Fine</words></direction-type><sound dacapo=\"yes\"/></direction>" }
        { "dc-al-coda"
          "<direction placement=\"above\"><direction-type><words>D.C. al Coda</words></direction-type><sound dacapo=\"yes\"/></direction>" }
        { "ds-al-fine"
          "<direction placement=\"above\"><direction-type><words>D.S. al Fine</words></direction-type><sound dalsegno=\"segno\"/></direction>" }
        { "ds-al-coda"
          "<direction placement=\"above\"><direction-type><words>D.S. al Coda</words></direction-type><sound dalsegno=\"segno\"/></direction>" }
    } at "" or ;

! Jump signs at one measure edge, merged across the
! part's voices, in canonical order, once each.
:: (measure-jumps>xml) ( segments quot -- string )
    segments [ quot call( segment -- kinds ) ] map concat
    :> declared
    jump-kinds [ declared member? ] filter
    [ (jump-direction>xml) ] map concat ;

:: (barline>xml) ( spec location -- string )
    spec [
        "<barline location=\"" location append "\">" append
        spec style>> [ "bar-style" swap (el) append ] when*
        spec ending-number>> [
            "<ending number=\"" append
            spec ending-number>> number>string append
            "\" type=\"" append spec ending-type>> append
            "\"/>" append
        ] when
        spec repeat-direction>> [
            "<repeat direction=\"" append
            spec repeat-direction>> append "\"" append
            spec repeat-times>> :> times
            times [ times 2 = not ] [ f ] if [
                " times=\"" append
                times number>string append "\"" append
            ] when
            "/>" append
        ] when
        "</barline>" append
    ] [ "" ] if ;

! Initial-measure attributes: divisions, key, time, clef
! per staff, in MusicXML schema order. key/time/clefs are
! the effective values (a change at bar 0 already folded).
:: (attributes>xml) ( part key time clefs -- string )
    "<attributes>"
    "divisions" divisions (num-el) append
    key (key>xml) append
    time [ (time>xml) append ] when*
    part staves>> length 1 > [
        "staves" part staves>> length (num-el) append
    ] when
    clefs [| clef index |
        clef index 1 + part staves>> length (clef>xml)
    ] map-index concat append
    part transpositions>> [| interval index |
        interval index 1 + part staves>> length
        (transpose>xml)
    ] map-index concat append
    "</attributes>" append ;

! Backup length for a measure: the longest voice segment,
! or the meter in force when every segment is empty.
:: (measure-units) ( segments time -- n )
    segments [ events>> 1 (events-units) ] map
    dup empty? [ drop 0 ] [ supremum ] if :> longest
    longest 0 > [ longest ] [
        time [
            first2 / 4 * divisions * >integer
        ] [ divisions 4 * ] if*
    ] if ;

:: (voice-measure>xml) ( ctx vspec segment measure-units -- string )
    vspec 1 { } event-ctx boa :> vctx
    ctx vctx segment events>> (events>xml) :> body
    segment events>> 1 (events-units) :> used
    body measure-units used - dup 0 > [
        "<forward>" swap
        "duration" swap (num-el) append
        "voice" vspec voice-num>> (num-el) append
        "staff" ctx vctx (current-staff) (num-el) append
        "</forward>" append append
    ] [ drop ] if ;

! A part-wide change at this measure (key or meter), from
! any voice's segment. Voices of a part must agree.
:: (measure-attribute) ( segments quot eq message -- value/f )
    segments [ quot call( segment -- value ) ] map sift :> values
    values empty? [ f ] [
        values [ values first swap eq call( a b -- ? ) ] all?
        [ message throw ] unless
        values first
    ] if ;

: (measure-key) ( segments -- key/f )
    [ key>> ] [ key=? ] "conflicting key changes in part"
    (measure-attribute) ;

: (measure-time) ( segments -- time/f )
    [ time>> ] [ = ] "conflicting time changes in part"
    (measure-attribute) ;

! Clef changes declared at this measure, by staff number:
! the staff the declaring voice is on at the measure
! head (a crossed voice declares for its current staff).
! Voices of one staff must agree; staves may differ.
:: (measure-clefs) ( ctx voices segments -- assoc )
    H{ } clone :> clefs
    voices segments zip [| pair |
        pair second clef>> :> clef
        clef [
            ctx "measure-staff" (state-at)
            pair first voice-num>> of
            pair first staff-num>> or :> staff
            staff clefs at :> existing
            existing [
                existing clef =
                [ "conflicting clef changes in part" throw ]
                unless
            ] [ clef staff clefs set-at ] if
        ] when
    ] each
    clefs ;

:: (effective-clefs) ( part declared -- clefs )
    part staves>> [| staff index |
        index 1 + declared at [ ] [ staff clef>> ] if*
    ] map-index ;

:: (record-key) ( ctx key -- )
    key key-fifths (key-alters) "key-alters" ctx state>> set-at
    key "key" ctx state>> set-at ;

! Attributes for one measure, updating export state. Bar 0
! emits the full initial attributes with any bar-0 change
! folded in; later bars emit one attributes element
! carrying just the key/time/clef changes that differ
! from the state in force, or nothing.
:: (measure-attributes>xml) ( ctx part voices segments index -- string )
    segments (measure-key) :> new-key
    ! Meter is score-wide: a change declared in another
    ! part reaches this measure by onset (see
    ! (score-time-changes)), even if no segment here
    ! declares it.
    segments (measure-time)
    ctx "onset" (state-at) ctx time-changes>> at or
    :> new-time
    ctx voices segments (measure-clefs) :> declared
    index 0 = [
        new-key ctx score>> score-key or :> key
        new-time ctx score>> time>> or :> time
        part declared (effective-clefs) :> clefs
        ctx key (record-key)
        time "time" ctx state>> set-at
        clefs [| clef i |
            clef i 1 + ctx "clefs" (state-at) set-at
        ] each-index
        part key time clefs (attributes>xml)
    ] [
        "" :> inner!
        new-key [
            new-key ctx "key" (state-at) key=? not [
                inner new-key (key>xml) append inner!
                ctx new-key (record-key)
            ] when
        ] when
        new-time [
            new-time ctx "time" (state-at) = not [
                inner new-time (time>xml) append inner!
                new-time "time" ctx state>> set-at
            ] when
        ] when
        part staves>> length <iota> [| i |
            i 1 + :> staff
            staff declared at :> clef
            clef [
                staff ctx "clefs" (state-at) at clef = not [
                    inner clef staff part staves>> length
                    (clef>xml) append inner!
                    clef staff ctx "clefs" (state-at) set-at
                ] when
            ] when
        ] each
        inner empty? [ "" ] [
            "<attributes>" inner append "</attributes>" append
        ] if
    ] if ;

DEFER: (last-staff-marker)

:: (last-staff-marker) ( events -- staff/f )
    f :> found!
    events [| event |
        {
            { [ event staff-change-marker? ]
              [ event staff>> found! ] }
            { [ event tuplet-group? ]
              [ event events>> (last-staff-marker)
                [ found! ] when* ] }
            { [ event repeat-section? ]
              [ event body>> (last-staff-marker)
                [ found! ] when*
                event alternatives>> [| alt |
                    alt (last-staff-marker) [ found! ] when*
                ] each ] }
            [ ]
        } cond
    ] each found ;

:: (measure>xml) ( ctx part voices segment-seqs index -- string )
    segment-seqs [ index swap ?nth ] map
    [ { } f f f f f { } { } segment boa or ] map
    :> segments
    segments (measure-time)
    ctx "onset" (state-at) ctx time-changes>> at or
    ctx "time" (state-at) or :> time
    segments time (measure-units) :> units
    H{ } clone "accidentals" ctx state>> set-at
    "<measure number=\"" :> out!
    index 0 = ctx score>> partial>> and [
        out "0\" implicit=\"yes\">" append out!
    ] [
        out index ctx score>> partial>> [ 0 ] [ 1 ] if +
        number>string append "\">" append out!
    ] if
    out ctx part voices segments index
    (measure-attributes>xml) append out!
    segments [ left>> ] map sift ?first [
        out swap "left" (barline>xml) append out!
    ] when*
    out segments [ jumps-left>> ] (measure-jumps>xml)
    append out!
    voices segments zip [| pair vindex |
        vindex 0 > [
            out "<backup>" append
            "duration" units (num-el) append
            "</backup>" append out!
        ] when
        out ctx pair first pair second units
        (voice-measure>xml) append out!
    ] each-index
    out segments [ jumps-right>> ] (measure-jumps>xml)
    append out!
    segments [ right>> ] map sift ?first [
        out swap "right" (barline>xml) append out!
    ] [
        index segment-seqs [ length ] map supremum 1 - = [
            out "light-heavy" f f f f barline-spec boa
            "right" (barline>xml) append out!
        ] when
    ] if*
    voices segments zip [| pair |
        pair second events>> (last-staff-marker) [
            1 + pair first voice-num>>
            ctx "measure-staff" (state-at) set-at
        ] when*
    ] each
    ctx "onset" (state-at) units divisions / +
    "onset" ctx state>> set-at
    out "</measure>" append ;

:: (part>xml) ( ctx part index -- string )
    part (part>voices) :> voices
    voices [ voice>> (voice>segments) ] map :> segment-seqs
    segment-seqs [ length ] map supremum 1 max :> measures
    "<part id=\"P" index 1 + number>string append "\">" append
    measures <iota> [| m |
        ctx part voices segment-seqs m (measure>xml)
    ] map concat append "</part>" append ;

:: (part-name) ( part index -- string )
    part name>> [ ] [ "Staff " index 1 + number>string append ] if* ;

DEFER: (events-instruments)

: (event-instruments) ( event -- names )
    {
        { [ dup chord-event? ]
          [ event-percussion-heads [ instrument>> ] map ] }
        { [ dup tuplet-group? ]
          [ events>> (events-instruments) ] }
        { [ dup repeat-section? ]
          [ [ body>> (events-instruments) ]
            [ alternatives>> [ (events-instruments) ] map
              concat ] bi append ] }
        [ drop { } ]
    } cond ;

: (events-instruments) ( events -- names )
    [ (event-instruments) ] map concat ;

! Percussion instruments used in a part, first-use order.
:: (part-instruments) ( part -- names )
    part staves>> [| staff |
        staff voices>> [ bars>> [ events>>
            (events-instruments) ] map concat ] map concat
    ] map concat :> all
    { } :> kept!
    all [| name |
        name kept member? [ kept name suffix kept! ]
        unless
    ] each kept ;

:: (score-instrument>xml) ( name -- string )
    "<score-instrument id=\"" name append "\">"
    append "instrument-name" name (escape) (el) append
    "</score-instrument>" append
    "<midi-instrument id=\"" append name append "\">"
    append "midi-channel" 10 (num-el) append
    name percussion-gm-note [
        "midi-unpitched" swap (num-el) append
    ] when*
    "</midi-instrument>" append ;

:: (score-part>xml) ( part index -- string )
    "<score-part id=\"P" index 1 + number>string append "\">"
    append "part-name" part index (part-name) (escape) (el)
    append
    part (part-instruments)
    [ (score-instrument>xml) ] map concat append
    "</score-part>\n" append ;

! An ensemble group as part-group start/stop around its
! parts: group-symbol from the delimiter (none when f),
! group-barline from barline?, group-name when named. The
! number is the group's preorder index, so nested groups
! sharing a boundary start outer-first and stop
! inner-first.
:: (part-group-start>xml) ( group number -- string )
    "<part-group type=\"start\" number=\""
    number 1 + number>string append "\">" append
    4 group nth [
        "group-name" swap (escape) (el) append
    ] when*
    "group-symbol" group third "none" or (el) append
    "group-barline" group fourth "yes" "no" ? (el) append
    "</part-group>\n" append ;

:: (part-group-stop>xml) ( number -- string )
    "<part-group type=\"stop\" number=\""
    number 1 + number>string append "\"/>\n" append ;

:: (part-list>xml) ( parts groups -- string )
    parts parts length <iota> zip [| pair |
        pair first pair second :> index :> part
        groups groups length <iota> zip
        [ first first index = ] filter
        [ first2 (part-group-start>xml) ] map concat
        part index (score-part>xml) append
        groups groups length <iota> zip reverse
        [ first second index = ] filter
        [ second (part-group-stop>xml) ] map concat append
    ] map concat ;

! Meter changes from every voice as onset-beats -> meter,
! deduplicated by onset; conflicting declarations at one
! onset are an error. Onsets use expanded duration
! (repeats play every alternative), matching the measure
! onsets a part accumulates, so a change declared in one
! part is written into every part at the right measure.
DEFER: (expanded-duration)

:: (expanded-duration) ( event -- duration )
    {
        { [ event grace-event? ] [ 0 ] }
        { [ event tuplet-group? ]
          [ event events>> [ (expanded-duration) ] map sum
            event scale>> * ] }
        { [ event repeat-section? ]
          [ event body>> [ (expanded-duration) ] map sum :> body
            event alternatives>>
            [ [ (expanded-duration) ] map sum body + ] map sum ] }
        { [ event note-event? event chord-event? or
            event rest-event? or ]
          [ event duration>> ] }
        [ 0 ]
    } cond ;

:: (score-time-changes) ( score -- assoc )
    H{ } clone :> table
    ! The onset of a bar index is the largest cumulative
    ! duration any voice reaches before it: a sparse voice
    ! (empty bars where it does not play) must not move a
    ! meter change to its own shorter cumulative onset.
    score score-voices [| voice |
        0 :> onset!
        voice bars>> [| bar |
            onset
            onset bar events>> [ (expanded-duration) ] map
            sum 4 * + onset!
        ] map
    ] map :> cumulatives
    cumulatives [ length ] map supremum <iota> [| i |
        cumulatives [ i swap ?nth ] map sift
        dup empty? [ drop 0 ] [ supremum ] if
    ] map :> onsets
    score score-voices [| voice |
        voice bars>> [| bar i |
            bar bar-time :> time
            time [
                i onsets nth :> onset
                onset table at :> existing
                existing [
                    existing time =
                    [ "conflicting time changes in score" throw ]
                    unless
                ] [ time onset table set-at ] if
            ] when
        ] each-index
    ] each
    table ;

:: (part-entry>xml) ( score time-changes pair -- string )
    score pair first score swap (new-state) time-changes
    export-ctx boa
    pair first pair second (part>xml) "\n" append ;

! Score header: title is both work-title and
! movement-title, opus is work-number (the MusicXML opus
! element is a link, not text), composer is an
! identification creator. Paper is raw LilyPond and has no
! MusicXML counterpart here. All unset: byte-identical to
! a headerless score.
:: (work>xml) ( score -- string )
    score opus>> score title>> or [
        "<work>"
        score opus>> [
            "work-number" score opus>> (escape) (el) append
        ] when
        score title>> [
            "work-title" score title>> (escape) (el) append
        ] when
        "</work>\n" append
    ] [ "" ] if ;

:: (movement-title>xml) ( score -- string )
    score title>> [
        "movement-title" score title>> (escape) (el)
        "\n" append
    ] [ "" ] if ;

:: (identification>xml) ( score -- string )
    "<identification>"
    score composer>> [
        "<creator type=\"composer\">" append
        score composer>> (escape) append "</creator>" append
    ] when
    "<encoding><software>Factor Music Words</software>" append
    "</encoding></identification>\n" append ;

PRIVATE>

! >musicxml renders a score as score-partwise MusicXML 4.0.
! A plain staff group becomes one part with several staves,
! an ensemble group part-group elements around separate
! parts; voices are written with backup between them. See
! the file header for spacer, ottava and repeat conventions.
:: >musicxml ( score -- string )
    score (score-time-changes) :> time-changes
    score (score>part-list) :> groups :> parts
    parts parts length <iota> zip :> indexed
    "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
    "<!DOCTYPE score-partwise PUBLIC " append
    "\"-//Recordare//DTD MusicXML 4.0 Partwise//EN\" " append
    "\"http://www.musicxml.org/dtds/partwise.dtd\">\n" append
    "<score-partwise version=\"4.0\">\n" append
    score (work>xml) append
    score (movement-title>xml) append
    score (identification>xml) append
    "<part-list>\n" append
    parts groups (part-list>xml) append
    "</part-list>\n" append
    indexed [ score time-changes rot (part-entry>xml) ]
    map concat append
    "</score-partwise>\n" append ;
