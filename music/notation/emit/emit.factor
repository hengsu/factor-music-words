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
! score>factor-program/factored additionally extracts
! repeated event subsequences -- within and across voices,
! event-aligned, barlines included -- into named phrase-N
! definitions the voices splice in with %, greedily by
! estimated byte savings. A repetition that returns
! transposed shares a parameterized definition instead:
! strict variants take an interval parameter, diatonic
! variants (same alters at another scale degree, the
! shape of imitative counterpoint) a dstep parameter.
! Plain emission is unchanged.
!
! Style: comma collection, one bar per line, duration
! inheritance (a duration equal to the inherited one is
! omitted, exactly as normalization would re-derive it),
! pitch words including quarter-tone words, modifier words
! for marks, chord/tuplet/repeat words, barline, and
! key/time/clef changes and jump signs at their bars,
! a staff or staff-group transposition as an interval
! triple plus transposing after its constructor,
! mid-bar clef changes and staff changes at their
! positions. A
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
       sequences sequences.generalizations strings vectors ;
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
       { "pizzicato" "pizzicato" } { "arco" "arco" }
       { "cue" "cue" }
       { "down-bow" "down-bow" } { "up-bow" "up-bow" }
       { "con-sordino" "con-sordino" }
       { "senza-sordino" "senza-sordino" }
       { "breath" "breath" }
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
       { "parenthesized-accidental"
         "parenthesized-accidental" }
       { "pp" "pp" } { "p" "piano" } { "mp" "mp" }
       { "mf" "mf" } { "f" "forte" } { "ff" "ff" }
       { "sfz" "sfz" }
       { "ritardando-end" "ritardando-end" }
       { "accelerando-end" "accelerando-end" }
       { "a-tempo" "a-tempo" }
       { "roll" "drum-roll" } { "flam" "flam" }
       { "drag" "drag" } }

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
        { [ kind "instrument" = ]
          [ mark value>> "timpani" =
            [ "timpani" ]
            [ "instrument mark cannot be emitted" throw ] if ] }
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
        { [ kind "rehearsal" = ]
          [ mark placement>>
            [ "rehearsal placement cannot be emitted" throw ]
            when
            mark value>> dup valid-rehearsal-value?
            [ "rehearsal value cannot be emitted" throw ]
            unless
            [ (literal) " rehearsal-mark" append ]
            [ "rehearsal" ] if* ] }
        { [ kind "notehead" = ]
          [ mark placement>>
            [ "notehead placement cannot be emitted" throw ]
            when
            mark value>> valid-notehead?
            [ "notehead value cannot be emitted" throw ]
            unless
            mark value>> (literal) " notehead" append ] }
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
        { [ kind "lyric" = ]
          [ mark placement>>
            [ "lyric placement cannot be emitted" throw ] when
            mark value>> valid-lyric-syllable?
            [ "lyric value is not a valid syllable; cannot emit"
              throw ] unless
            mark value>> :> syllable
            syllable verse>> 1 = [
                syllable lyric-syllable>text (literal)
                " lyric" append
            ] [
                syllable verse>> number>string " " append
                syllable lyric-syllable>text (literal) append
                " lyric-verse" append
            ] if ] }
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
        { [ kind "metronome" = ]
          [ mark placement>>
            [ "metronome placement cannot be emitted" throw ]
            when
            mark value>> valid-metronome-value?
            [ "metronome value cannot be emitted" throw ]
            unless
            mark value>> first2 :> bpm :> duration
            duration (literal) " " append
            bpm (literal) append " metronome" append ] }
        { [ kind { "ritardando-start" "accelerando-start" }
            member? ]
          [ mark placement>>
            [ "tempo span placement cannot be emitted" throw ]
            when
            mark value>> [
                (literal) " " append kind append
            ] [
                kind "ritardando-start" =
                "ritardando" "accelerando" ?
            ] if* ] }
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
    ! A lyric on a head would move to the chord event on
    ! re-authoring (chord collects head lyrics), so it has
    ! no exact form here.
    head marks>> lyric-marks empty?
    [ "lyric on a chord head cannot be emitted exactly"
      throw ] unless
    head percussion-head? [
        head instrument>> dup percussion-instrument?
        [ "unknown percussion instrument cannot be emitted"
          throw ] unless
        head position>> [
            " " append head position>> number>string append
            " staff-position" append
        ] when
    ] [
        head pitch>> (pitch>factor)
    ] if
    head marks>> (marks>factor) append ;

:: (chord>factor) ( event indent -- string )
    event heads>> [ (head>factor) ] map :> heads
    heads empty? [ "[ ] cmn-raw chord" ] [
        "[ " heads " , " join append " , ] cmn-raw chord" append
    ] if
    event duration>> (duration-token) append
    event marks>> (marks>factor) append ;

:: (rest>factor) ( event -- string )
    event marks>> lyric-marks empty?
    [ "lyric on a rest cannot be emitted exactly" throw ]
    unless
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

:: (staff-change>factor) ( staff -- string )
    staff check-staff-index drop
    staff number>string " staff-change" append ;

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
        { [ event staff-change-marker? ]
          [ event staff>> (staff-change>factor) ] }
        { [ event jump-marker? ]
          [ event kind>> (jump>factor) ] }
        { [ event pitch? ]
          [ event (pitch>factor) ] }
        [ "event of unknown type cannot be emitted" throw ]
    } cond ;

! --- factored emission: shared definitions ---
! A voice stream is the flat item sequence plain emission
! writes inside [ ... ] voice: head markers, events, tail
! jump signs, barline markers between bars. Factored
! emission finds repeated subsequences of these items --
! within and across voices, event-aligned, barlines and
! markers included -- and extracts each into a named
! definition
!
!     : phrase-1 ( -- seq ) [ ... , ] cmn ;
!
! whose call sites splice the normalized events back into
! the comma collection with % (make's splice): the stream
! the voice quotation collects is item-for-item the plain
! stream, so normalization and bar folding see exactly
! what plain emission would have written. The definition
! body is context-independent: cmn normalizes it from the
! initial quarter, and the body is emitted under that same
! initial inherited duration, so every omitted duration
! inside means what it meant in the original stream; the
! first duration-bearing item is explicit unless it is a
! quarter. After a call, the inherited duration is the
! body's last top-level duration-bearing item's duration
! (nested groups are scoped and do not leak), exactly as
! after the written-out subsequence. Definitions are
! called inside the score word's tonic/tuning context, so
! pitch words in a body resolve as they do inline.
!
! Item equality is canonical-text equality: the item
! emitted with no inherited duration (every duration
! explicit) at indent 0. That is structural -- pitch step,
! semi and ratio, duration, chord heads, tuplet scale and
! label, repeat body and alternatives, every mark -- up
! to the normalizations plain emission already makes
! (a text mark with placement f is text-above either way).
!
! A subsequence may also repeat transposed, and then the
! definition takes a parameter:
!
!     : phrase-1 ( interval -- seq )
!         [ ... , ] cmn swap transpose-events ;
!     : phrase-2 ( dstep -- seq )
!         [ ... , ] cmn swap diatonic-transpose-events ;
!
! with call sites "fifth-interval phrase-1 %" and
! "4 phrase-2 %". Strict equivalence: every pitch shifted
! by one constant interval (dstep, dsemi and ratio
! together). Diatonic equivalence: every pitch shifted by
! one constant number of diatonic steps with its alter
! and its deviation from the tuning table unchanged --
! how a motive returns in imitative counterpoint, where
! strict transposition would leave the key (Bach's
! Invention No. 1 motive occurs 14 times diatonically,
! 8 strictly). Both are exact: transpose-events and
! diatonic-transpose-events (music.notation.forms)
! rebuild the occurrence pitch for pitch, because the
! equivalence fixes everything the transposition does
! not move. The body is the first occurrence written
! out; each call passes its offset from that occurrence
! (a named interval word when one matches, else an
! interval literal; a plain integer for dstep). Exact
! repetitions still get parameterless definitions when
! those save more; the greedy search scores all three
! kinds together, parameter and call overhead included.
!
! Pattern matching for transposed variants uses a shape
! text per item: the item's structure, durations and
! marks with each pitch replaced by its position
! relative to the item's first pitch (strict: the
! interval from it; diatonic: step difference, alter and
! table deviation), plus a link per pitched item, the
! interval (or step difference) from the previous pitched
! item's first pitch. Two subsequences are equivalent
! when their shape texts agree item for item and their
! links agree except at the first pitched item, whose
! link points outside the subsequence and whose offset
! becomes the call parameter. The rolling hash runs on
! shape and link together with that first link's
! contribution subtracted back out; occurrences are
! verified item for item before extraction, as with
! exact matching. A parameterized subsequence consists
! of plain items only -- no call items, no key-change
! markers (whose tonic would have to transpose with the
! pattern), and no float ratios (transposition arithmetic
! must stay exact) -- and a diatonic pattern needs every
! spelling inside the tuning table, so its deviation is
! defined. Exact definitions may still wrap parameterized
! calls, and parameterized bodies are plain items, so
! nesting works in that direction.
!
! The search is greedy by estimated byte savings. Each
! round, every distinct subsequence of a candidate length
! (2..128 items, a fixed ladder) occurring at least twice
! across all voice streams is scored: occurrences minus
! one times the subsequence's emitted length, minus the
! call sites, minus the definition overhead. Lengths are
! estimates from canonical text; the best candidate above
! a small threshold is extracted and the search repeats
! on the shortened streams, so later definitions may call
! earlier ones (nesting) and a long repetition can be
! built up from extracted pieces. Each extraction strictly
! shrinks the total item count, so this terminates; a cap
! of 128 definitions bounds pathological scores. Ties
! break deterministically (savings, then longer, then
! earliest occurrence), so factored emission is
! deterministic and idempotent like plain emission.
! Subsequence matching runs on integer item ids with a
! rolling hash; candidate occurrences are verified
! against the item sequence before extraction, so a hash
! collision cannot merge different subsequences.
!
! A voice with a tail jump sign alone in a later bar
! (the jump-marker-at case) and a voice with no bars are
! not factorized; they emit plain, while other voices
! still factor. If nothing pays, or the factored program
! would not be shorter, the plain program is returned.

! first-pitch is the item's first pitch in traversal
! order (f for rests, markers and call items);
! strict-text and diatonic-text are its shape texts for
! transposed matching (f when the item cannot join a
! parameterized subsequence); rational? says every pitch
! ratio is rational, so transposition stays exact.
TUPLE: fact-item object text break? call? last-duration
    first-pitch strict-text diatonic-text rational? ;
! kind is f for an exact definition, "strict" for an
! interval-parameterized one, "diatonic" for a
! dstep-parameterized one.
TUPLE: fact-def name items kind ;

! During factored score emission: { voice items } pairs
! for the voices being factorized, f otherwise.
SYMBOL: fact-streams

:: (fact-item>factor) ( item indent -- string )
    item call?>> [
        item last-duration>> dup
        [ emit-inherited set ] [ drop ] if
        item text>>
    ] [ item object>> indent (event>factor) ] if ;

! Join factored items: commas between items as in plain
! emission, a line break after a barline item, and no
! comma after a call item (the % splice is the whole
! item; the next item follows after a space). The caller
! adds the trailing comma before the closing bracket,
! unless the last item is a call.
:: (fact-items>factor) ( items indent -- string )
    "" :> out! f :> prev!
    items [| item |
        prev [
            prev break?>> [ " ,\n" indent (spaces) append ]
            [ prev call?>> " " " , " ? ] if
            out swap append out!
        ] when
        out item indent (fact-item>factor) append out!
        item prev!
    ] each
    out ;

:: (fact-voice>factor) ( items indent -- string )
    1/4 emit-inherited set
    "[ " items indent 2 + (fact-items>factor) append
    items last call?>> " ] voice" " , ] voice" ? append ;

:: (fact-stream-for) ( voice -- items/f )
    fact-streams get dup [
        [ first voice eq? ] find nip
        dup [ second ] when
    ] [ drop f ] if ;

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
    voice (fact-stream-for) [
        indent (fact-voice>factor)
    ] [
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
    ] if*
    voice (voice-adjustments) append ;

! --- factored emission: stream construction ---

:: (item-last-duration) ( object -- duration/f )
    { { [ object note-event? ] [ object duration>> ] }
      { [ object chord-event? ] [ object duration>> ] }
      { [ object rest-event? ] [ object duration>> ] }
      [ f ] } cond ;

DEFER: (event-first-pitch)

:: (events-first-pitch) ( events -- pitch/f )
    events [ (event-first-pitch) ] map [ ] find nip ;

:: (event-first-pitch) ( event -- pitch/f )
    { { [ event note-event? ] [ event pitch>> ] }
      { [ event chord-event? ]
        [ event heads>> dup empty?
          [ drop f ] [ first pitch>> ] if ] }
      { [ event tuplet-group? ]
        [ event events>> (events-first-pitch) ] }
      { [ event repeat-section? ]
        [ event body>> (events-first-pitch) dup
          [ ] [ drop event alternatives>> concat
                (events-first-pitch) ] if ] }
      { [ event pitch? ] [ event ] }
      [ f ] } cond ;

DEFER: (event-rational?)

:: (event-rational?) ( event -- ? )
    { { [ event note-event? ]
        [ event pitch>> ratio>> rational? ] }
      { [ event chord-event? ]
        [ event heads>> [ pitch>> ratio>> rational? ] all? ] }
      { [ event tuplet-group? ]
        [ event events>> [ (event-rational?) ] all? ] }
      { [ event repeat-section? ]
        [ event body>> [ (event-rational?) ] all?
          event alternatives>> concat
          [ (event-rational?) ] all? and ] }
      { [ event pitch? ] [ event ratio>> rational? ] }
      [ t ] } cond ;

! Shape text: structure, explicit durations and marks,
! with each pitch replaced by its position relative to
! the item's first pitch. Strict keeps the whole
! interval from the first pitch; diatonic keeps step
! difference, alter and deviation from the tuning table
! (throwing when a spelling is outside the table, which
! the caller turns into an ineligible item). A
! key-change marker throws in both modes: its tonic
! would have to transpose with the pattern.
:: (shape-pitch) ( pitch mode first -- string )
    mode "strict" = [
        pitch first pitch-interval :> iv
        "P" iv dstep>> number>string append "," append
        iv dsemi>> (literal) append "," append
        iv ratio>> (literal) append ";" append
    ] [
        pitch (expected-ratio) dup
        [ "spelling outside the tuning table" throw ] unless
        :> expected
        "P" pitch step>> first step>> - number>string append
        "," append pitch pitch-alter (literal) append
        "," append pitch ratio>> expected / (literal) append
        ";" append
    ] if ;

DEFER: (shape-event)

:: (shape-events) ( events mode first -- string )
    events [ mode first (shape-event) ] map concat ;

:: (shape-event) ( event mode first -- string )
    { { [ event note-event? ]
        [ "N" event duration>> (literal) append ";"
          append event marks>> (marks>factor) append ";"
          append event pitch>> mode first (shape-pitch)
          append ] }
      { [ event chord-event? ]
        [ "C" event duration>> (literal) append ";"
          append event marks>> (marks>factor) append ";"
          append event heads>> [| head |
              head pitch>> mode first (shape-pitch)
              head marks>> (marks>factor) append ";" append
          ] map concat append ] }
      { [ event rest-event? ]
        [ "R" event duration>> (literal) append ";"
          append event marks>> (marks>factor) append ";"
          append ] }
      { [ event tuplet-group? ]
        [ "T" event scale>> (literal) append ","
          append event label>> (literal) append ";"
          append event events>> mode first (shape-events)
          append "t;" append ] }
      { [ event repeat-section? ]
        [ "P" event body>> mode first (shape-events) append
          ";" append event alternatives>> [| alt |
              alt mode first (shape-events) ";" append
          ] map concat append "p;" append ] }
      { [ event barline-marker? ] [ "B;" ] }
      { [ event time-change-marker? ]
        [ "M" event time>> (literal) append ";" append ] }
      { [ event clef-change-marker? ]
        [ "K" event clef>> (literal) append ";" append ] }
      { [ event staff-change-marker? ]
        [ "S" event staff>> (literal) append ";" append ] }
      { [ event jump-marker? ]
        [ "J" event kind>> (literal) append ";" append ] }
      { [ event pitch? ]
        [ event mode first (shape-pitch) ] }
      [ "item cannot join a parameterized subsequence"
        throw ] } cond ;

:: (shape-text) ( object mode first -- string/f )
    first [
        [ object mode first (shape-event) ]
        [ drop f ] recover
    ] [
        [ object mode object (shape-event) ]
        [ drop f ] recover
    ] if ;

! Canonical text: emitted with no inherited duration, so
! every duration is explicit and equal items have equal
! text. This also throws on anything plain emission
! cannot express, before any factoring happens.
:: (make-fact-item) ( object -- item )
    f emit-inherited set
    object 0 (event>factor) :> text
    object (event-first-pitch) :> first
    object text object barline-marker? f
    object (item-last-duration) first
    object "strict" first (shape-text)
    object "diatonic" first (shape-text)
    object (event-rational?) fact-item boa ;

:: (bar-fact-items) ( bar -- items )
    bar (bar-head-items) drop
    V{ } clone :> items
    bar bar-key [
        dup tonic>> swap mode>> key-change-marker boa
        (make-fact-item) items push
    ] when*
    bar bar-time [
        time-change-marker boa (make-fact-item) items push
    ] when*
    bar bar-clef [
        clef-change-marker boa (make-fact-item) items push
    ] when*
    bar bar-jump-markers [ jump-head-kind? ] filter
    [ jump-marker boa (make-fact-item) items push ] each
    bar events>> [ (make-fact-item) items push ] each
    bar bar-jump-markers [ jump-tail-kind? ] filter
    [ jump-marker boa (make-fact-item) items push ] each
    items >array ;

! The voice's item stream, mirroring plain emission, or f
! when the voice is not factorized (no bars, an empty
! stream, or a tail jump sign alone in a later bar).
:: (voice-fact-items) ( voice -- items/f )
    voice bars>> :> bars
    bars empty? [ f ] [
        bars [| bar index | bar index (tail-only-bar?) ]
        map-index [ ] any? [ f ] [
            bars [ (bar-fact-items) ] map :> bar-items
            bar-items first >vector :> items
            bar-items rest [| bar |
                barline-marker new (make-fact-item) items push
                bar items push-all
            ] each
            bar-items last empty? bars length 1 > and [
                barline-marker new (make-fact-item) items push
            ] when
            items empty? [ f ] [ items >array ] if
        ] if
    ] if ;

! --- factored emission: greedy extraction ---

! kind is f (exact), "strict" or "diatonic"; offsets is
! parallel to positions: the interval (strict) or dstep
! (diatonic) each occurrence is shifted by from the
! first occurrence, f for exact.
TUPLE: fact-candidate stream pos length positions savings
    kind offsets ;

CONSTANT: fact-lengths
    { 2 3 4 5 6 7 8 9 10 12 14 16 20 24 32 40 48 64 96 128 }
CONSTANT: fact-hash-mod 2147483647
CONSTANT: fact-hash-base 257
CONSTANT: fact-max-definitions 128
CONSTANT: fact-min-savings 16

:: (assoc-id) ( key table -- id )
    key table at dup [ ] [
        drop table assoc-size 1 + dup key table set-at
    ] if ;

:: (item-ids) ( streams -- id-streams )
    H{ } clone :> table
    streams [ [ text>> table (assoc-id) ] map ] map ;

:: (mode-shape-text) ( item mode -- text/f )
    mode "strict" = [ item strict-text>> ]
    [ item diatonic-text>> ] if ;

! The link from the previous pitched item's first pitch
! to this pitch: the whole interval for strict matching,
! the step difference for diatonic.
:: (link-key) ( pitch prev mode -- key )
    mode "strict" = [
        pitch prev pitch-interval :> iv
        iv dstep>> number>string "," append
        iv dsemi>> (literal) append "," append
        iv ratio>> (literal) append
    ] [ pitch step>> prev step>> - ] if ;

! Per-stream values for the rolling hash in one mode.
! Exact mode values are canonical-text ids. Parameterized
! values pack shape id and link id (shape * 1000003 +
! link); an ineligible item (call item, key-change
! marker, spelling outside the table) has shape id 0 and
! breaks the link chain, so the next pitched item's link
! is 0 (unknown) rather than a value from across the
! call. nexts gives, per position, the first pitched
! plain item at or after it, whose link contribution the
! hash subtracts back out.
:: (stream-mode-values) ( items mode shape-table link-table
                          -- values links nexts )
    V{ } clone :> values
    V{ } clone :> links
    f :> prev!
    items [| item |
        item call?>> [
            0 values push 0 links push f prev!
        ] [
            item mode (mode-shape-text) dup
            [ shape-table (assoc-id) ] [ drop 0 ] if
            :> shape-id
            item first-pitch>> :> first
            first prev and
            [ first prev mode (link-key)
              link-table (assoc-id) ] [ 0 ] if :> link-id
            shape-id 1000003 * link-id + values push
            link-id links push
            first [ first prev! ] when
        ] if
    ] each
    items length f <array> >vector :> nexts
    f :> next!
    items length <iota> reverse [| index |
        index items nth dup call?>> not
        swap first-pitch>> and [ index next! ] when
        next index nexts set-nth
    ] each
    values >array links >array nexts >array ;

:: (mode-streams) ( streams mode
                    -- value-streams link-streams next-streams )
    mode [
        H{ } clone :> shape-table
        H{ } clone :> link-table
        streams [ mode shape-table link-table
                  (stream-mode-values) 3array ] map :> results
        results [ first ] map
        results [ second ] map
        results [ third ] map
    ] [
        streams (item-ids)
        streams [ length 0 <array> ] map
        streams [ length <iota> >array ] map
    ] if ;

:: (prefix-sums) ( seq -- sums )
    V{ 0 } clone :> sums
    0 :> total!
    seq [ total + dup total! sums push ] each
    sums >array ;

:: (hash-prefix) ( ids -- prefix )
    V{ 0 } clone :> prefix
    0 :> hash!
    ids [ hash fact-hash-base * + fact-hash-mod mod
          dup hash! prefix push ] each
    prefix >array ;

:: (hash-powers) ( -- powers )
    V{ 1 } clone :> powers
    128 [ powers last fact-hash-base * fact-hash-mod mod
          powers push ] times
    powers >array ;

:: (substring-hash) ( prefix powers pos len -- hash )
    pos len + prefix nth
    pos prefix nth len powers nth * fact-hash-mod mod -
    dup 0 < [ fact-hash-mod + ] when ;

! Every subsequence occurrence of a candidate length, by
! rolling hash and length packed into one integer key.
! For parameterized modes the first pitched item's link
! contribution is subtracted back out: that link points
! outside the subsequence, and its offset becomes the
! call parameter instead. Positions within a key are in
! stream, then position order, as inserted.
:: (collect-positions) ( value-streams link-streams
                         next-streams -- assoc )
    H{ } clone :> table
    (hash-powers) :> powers
    value-streams [| ids stream |
        ids (hash-prefix) :> prefix
        stream link-streams nth :> links
        stream next-streams nth :> nexts
        fact-lengths [| len |
            len ids length <= [
                ids length len - 1 + <iota> [| pos |
                    prefix powers pos len (substring-hash)
                    :> hash!
                    pos nexts nth :> next
                    next [
                        next pos len + < [
                            next links nth
                            len 1 - next pos - - powers nth *
                            fact-hash-mod mod hash swap -
                            dup 0 < [ fact-hash-mod + ] when
                            hash!
                        ] when
                    ] when
                    hash 256 * len + :> key
                    key table at [
                        stream pos 2array swap push
                    ] [
                        V{ } clone dup stream pos 2array
                        swap push key table set-at
                    ] if*
                ] each
            ] when
        ] each
    ] each-index
    table ;

:: (non-overlapping) ( positions len -- positions' )
    V{ } clone :> kept
    -1 :> last-stream! -1 :> last-pos!
    positions [| pair |
        pair first last-stream =
        pair second last-pos len + < and not [
            pair kept push
            pair first last-stream!
            pair second last-pos!
        ] when
    ] each
    kept >array ;

:: (pattern-ids) ( id-streams stream pos len -- ids )
    pos dup len + stream id-streams nth subseq ;

! Occurrences whose id sequence really equals the first
! occurrence's: the hash only nominates.
:: (verified-positions) ( id-streams positions len -- positions' )
    positions first first2 :> pos :> stream
    id-streams stream pos len (pattern-ids) :> pattern
    positions [| pair |
        id-streams pair first pair second len (pattern-ids)
        pattern =
    ] filter ;

:: (sounding-item?) ( item -- ? )
    item call?>> [ t ] [
        item object>> :> object
        { { [ object note-event? ] [ t ] }
          { [ object chord-event? ] [ t ] }
          { [ object rest-event? ] [ t ] }
          { [ object tuplet-group? ] [ t ] }
          { [ object repeat-section? ] [ t ] }
          [ f ] } cond
    ] if ;

! --- parameterized candidates ---

:: (subsequence-items) ( streams pair len -- items )
    pair second dup len + pair first streams nth subseq ;

:: (first-pitched-item) ( items -- item/f )
    items [ first-pitch>> ] find nip ;

! Links between successive pitched items inside the
! subsequence; the first pitched item contributes none.
:: (link-sequence) ( items mode -- links )
    V{ } clone :> links
    f :> prev!
    items [| item |
        item first-pitch>> dup [
            :> first
            prev [ first prev mode (link-key) links push ]
            when
            first prev!
        ] [ drop ] if
    ] each
    links >array ;

:: (parameterized-eligible?) ( items mode -- ? )
    items [ call?>> ] any? not
    items [ mode (mode-shape-text) ] all? and
    items [ rational?>> ] all? and
    items (first-pitched-item) and ;

:: (parameterized-equivalent?) ( items pattern mode -- ? )
    items mode (parameterized-eligible?)
    items [ mode (mode-shape-text) ] map
    pattern [ mode (mode-shape-text) ] map = and
    items mode (link-sequence)
    pattern mode (link-sequence) = and ;

:: (occurrence-offset) ( items pattern mode -- offset )
    items (first-pitched-item) first-pitch>> :> pitch
    pattern (first-pitched-item) first-pitch>> :> base
    mode "strict" = [ pitch base pitch-interval ]
    [ pitch step>> base step>> - ] if ;

CONSTANT: named-intervals
    { { { 7 12 2 } "octave-interval" }
      { { 4 7 3/2 } "fifth-interval" }
      { { 3 5 4/3 } "fourth-interval" }
      { { 2 4 5/4 } "major-third-interval" }
      { { 2 3 6/5 } "minor-third-interval" }
      { { 1 2 9/8 } "major-tone-interval" }
      { { 1 2 10/9 } "minor-tone-interval" }
      { { 0 0 81/80 } "syntonic-comma-interval" } }

! The shortest exact spelling of an interval offset: a
! named interval word (or its negation) when one
! matches, else the literal triple.
:: (interval>factor) ( iv -- string )
    iv dstep>> number>string " " append
    iv dsemi>> (literal) append " " append
    iv ratio>> (literal) append " interval boa" append
    :> best!
    named-intervals [| pair |
        pair first :> triple
        iv dstep>> triple first =
        iv dsemi>> triple second = and
        iv ratio>> triple third = and [
            pair second dup length best length <
            [ best! ] [ drop ] if
        ] when
        iv dstep>> triple first neg =
        iv dsemi>> triple second neg = and
        iv ratio>> triple third recip = and [
            pair second " negate-interval" append
            dup length best length <
            [ best! ] [ drop ] if
        ] when
    ] each
    best ;

:: (offset>factor) ( kind offset -- string )
    kind "strict" = [ offset (interval>factor) ]
    [ offset number>string ] if ;

:: (call-text) ( name kind offset -- string )
    kind [
        kind offset (offset>factor) " " append
        name append " %" append
    ] [ name " %" append ] if ;

! Estimated bytes saved: each occurrence beyond the first
! stops paying the subsequence's emitted length (canonical
! text plus separators), every occurrence pays its call
! site (offset literal included), and the definition
! itself costs its header and wrapper -- more for a
! parameterized definition, which carries the parameter
! and the transpose-events tail. The final program is
! also checked against the plain program's actual length
! before it is returned.
:: (definition-overhead) ( name kind -- n )
    kind { { f [ 36 ] } { "strict" [ 68 ] }
           { "diatonic" [ 74 ] } } case
    name length + ;

:: (candidate-savings) ( pattern-bytes positions kind
                         offsets name -- savings )
    positions length 1 - pattern-bytes *
    offsets [ name kind rot (call-text) length 3 + ]
    map sum -
    name kind (definition-overhead) - ;

! Rough call-site estimate before offsets are known, for
! rejecting a group without verifying it.
:: (call-estimate) ( name kind -- n )
    name length 3 +
    kind { { f [ 0 ] } { "strict" [ 21 ] }
           { "diatonic" [ 4 ] } } case + ;

:: (evaluate-group)
    ( streams value-streams length-prefixes positions len
      name mode -- candidate/f )
    positions len (non-overlapping) :> occ-positions
    occ-positions length 2 < [ f ] [
        occ-positions first first2 :> pos :> stream
        stream length-prefixes nth :> prefix
        pos len + prefix nth pos prefix nth -
        :> pattern-bytes
        occ-positions length 1 - pattern-bytes *
        occ-positions length name mode (call-estimate) * -
        name mode (definition-overhead) -
        fact-min-savings <= [ f ] [
            stream streams nth :> items
            pos dup len + items subseq :> pattern
            pattern [ (sounding-item?) ] any?
            mode [ pattern mode
                   (parameterized-eligible?) ] [ t ] if
            and [
                mode [
                    positions [| pair |
                        streams pair len
                        (subsequence-items) :> occ-items
                        occ-items pattern mode
                        (parameterized-equivalent?)
                        [ pair occ-items pattern mode
                          (occurrence-offset) 2array ]
                        [ f ] if
                    ] map [ ] filter
                ] [
                    value-streams positions len
                    (verified-positions)
                    [ f 2array ] map
                ] if :> entries
                entries [ first ] map len (non-overlapping)
                :> kept-positions
                entries [ first kept-positions member? ]
                filter :> kept
                kept length 2 < [ f ] [
                    kept [ first ] map :> verified
                    kept [ second ] map :> offsets
                    pattern-bytes verified mode offsets name
                    (candidate-savings) :> savings
                    savings fact-min-savings <= [ f ] [
                        stream pos len verified savings mode
                        offsets fact-candidate boa
                    ] if
                ] if
            ] [ f ] if
        ] if
    ] if ;

:: (kind-rank) ( kind -- n )
    kind { { f [ 0 ] } { "diatonic" [ 1 ] }
           { "strict" [ 2 ] } } case ;

! Deterministic total order on candidates, so the winner
! does not depend on assoc iteration order or on the
! order modes are searched. At equal savings an exact
! definition beats a parameterized one, and a diatonic
! one (integer call sites) beats a strict one.
:: (candidate-better?) ( a b -- ? )
    { { [ a savings>> b savings>> > ] [ t ] }
      { [ a savings>> b savings>> < ] [ f ] }
      { [ a length>> b length>> > ] [ t ] }
      { [ a length>> b length>> < ] [ f ] }
      { [ a stream>> b stream>> < ] [ t ] }
      { [ a stream>> b stream>> > ] [ f ] }
      { [ a pos>> b pos>> < ] [ t ] }
      { [ a pos>> b pos>> > ] [ f ] }
      { [ a kind>> (kind-rank) b kind>> (kind-rank) < ]
        [ t ] }
      [ f ] } cond ;

:: (best-candidate) ( streams name -- candidate/f )
    streams [ [ text>> length 3 + ] map (prefix-sums) ] map
    :> length-prefixes
    f :> best!
    { f "strict" "diatonic" } [| mode |
        streams mode (mode-streams)
        :> next-streams :> link-streams :> value-streams
        value-streams link-streams next-streams
        (collect-positions) :> table
        table [| key positions |
            key 256 mod :> len
            streams value-streams length-prefixes positions
            len name mode (evaluate-group) dup [
                dup best dup [ (candidate-better?) ]
                [ drop drop t ] if
                [ best! ] [ drop ] if
            ] [ drop ] if
        ] assoc-each
    ] each
    best ;

:: (call-item) ( name body kind offset -- item )
    f name kind offset (call-text) f t
    body reverse [ last-duration>> ] map [ ] find nip
    f f f t fact-item boa ;

:: (replace-positions) ( items entries len -- items' )
    V{ } clone :> out
    0 :> index!
    entries [| entry |
        entry first second :> pos
        index pos items subseq out push-all
        entry second out push
        pos len + index!
    ] each
    index items length items subseq out push-all
    out >array ;

:: (extract-candidate) ( streams candidate name
                         -- streams' body )
    candidate stream>> :> stream
    candidate pos>> :> pos
    candidate length>> :> len
    stream streams nth :> first-items
    pos dup len + first-items subseq :> body
    candidate positions>> candidate offsets>> zip
    [| pair |
        pair first
        name body candidate kind>> pair second (call-item)
        2array
    ] map :> entries
    streams [| items index |
        entries [ first first index = ] filter
        dup empty? [ drop items ] [
            items swap len (replace-positions)
        ] if
    ] map-index
    body ;

:: (factorize-streams) ( streams definitions
                         -- streams' definitions' )
    definitions length fact-max-definitions >= [
        streams definitions
    ] [
        "phrase-" definitions length 1 + number>string append
        :> name
        streams name (best-candidate) dup [
            :> candidate
            streams candidate name (extract-candidate)
            :> body :> streams'
            definitions
            name body candidate kind>> fact-def boa suffix
            :> definitions'
            streams' definitions' (factorize-streams)
        ] [ drop streams definitions ] if
    ] if ;

:: (definition>factor) ( def -- string )
    1/4 emit-inherited set
    ": " def name>> append
    def kind>> {
        { f [ " ( -- seq )\n    [ " ] }
        { "strict" [ " ( interval -- seq )\n    [ " ] }
        { "diatonic" [ " ( dstep -- seq )\n    [ " ] }
    } case append
    def items>> 6 (fact-items>factor) append
    def items>> last call?>> " ] cmn" " , ] cmn" ?
    append
    def kind>> {
        { f [ " ;\n\n" ] }
        { "strict" [ " swap transpose-events ;\n\n" ] }
        { "diatonic"
          [ " swap diatonic-transpose-events ;\n\n" ] }
    } case append ;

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

! A transposition declaration as it was authored: the
! interval triple (exact ratio included) and transposing.
:: (transposition>factor) ( interval -- string )
    interval [
        " " interval (interval>factor) append
        " transposing" append
    ] [ "" ] if ;

! A part name declaration as authored: "Name" named.
:: (name>factor) ( item -- string )
    item name>> [
        " " swap (literal) append " named" append
    ] [ "" ] if* ;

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
    } case staff transposition>> (transposition>factor) append
    staff (name>factor) append ;

DEFER: (item>factor)

! The authoring word rebuilding an ensemble group: the
! three named forms, else make-ensemble-group with the
! delimiter and barline? spelled out.
:: (ensemble>factor) ( item indent -- string )
    item delimiter>> :> delimiter
    item barline?>> :> barline?
    delimiter [ delimiter (literal) ] [ "f" ] if
    :> delimiter-text
    barline? " t" " f" ? :> barline-text
    "\n" indent (spaces) append delimiter-text append
    barline-text append " make-ensemble-group" append
    :> general
    delimiter "bracket" = barline? and
    [ " bracket-group" ] [
        delimiter "brace" = barline? and
        [ " brace-group" ] [
            delimiter "bracket" = barline? not and
            [ " choir-group" ] [ general ] if
        ] if
    ] if ;

:: (item>factor) ( item indent -- string )
    item staff-group? [
        item staves>>
        [ indent (item>factor) ] map indent (sequence>factor)
        item ensemble-group? [
            item indent (ensemble>factor) append
        ] [
            item kind>> {
                { "PianoStaff" [ " piano-staff" append ] }
                [ dup string?
                  [ (literal) "\n" append indent (spaces) append
                    swap append " make-staff-group" append ]
                  [ drop "staff-group kind is not a string"
                    throw ]
                  if ]
            } case
        ] if item transposition>> (transposition>factor)
        append item (name>factor) append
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
    name tuning-names member? [
        name "-tuning" append name tuning-by-name
    ] [
        "unknown tuning-name " name (literal) append
        "; cannot emit" append throw
    ] if ;

:: (header-line) ( out value word indent -- out' )
    value [
        out "\n" append indent (spaces) append
        value (literal) append word append
    ] [ out ] if ;

:: (header>factor) ( score indent -- string )
    "" score title>> " score-title" indent (header-line)
    score subtitle>> " score-subtitle" indent (header-line)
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
:: (score>factor) ( score definitions -- string )
    score tonic>> pitch?
    [ "score tonic is not a pitch" throw ] unless
    score tuning-name>> (tuning-word) drop :> tuning
    definitions empty?
    "! Emitted by score>factor-program (music.notation.emit).\n"
    "! Emitted by score>factor-program/factored (music.notation.emit).\n"
    ? "! Evaluate, then call score in emitted-score.\n"
    append
    "USING: accessors arrays kernel locals make math music.notation\n"
    append
    definitions [ kind>> ] any? [
        "       music.notation.forms music.notation.microtonal\n       music.notation.percussion\n"
        "       music.notation.model music.notation.pitches\n"
        "       music.notation.tuning sequences\n"
        "       sequences.generalizations ;\n"
        append append append
    ] [
        "       music.notation.microtonal music.notation.model\n       music.notation.percussion\n"
        "       music.notation.pitches music.notation.tuning\n"
        "       sequences sequences.generalizations ;\n"
        append append
    ] if append
    "IN: emitted-score\n\n" append
    definitions [ (definition>factor) ] map concat append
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
    score compress-rests?>> [
        "\n            score-compress-rests" append
    ] when
    score swing>> dup [
        "\n            " swap (literal) append
        " score-swing" append append
    ] [ drop ] if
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
    score tonic>> [ assoc [ score { } (score>factor) ]
                     with-tuning ] with-tonic ;

<PRIVATE

! Factored emission under the score's context: factorize
! the factorizable voices' streams, emit with the
! definitions, and return the plain program instead when
! nothing was extracted or the result is not shorter.
:: (score>factor/factored) ( score -- string )
    score score-voices [ dup (voice-fact-items) 2array ] map
    [ second ] filter :> pairs
    pairs empty? [ score { } (score>factor) ] [
        pairs [ second ] map { } (factorize-streams)
        :> definitions :> streams
        definitions empty? [ score { } (score>factor) ] [
            pairs streams zip
            [| pair | pair first first pair second 2array ] map
            fact-streams
            [ score definitions (score>factor) ] with-variable
            :> factored
            score { } (score>factor) :> plain
            factored length plain length <
            [ factored ] [ plain ] if
        ] if
    ] if ;

PRIVATE>

! score>factor-program/factored is score>factor-program
! with shared definitions: repeated event subsequences,
! within and across voices, become named phrase-N words
! the voices splice in with %, extracted greedily by
! estimated byte savings (see the factored-emission note
! in the source). A subsequence that returns transposed
! shares a parameterized definition: strict variants
! take an interval, diatonic variants a dstep count.
! The rebuilt score is the same, and factored
! re-emission is byte-identical. When no repetition
! pays for a definition, the plain program is returned
! unchanged. Compose with fold-repeats-score first to
! show repeat structure and share what remains.
:: score>factor-program/factored ( score -- string )
    score tuning-name>> (tuning-word) :> assoc drop
    score tonic>> [ assoc [ score (score>factor/factored) ]
                     with-tuning ] with-tonic ;
