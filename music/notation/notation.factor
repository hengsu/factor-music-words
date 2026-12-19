! Factor Music Words -- notation authoring DSL.
!
! CMN-style authoring: pitch words (music.notation.pitches) return
! pitches, modifier words promote them to events, and commas
! collect events inside a quotation:
!
!     [ c4 q tie , c4 q , d4 e. tenuto , e4 q , ] cmn
!
! cmn normalizes: bare pitches become notes, and events without an
! explicit duration inherit the most recent one (initially a
! quarter), scoped through nested groups. voice additionally folds
! barline markers into bars. See NOTATION-DESIGN.md.
USING: accessors arrays assocs combinators kernel locals make
       math music.notation.model music.notation.tuning
       sequences strings ;
IN: music.notation

! --- collection ---

:: cmn-raw ( quot -- seq ) [ quot call( -- ) ] { } make ;

! --- promotion and modifiers ---
! Modifier words accept a pitch, note, chord, or rest and return
! an event, so order is free: c4 q tenuto and c4 tenuto q agree.

<PRIVATE

: >event ( event -- event' )
    {
        { [ dup pitch? ] [ f { } note-event boa ] }
        { [ dup percussion-head? ]
          [ 1array f { } chord-event boa ] }
        [ clone ]
    } cond ;

:: (set-duration) ( event duration -- event' )
    event >event duration >>duration ;

:: (add-mark) ( event mark -- event' )
    event >event dup marks>> mark suffix >>marks ;

! Set a mark of one kind, replacing an existing mark of
! that kind in place (the lyric-verse/duration modifier
! convention), for kinds an event carries at most once.
:: (set-mark) ( event mark -- event' )
    event >event :> event'
    event' marks>>
    [ kind>> mark kind>> = ] find drop :> index
    index [
        event' marks>> clone dup mark index rot set-nth
        event' swap >>marks
    ] [ event' mark (add-mark) ] if ;

PRIVATE>

! Durations are fractions of a whole note. The letter
! values are named here so the Space sync dump
! (tools/sync-space-data.py) reads one definition; dotted
! words are 3/2 of the plain value.
CONSTANT: duration-values
    H{ { "w" 1 } { "h" 1/2 } { "q" 1/4 }
       { "e" 1/8 } { "s" 1/16 } }

<PRIVATE

:: (duration-word) ( event name -- event' )
    event name duration-values at (set-duration) ;

:: (dotted-duration-word) ( event name -- event' )
    event name duration-values at 3/2 * (set-duration) ;

PRIVATE>

: w ( event -- event' ) "w" (duration-word) ;
: h ( event -- event' ) "h" (duration-word) ;
: q ( event -- event' ) "q" (duration-word) ;
: e ( event -- event' ) "e" (duration-word) ;
: s ( event -- event' ) "s" (duration-word) ;
: w. ( event -- event' ) "w" (dotted-duration-word) ;
: h. ( event -- event' ) "h" (dotted-duration-word) ;
: q. ( event -- event' ) "q" (dotted-duration-word) ;
: e. ( event -- event' ) "e" (dotted-duration-word) ;
: s. ( event -- event' ) "s" (dotted-duration-word) ;

! dur sets an arbitrary duration (fraction of a whole note)
! for values the letter words do not cover, e.g. a 32nd:
! c4 1/32 dur , . The name is short like w/h/q/e/s; it
! collides with music's dur if both vocabularies are
! imported unqualified.
:: dur ( event duration -- event' )
    event duration (set-duration) ;

: r ( -- rest-event ) f { } rest-event boa ;

! spacer: an invisible rest. Duration modifiers and inheritance
! apply as for r. Put one after end-of-bar grace notes to repay
! the time they stole, so the bar is full and sounding onsets
! do not drift: ... g5 grace , a5 grace , spacer , barline ,
: spacer ( -- rest-event )
    f "spacer" <mark> 1array rest-event boa ;

! Articulations and expression marks.
: tenuto ( event -- event' ) "tenuto" <mark> (add-mark) ;
: staccato ( event -- event' ) "staccato" <mark> (add-mark) ;
: accent ( event -- event' ) "accent" <mark> (add-mark) ;
: marcato ( event -- event' ) "marcato" <mark> (add-mark) ;
: fermata ( event -- event' ) "fermata" <mark> (add-mark) ;
! String playing technique: pizzicato/arco switch the
! standing technique from the event they mark (the MIDI
! performance layer shortens pizzicato notes until arco);
! down-bow/up-bow mark one stroke (the performance layer
! accents a down-bow and lightens an up-bow).
! con-sordino/senza-sordino switch the mute standing.
: pizzicato ( event -- event' ) "pizzicato" <mark> (add-mark) ;
: arco ( event -- event' ) "arco" <mark> (add-mark) ;
: down-bow ( event -- event' ) "down-bow" <mark> (add-mark) ;
: up-bow ( event -- event' ) "up-bow" <mark> (add-mark) ;
: con-sordino ( event -- event' )
    "con-sordino" <mark> (add-mark) ;
: senza-sordino ( event -- event' )
    "senza-sordino" <mark> (add-mark) ;
! breath marks the event after which the player breathes:
! engraving prints the breath sign there, and the MIDI
! performance layer inserts a short silence in that voice
! before the next event (see music.notation.midi).
: breath ( event -- event' ) "breath" <mark> (add-mark) ;
! A cue: another part's notes printed small in this part;
! occupies time, does not sound (see extract-part-with-cues).
: cue ( event -- event' ) "cue" <mark> (add-mark) ;
! Ornaments are marks in the model; the MIDI performance
! layer realizes them (see music.notation.midi), the
! sounding projection and engraving keep the written note.
: prall ( event -- event' ) "prall" <mark> (add-mark) ;
: mordent ( event -- event' ) "mordent" <mark> (add-mark) ;
: turn ( event -- event' ) "turn" <mark> (add-mark) ;
: trill ( event -- event' ) "trill" <mark> (add-mark) ;
: arpeggio ( event -- event' ) "arpeggio" <mark> (add-mark) ;
! Percussion playing techniques. roll is a tremolo roll
! (engraved as a tremolo slash, realized in MIDI as
! repeated hits); flam and drag are grace-note strokes
! before the main hit. They are marks like ornaments.
! (roll alone is the kernel stack word, hence drum-roll.)
: drum-roll ( event -- event' ) "roll" <mark> (add-mark) ;
: flam ( event -- event' ) "flam" <mark> (add-mark) ;
: drag ( event -- event' ) "drag" <mark> (add-mark) ;
! Pitched percussion: timpani marks an ordinary pitched
! note as played on timpani. The pitch, ratio and any
! transposition behave as written (concert pitch).
: timpani ( event -- event' )
    "instrument" "timpani" <mark-value> (add-mark) ;
: tie ( event -- event' ) "tie" <mark> (add-mark) ;
: slur-start ( event -- event' ) "slur-start" <mark> (add-mark) ;
: slur-end ( event -- event' ) "slur-end" <mark> (add-mark) ;
: phrase-slur-start ( event -- event' )
    "phrase-slur-start" <mark> (add-mark) ;
: phrase-slur-end ( event -- event' )
    "phrase-slur-end" <mark> (add-mark) ;
: cresc-start ( event -- event' ) "cresc-start" <mark> (add-mark) ;
: cresc-end ( event -- event' ) "cresc-end" <mark> (add-mark) ;
: dim-start ( event -- event' ) "dim-start" <mark> (add-mark) ;
: dim-end ( event -- event' ) "dim-end" <mark> (add-mark) ;
: pedal-start ( event -- event' ) "pedal-start" <mark> (add-mark) ;
: pedal-end ( event -- event' ) "pedal-end" <mark> (add-mark) ;
: beam-start ( event -- event' ) "beam-start" <mark> (add-mark) ;
: beam-end ( event -- event' ) "beam-end" <mark> (add-mark) ;
: grace ( event -- event' ) "grace" <mark> (add-mark) ;
: acciaccatura ( event -- event' )
    "grace" "acciaccatura" <mark-value> (add-mark) ;
: appoggiatura ( event -- event' )
    "grace" "appoggiatura" <mark-value> (add-mark) ;
: forced-accidental ( event -- event' )
    "forced-accidental" <mark> (add-mark) ;
: cautionary-accidental ( event -- event' )
    "cautionary-accidental" <mark> (add-mark) ;
! A parenthesized accidental: the accidental prints in
! parentheses, distinct from a cautionary accidental
! (the two combine: cautionary and parenthesized). On a
! note or a chord head, like forced/cautionary.
: parenthesized-accidental ( event -- event' )
    "parenthesized-accidental" <mark> (add-mark) ;

! Rehearsal marks stand above the staff at the event
! they mark (usually the first event of a bar, a rest
! included). rehearsal is the automatic sequence
! (A, B, C, ...); rehearsal-mark takes an explicit
! label, a string or a positive integer:
! c4 q rehearsal , barline , d4 q "B" rehearsal-mark ,
! barline , e4 q 12 rehearsal-mark , . Declare them in
! one voice of the score, like tempo marks; part
! extraction merges them into every part, and a
! rehearsal mark on a whole-bar rest breaks
! multi-measure rest compression there. Writing a
! second rehearsal mark on one event replaces the first.
: rehearsal ( event -- event' )
    "rehearsal" <mark> (set-mark) ;

:: rehearsal-mark ( event label -- event' )
    label f = label valid-rehearsal-value? not or
    [ "rehearsal label is not a non-empty string or a positive integer"
      throw ] when
    event "rehearsal" label <mark-value> (set-mark) ;

! Notehead changes: "x" notehead, "diamond" notehead,
! "harmonic" notehead, "normal" notehead on a note, or
! on one head inside a chord quotation:
! [ c4 "x" notehead , e4 , ] cmn-raw chord q . A second
! notehead word replaces the first, so "normal" undoes
! an earlier change in the modifier chain. The sounding
! pitch is unchanged: an x head sounds its written
! pitch, a harmonic head the written pitch rather than
! the harmonic partial.
:: notehead ( event kind -- event' )
    kind valid-notehead?
    [ "notehead kind is not normal, x, diamond or harmonic"
      throw ] unless
    event percussion-head? [
        event clone
        event marks>> [ kind>> "notehead" = ] reject
        "notehead" kind <mark-value> suffix >>marks
    ] [
        event >event :> event'
        event' note-event?
        [ "notehead needs a note or a chord head" throw ]
        unless
        event' "notehead" kind <mark-value> (set-mark)
    ] if ;

! Dynamics. f is the false literal, so forte/piano spell it out.
: pp ( event -- event' ) "pp" <mark> (add-mark) ;
: piano ( event -- event' ) "p" <mark> (add-mark) ;
: mp ( event -- event' ) "mp" <mark> (add-mark) ;
: mf ( event -- event' ) "mf" <mark> (add-mark) ;
: forte ( event -- event' ) "f" <mark> (add-mark) ;
: ff ( event -- event' ) "ff" <mark> (add-mark) ;
! sfz is a momentary accent, not a standing dynamic level.
: sfz ( event -- event' ) "sfz" <mark> (add-mark) ;

:: fingering ( event n -- event' )
    event "fingering" n <mark-value> (add-mark) ;

! Text marks: free text attached to an event, above or
! below the staff: c4 q "dolce" text-above , . The model
! stores the plain string as the mark value and the
! placement in the mark's placement slot; each projection
! escapes it (LilyPond ^\markup / _\markup, MusicXML
! direction/words with placement). A text mark built by
! hand with placement f renders above, as before.
<PRIVATE

:: (text-mark) ( event string placement -- event' )
    string string? string empty? not and
    [ "text mark needs a non-empty string" throw ] unless
    event "text" string placement mark boa (add-mark) ;

PRIVATE>

:: text-above ( event string -- event' )
    event string "above" (text-mark) ;

:: text-below ( event string -- event' )
    event string "below" (text-mark) ;

! Lyrics. A syllable attaches to a note or chord event as
! a mark of kind "lyric" whose value is a lyric-syllable
! (music.notation.model). The string carries the
! hyphenation/extender conventions of parse-lyric-text:
! "a-" begin, "-men" end, "-a-" middle, "la_" single with
! a melisma extender, "-a-_" middle with extender. lyric
! is verse 1; lyric-verse takes the verse number first:
! c4 q "a-" lyric 2 "b-" lyric-verse , . Writing a verse
! the event already carries replaces that verse's
! syllable in place, like a duration modifier. A lyric on
! a rest throws. lyric-extend adds the extender to the
! most recently written syllable of the event, the word
! form of the trailing "_" convention.
<PRIVATE

:: (set-lyric-mark) ( event mark -- event' )
    event >event :> event'
    event' rest-event?
    [ "lyric syllable on a rest" throw ] when
    event' marks>> [| old |
        old lyric-mark-verse mark lyric-mark-verse =
        old lyric-mark-verse and
    ] find drop :> index
    index [
        event' marks>> clone dup mark index rot set-nth
        event' swap >>marks
    ] [ event' mark (add-mark) ] if ;

PRIVATE>

:: lyric-verse ( event verse string -- event' )
    string parse-lyric-text :> extend :> syllabic :> text
    event verse text syllabic extend make-lyric-mark
    (set-lyric-mark) ;

:: lyric ( event string -- event' ) event 1 string lyric-verse ;

:: lyric-extend ( event -- event' )
    event >event :> event'
    event' rest-event?
    [ "lyric syllable on a rest" throw ] when
    event' marks>> [ lyric-mark? ] find-last drop :> index
    index [
        index event' marks>> nth :> mark
        mark value>> valid-lyric-syllable?
        [ "invalid lyric syllable" throw ] unless
        event' marks>> clone
        dup mark clone
        mark value>> clone t >>extend >>value
        index rot set-nth
        event' swap >>marks
    ] [ "lyric-extend with no lyric syllable" throw ] if ;

! Tempo marks. metronome takes the beat value (fraction
! of a whole note) and its bpm: c4 q 1/4 72 metronome ,
! is quarter = 72, 3/8 72 a dotted-quarter beat.
! ritardando-start / accelerando-start take a target
! quarter-note bpm and span to their -end mark on a later
! event; ritardando / accelerando alone start a span with
! the performance layer's default target (3/4 / 4/3 of
! the tempo at the start). a-tempo restores the last
! metronome tempo (or the export's bpm argument). Tempo
! is score-wide: declare it in any one voice; identical
! declarations merge, conflicting ones are an error in
! MIDI export. A metronome or a-tempo mark closes an
! open ritardando/accelerando span.
:: metronome ( event beat-duration bpm -- event' )
    beat-duration bpm 2array dup valid-metronome-value?
    [ "invalid metronome mark" throw ] unless
    event "metronome" rot <mark-value> (add-mark) ;

:: ritardando-start ( event target-bpm -- event' )
    target-bpm valid-bpm?
    [ "invalid ritardando target" throw ] unless
    event "ritardando-start" target-bpm <mark-value>
    (add-mark) ;

: ritardando ( event -- event' )
    "ritardando-start" <mark> (add-mark) ;

: ritardando-end ( event -- event' )
    "ritardando-end" <mark> (add-mark) ;

:: accelerando-start ( event target-bpm -- event' )
    target-bpm valid-bpm?
    [ "invalid accelerando target" throw ] unless
    event "accelerando-start" target-bpm <mark-value>
    (add-mark) ;

: accelerando ( event -- event' )
    "accelerando-start" <mark> (add-mark) ;

: accelerando-end ( event -- event' )
    "accelerando-end" <mark> (add-mark) ;

: a-tempo ( event -- event' )
    "a-tempo" <mark> (add-mark) ;

! Ottava spans. The model pitch is always the sounding pitch;
! engraving shifts the display: level 1 is 8va (written an
! octave lower), -1 is 8vb, 2 is 15ma. The event carrying
! ottava-end is outside the span. A second ottava-start inside
! an open span changes the level; each start still needs its
! own ottava-end (spans-valid? counts them).
:: ottava-start ( event n -- event' )
    event "ottava-start" n <mark-value> (add-mark) ;
: ottava-up ( event -- event' ) 1 ottava-start ;
: ottava-down ( event -- event' ) -1 ottava-start ;
: ottava-end ( event -- event' ) "ottava-end" <mark> (add-mark) ;

! --- containers ---

<PRIVATE

: >head ( item -- head )
    {
        { [ dup note-head? ] [ ] }
        { [ dup percussion-head? ] [ ] }
        { [ dup pitch? ] [ { } note-head boa ] }
        { [ dup note-event? ] [ [ pitch>> ] [ marks>> ] bi note-head boa ] }
        { [ dup chord-event? ]
          [ heads>> dup length 1 =
            [ first ] [ "chord head is not a single head" throw ]
            if ] }
    } cond ;

PRIVATE>

! chord: collect pitches (or tied/marked notes) into one event
! sharing a duration: [ c4 , e4 tie , g4 , ] cmn-raw chord q
! Lyric syllables written on a head move to the chord
! event, where lyrics belong: [ c4 "a" lyric , e4 , ]
! cmn-raw chord q sings "a" on the chord.
:: chord ( seq -- chord-event )
    seq [ >head ] map :> heads
    heads [| head |
        head clone
        head marks>> [ lyric-mark? not ] filter >>marks
    ] map f
    heads [ marks>> lyric-marks ] map concat
    chord-event boa ;

: triplet ( seq -- tuplet-group ) 2/3 "3/2" tuplet-group boa ;
: quintuplet ( seq -- tuplet-group ) 4/5 "5/4" tuplet-group boa ;
: tuplet ( seq scale label -- tuplet-group ) tuplet-group boa ;

! repeat-volta takes three quotations: body, first ending,
! second ending.
:: repeat-volta ( body alt1 alt2 -- repeat-section )
    body cmn-raw
    alt1 cmn-raw alt2 cmn-raw 2array
    repeat-section boa ;

:: repeat-twice ( body -- repeat-section )
    body cmn-raw { { } { } } repeat-section boa ;

! repeat-times is the plain repeat of any count:
! [ c4 q , barline , d4 q , ] 3 repeat-times , plays the
! body three times (k empty alternatives, as repeat-twice
! encodes two).
:: repeat-times ( body n -- repeat-section )
    n dup integer? [ 1 >= ] [ drop f ] if
    [ "repeat-times needs a positive count" throw ] unless
    body cmn-raw n [ { } ] replicate repeat-section boa ;

! repeat-endings is the general volta: a body quotation
! and a sequence of ending quotations, one per playing:
! [ c4 q , ] { [ d4 q , ] [ e4 q , ] [ f4 q , ] }
! repeat-endings , . repeat-volta is the two-ending case.
:: repeat-endings ( body alternatives -- repeat-section )
    body cmn-raw
    alternatives [ cmn-raw ] map
    repeat-section boa ;

: barline ( -- barline-marker ) barline-marker new ;

! key-change declares a new key signature from the bar it
! stands at the head of: [ ... , barline , a3 "major"
! key-change , cis5 q , ... ] voice. It must sit at a bar
! boundary (start of the stream or right after barline).
! Engraving and accidental display follow the new signature
! from that bar on; pitch ratios and the tonic/tuning context
! are untouched -- a key-signature change is a notation event,
! not a tonic shift. Only the tonic spelling matters.
: key-change ( tonic mode -- marker ) key-change-marker boa ;

! time-change declares a new meter from the bar it heads:
! [ ... , barline , 3 4 time-change , c4 q , ... ] voice.
! Meter is score-wide: voices that declare a change at the
! same bar must agree, and engraving/MIDI take it from any
! voice. Bar totals are not re-checked by authoring; see
! voice-bars-valid? / score-bars-valid? in the model.
:: time-change ( beats beat-type -- marker )
    beats beat-type 2array check-time-signature
    time-change-marker boa ;

! clef-change declares a new clef for this staff. At a
! bar boundary ("bass" clef-change , right after barline
! or at the stream head) it heads the bar and folds into
! the bar attributes, as before; inside a bar it stays
! in the event sequence at its position, a mid-bar clef
! change: g3 s , "treble" clef-change , g4 s , . Clef is
! per staff: other staves keep theirs, voices of one
! staff must agree at a bar, and a mid-bar change is
! declared in one voice of the staff (it prints there).
! Any non-empty name is stored; LilyPond passes it
! through, MusicXML knows
! treble/bass/alto/tenor/soprano/mezzo-soprano/baritone.
: clef-change ( clef -- marker )
    check-clef clef-change-marker boa ;

! staff-change moves this voice to another staff of its
! staff group from that point on (cross-staff voice):
! 1 staff-change , engraves the following events on the
! group's second staff (0-based index into the group's
! staves), 0 staff-change , moves back. The voice stays
! one voice -- sounding, ties and spans continue across
! the move -- and the marker may stand anywhere in the
! stream, at a bar head or mid-bar. The target must
! exist in the group (validate-score checks; projections
! throw). A following clef-change applies to the staff
! the voice is then on.
: staff-change ( staff -- marker )
    check-staff-index staff-change-marker boa ;

! Jump signs (D.C./D.S./Coda/Fine) are stream markers
! folded into the attributes of their bar, like the
! -change markers. segno and coda head their bar:
! [ ... , barline , segno , d4 q , ... ] voice. fine,
! to-coda and the four instructions tail theirs:
! [ c4 q , fine , barline , ... , g4 q , dc-al-fine , ]
! voice. A tail sign right after a barline tails the bar
! before it, so a final barline may precede dc-al-fine.
! One instruction per score; sounding jumps back once
! and does not re-take internal repeats on the way
! (jump-performance-plan in the model). Declare the
! signs in any or all voices; identical declarations
! merge and the plan governs every voice.
: segno ( -- marker ) "segno" jump-marker boa ;
: coda ( -- marker ) "coda" jump-marker boa ;
: fine ( -- marker ) "fine" jump-marker boa ;
: to-coda ( -- marker ) "to-coda" jump-marker boa ;
: dc-al-fine ( -- marker ) "dc-al-fine" jump-marker boa ;
: dc-al-coda ( -- marker ) "dc-al-coda" jump-marker boa ;
: ds-al-fine ( -- marker ) "ds-al-fine" jump-marker boa ;
: ds-al-coda ( -- marker ) "ds-al-coda" jump-marker boa ;

! --- normalization ---
! Duration inheritance: an event with no explicit duration takes
! the most recent explicit one. Nested groups inherit at entry;
! changes inside do not leak out. Barlines do not reset.

<PRIVATE

DEFER: (normalize-events)

:: (normalize-event) ( event inherited -- event' inherited' )
    {
        { [ event pitch? ]
          [ event inherited { } note-event boa inherited ] }
        { [ event percussion-head? ]
          [ event 1array inherited { } chord-event boa
            inherited ] }
        { [ event note-event? event chord-event? or
            event rest-event? or ]
          [ event duration>> [
                event clone event duration>>
            ] [
                event clone inherited >>duration inherited
            ] if ] }
        { [ event tuplet-group? ]
          [ event clone
            event events>> inherited (normalize-events) drop
            >>events inherited ] }
        { [ event repeat-section? ]
          [ event clone
            event body>> inherited (normalize-events) drop >>body
            dup alternatives>>
            [ inherited (normalize-events) drop ] map >>alternatives
            inherited ] }
        [ event inherited ]
    } cond ;

:: (normalize-step) ( state event -- state' )
    state first2 :> inherited :> done
    event inherited (normalize-event) :> next :> event'
    done event' suffix next 2array ;

:: (normalize-events) ( events inherited -- events' inherited' )
    events { } inherited 2array [ (normalize-step) ] reduce first2 ;

PRIVATE>

: normalize ( events -- events' )
    1/4 (normalize-events) drop ;

: cmn ( quot: ( -- ) -- events ) cmn-raw normalize ; inline

! --- bars, voices, staves, scores ---

<PRIVATE

! Fold state is { bars current pending }: a change marker
! (key/time/clef) at a bar boundary records into the pending
! attributes assoc, which the next bar carries. A second
! marker of the same kind at one boundary replaces the
! first; different kinds accumulate, so key, meter and
! clef can all change at one barline.
:: (make-bar) ( events pending -- bar )
    events pending dup assoc-empty? [ drop f ] [ clone ] if
    bar boa ;

: (change-marker?) ( event -- ? )
    dup key-change-marker? swap dup time-change-marker?
    swap clef-change-marker? or or ;

: (change-name) ( event -- string )
    {
        { [ dup key-change-marker? ] [ drop "key-change" ] }
        { [ dup time-change-marker? ] [ drop "time-change" ] }
        [ drop "clef-change" ]
    } cond ;

:: (record-change) ( pending event -- pending )
    {
        { [ event key-change-marker? ]
          [ event tonic>> event mode>> key-signature boa
            "key" pending set-at ] }
        { [ event time-change-marker? ]
          [ event time>> check-time-signature
            "time" pending set-at ] }
        [ event clef>> check-clef "clef" pending set-at ]
    } cond pending ;

! Jump signs record into the pending attributes under
! "jumps", in authored order. Head signs (segno, coda)
! must head their bar; tail signs (fine, to-coda, the
! instructions) must tail theirs -- no event may follow
! one in the same bar. A tail sign right after a
! barline, with nothing pending for the next bar, tails
! the bar before it instead.
: (pending-jumps) ( pending -- kinds )
    "jumps" swap at { } or ;

: (pending-tail) ( pending -- kind/f )
    (pending-jumps) [ jump-tail-kind? ] find nip ;

:: (record-jump) ( pending event -- pending )
    pending (pending-jumps) >array event kind>> suffix
    "jumps" pending set-at pending ;

:: (fold-jump) ( bars current pending event -- state' )
    event kind>> :> kind
    kind jump-head-kind? [
        current empty? [
            kind " must be at a bar boundary" append throw
        ] unless
        pending (pending-tail) [
            kind " after a tail jump sign in the same bar"
            append throw
        ] when
        bars current pending event (record-jump) 3array
    ] [
        current empty? pending assoc-empty? and
        bars empty? not and [
            bars unclip-last :> last-bar :> rest
            rest last-bar kind bar-with-jump-marker suffix
            current pending 3array
        ] [
            bars current pending event (record-jump) 3array
        ] if
    ] if ;

:: (fold-step) ( state event -- state' )
    state first3 :> pending :> current :> bars
    {
        { [ event barline-marker? ]
          [ bars current pending (make-bar) suffix
            { } H{ } clone 3array ] }
        { [ event jump-marker? ]
          [ bars current pending event (fold-jump) ] }
        { [ event clef-change-marker? current empty? not and ]
          [ pending (pending-tail) dup [
                " must tail its bar; events follow it"
                append throw
            ] [ drop ] if
            bars current event suffix pending 3array ] }
        { [ event (change-marker?) ]
          [ current empty? [
                event (change-name)
                " must be at a bar boundary" append throw
            ] unless
            pending (pending-tail) [
                event (change-name)
                " after a tail jump sign in the same bar"
                append throw
            ] when
            bars current pending event (record-change) 3array ] }
        [ pending (pending-tail) dup [
              " must tail its bar; events follow it"
              append throw
          ] [ drop ] if
          bars current event suffix pending 3array ]
    } cond ;

:: (finish-bars) ( state -- bars )
    state first3 :> pending :> current :> bars
    current empty? [
        pending assoc-empty? not [
            { "key" "time" "clef" }
            [ pending key? ] find nip
            [ "-change" append ]
            [ pending (pending-jumps) first ] if*
            " with no following bar" append throw
        ] when
        bars empty? [ bars current pending (make-bar) suffix ]
        [ bars ] if
    ] [ bars current pending (make-bar) suffix ] if ;

PRIVATE>

: fold-bars ( events -- bars )
    { } { } H{ } clone 3array [ (fold-step) ] reduce
    (finish-bars) ;

! The -change-at words set a change taking effect at bar
! index of an already-built voice (programmatic
! counterparts of the authoring markers, for converted
! scores). The original voice is not mutated.
<PRIVATE

:: (change-at) ( voice index quot -- voice' )
    voice clone
    voice bars>> clone :> bars
    index bars nth quot call( bar -- bar' )
    index bars set-nth
    bars >>bars ;

PRIVATE>

:: key-change-at ( voice index tonic mode -- voice' )
    voice index
    [ tonic mode key-signature boa bar-with-key ] (change-at) ;

:: time-change-at ( voice index beats beat-type -- voice' )
    voice index
    [ beats beat-type 2array bar-with-time ] (change-at) ;

:: clef-change-at ( voice index clef -- voice' )
    voice index [ clef bar-with-clef ] (change-at) ;

! The -at-event words insert a marker into bar bar-index
! before its event-index-th event (event-index may equal
! the event count, appending at the bar's end), for
! converted scores whose changes land mid-bar. The
! original voice is not mutated.
<PRIVATE

:: (insert-marker-at) ( voice bar-index event-index marker -- voice' )
    voice bar-index [| bar |
        bar clone
        bar events>> length event-index >=
        event-index 0 >= and
        [ "event index out of range" throw ] unless
        bar events>> event-index head
        marker suffix
        bar events>> event-index tail append >>events
    ] (change-at) ;

PRIVATE>

:: clef-change-at-event ( voice bar-index event-index clef -- voice' )
    voice bar-index event-index
    clef check-clef clef-change-marker boa
    (insert-marker-at) ;

:: staff-change-at-event ( voice bar-index event-index staff -- voice' )
    voice bar-index event-index
    staff check-staff-index staff-change-marker boa
    (insert-marker-at) ;

! jump-marker-at declares a jump sign on bar index of a
! built voice (kind is a jump-kinds string); the
! original voice is not mutated.
:: jump-marker-at ( voice index kind -- voice' )
    voice index [ kind bar-with-jump-marker ] (change-at) ;

: voice ( quot: ( -- ) -- voice-part )
    cmn fold-bars f voice-part boa ; inline

: stem-up ( voice -- voice' ) clone "up" >>stem ;
: stem-down ( voice -- voice' ) clone "down" >>stem ;

! lyric-line assigns a sequence of syllable strings (the
! lyric conventions: "a-", "-men", "la_") to the notes of
! a voice in authored order, verse 1; lyric-line-verse
! takes the verse number. A bare "_" entry consumes one
! note without assigning a syllable: the untied melisma
! continuation (the previous syllable carries the "_"
! extender, e.g. { "la_" "_" "men" } over three notes).
! Rests, spacer rests, grace
! notes and markers take no syllable, and neither does a
! tied continuation (a note or chord whose predecessor
! ties into it; a chord counts as tied-from when the
! chord event or every head carries a tie). Tuplets are
! walked through; a repeat-section is walked body first,
! then each alternative in authored order. Fewer
! syllables than notes leaves the rest of the voice
! untouched; more syllables than assignable notes, or a
! target note already carrying that verse, throws. The
! original voice is not mutated.
<PRIVATE

:: (tie-out?) ( event -- ? )
    {
        { [ event note-event? ]
          [ event marks>> "tie" has-mark? ] }
        { [ event chord-event? ]
          [ event marks>> "tie" has-mark?
            event heads>> [ marks>> "tie" has-mark? ] all?
            event heads>> empty? not and or ] }
        [ f ]
    } cond ;

DEFER: (lyric-line-events)

:: (lyric-line-event) ( event verse syllables tied? -- event' syllables' tied?' )
    {
        { [ event tuplet-group? ]
          [ event events>> verse syllables tied?
            (lyric-line-events) :> tied?' :> syllables'
            event clone swap >>events syllables' tied?' ] }
        { [ event repeat-section? ]
          [ event body>> verse syllables tied?
            (lyric-line-events) :> tied1 :> rest! :> body
            tied1 :> tied1!
            event alternatives>> [| alt |
                alt verse rest tied1 (lyric-line-events)
                tied1! rest!
            ] map :> alternatives
            event clone body >>body
            alternatives >>alternatives rest tied1 ] }
        { [ event note-event? event chord-event? or
            event grace-event? not and ]
          [ tied? syllables empty? or [
                event syllables event (tie-out?)
            ] [ syllables first "_" = [
                event syllables rest event (tie-out?)
            ] [
                event event-lyric-marks
                [ lyric-mark-verse verse = ] any?
                [ "lyric-line target already carries that verse"
                  throw ] when
                event verse syllables first lyric-verse
                syllables rest event (tie-out?)
            ] if ] if ] }
        { [ event rest-event? ]
          [ event syllables f ] }
        [ event syllables tied? ]
    } cond ;

:: (lyric-line-events) ( events verse syllables tied? -- events' syllables' tied?' )
    syllables :> rest! tied? :> tied!
    events [| event |
        event verse rest tied (lyric-line-event)
        tied! rest!
    ] map rest tied ;

PRIVATE>

:: lyric-line-verse ( voice verse syllables -- voice' )
    verse dup integer? [ 0 > ] [ drop f ] if
    [ "lyric verse is not a positive integer" throw ] unless
    syllables :> rest! f :> tied!
    voice bars>> [| bar |
        bar events>> verse rest tied (lyric-line-events)
        tied! rest! :> events
        bar clone events >>events
    ] map :> bars
    rest empty?
    [ "more lyric syllables than assignable notes" throw ]
    unless
    bars voice stem>> voice-part boa ;

:: lyric-line ( voice syllables -- voice' )
    voice 1 syllables lyric-line-verse ;

: make-staff ( clef voices -- staff ) f f staff boa ;
: treble-staff ( voices -- staff ) "treble" swap make-staff ;
: bass-staff ( voices -- staff ) "bass" swap make-staff ;
: percussion-staff ( voices -- staff )
    "percussion" swap make-staff ;
! One-line percussion staff (single-line orchestral part).
: percussion-1-staff ( voices -- staff )
    "percussion-1" swap make-staff ;

! Staff groups engrave as one unit. piano-staff is the grand
! staff: \new PianoStaff << treble bass >>. A score's staves
! sequence may mix staff and staff-group values. A plain
! staff-group is one part (MusicXML: one part, several
! staves).
: make-staff-group ( kind staves -- staff-group )
    f f staff-group boa ;
: piano-staff ( staves -- staff-group )
    "PianoStaff" swap make-staff-group ;

! Ensemble groups bundle parts into one engraved system
! while each part stays its own part: bracket-group is the
! string-quartet form (bracket, barlines connected),
! brace-group the brace form, choir-group bracket without
! connected barlines (the hymn/choir form). Items are
! staves and staff-groups, and ensemble groups nest
! (orchestra sections inside the whole). named declares
! the group name, engraved as a bold section label clear
! of the part names inside; transposing inherits inward.
! make-ensemble-group is the general form: delimiter
! "bracket"/"brace"/f, barline? whether barlines connect.
:: make-ensemble-group ( items delimiter barline?
                         -- ensemble-group )
    delimiter dup f =
    swap { "bracket" "brace" } member? or
    [ "ensemble delimiter is not bracket, brace or f" throw ]
    unless
    barline? dup t = swap f = or
    [ "ensemble barline? is not a boolean" throw ] unless
    items length 2 >=
    [ "ensemble group bundles fewer than two items" throw ]
    unless
    barline? "StaffGroup" "ChoirStaff" ?
    items f f delimiter barline? ensemble-group boa ;

:: bracket-group ( items -- ensemble-group )
    items "bracket" t make-ensemble-group ;

:: brace-group ( items -- ensemble-group )
    items "brace" t make-ensemble-group ;

:: choir-group ( items -- ensemble-group )
    items "bracket" f make-ensemble-group ;

! named declares the part name of a staff or staff-group:
! [ c4 q , ] voice 1array treble-staff "Soprano" named.
! It prints as the instrument name (LilyPond
! instrumentName, MusicXML part-name) and is how part
! extraction finds the part by name. On an ensemble
! group it declares the section name instead: a bold
! section label in LilyPond, the MusicXML group-name,
! and how extraction finds the section. The original
! item is not mutated.
:: named ( item name -- item' )
    item dup staff? swap staff-group? or
    [ "named needs a staff or staff-group" throw ] unless
    name dup string? [ empty? not ] [ drop f ] if
    [ "part name is not a non-empty string" throw ] unless
    item clone name >>name ;

! Transposing instruments. transposing declares, on a
! staff or staff-group, the interval from written pitch to
! concert pitch; pitches and the score key stay as written
! (the authored key is the written key), sounding and MIDI
! apply the interval, and engraving declares it. On a
! staff-group every staff inside inherits it; a staff
! inside may redeclare the same interval but not a
! different one. The original item is not mutated.
!
! Preset ratios are chosen for consistency with the
! default triadic tuning table, whose degree 2 is the
! minor tone 10/9: the B-flat preset is a minor tone down
! (9/10), not the major tone 8/9 of the fifth-chain table,
! so a written D-major scale resolved under a D tonic
! sounds as exact C-major triadic ratios, and the written
! tonic's table ratio maps to the concert tonic's. The
! other presets are the canonical just intervals (minor
! third 6/5, perfect fifth 3/2, major sixth 5/3) inverted,
! which both tables agree on. A fifth-chain score that
! wants the major-tone B-flat declares it explicitly:
! -1 -2 8/9 interval boa transposing. Likewise a harmonic-
! seventh B-flat is -1 -2 7/8 interval boa. The interval
! is a fixed factor either way: comma deviation of the
! written pitch from the table is preserved in concert.
: b-flat-transposition ( -- interval ) -1 -2 9/10 interval boa ;
: a-transposition ( -- interval ) -2 -3 5/6 interval boa ;
: f-transposition ( -- interval ) -4 -7 2/3 interval boa ;
: e-flat-alto-transposition ( -- interval )
    -5 -9 3/5 interval boa ;
: b-flat-tenor-transposition ( -- interval )
    -8 -14 9/20 interval boa ;

:: transposing ( item interval -- item' )
    item dup staff? swap staff-group? or
    [ "transposing needs a staff or staff-group" throw ]
    unless
    item clone interval check-transposition >>transposition ;

! A score with defaults: C major, triadic tuning, A4 = 440,
! 4/4, no pickup, no header. Adjust with the score slot
! writers (>>tonic, >>mode, >>tuning-name, >>reference,
! >>time, >>partial, >>title, >>subtitle, >>composer,
! >>opus, >>paper, >>compress-rests?).
:: <score> ( staves -- score )
    28 0 spelled "major" "triadic" 440 { 4 4 } f staves
    f f f f f f f score boa ;

! pickup declares an anacrusis: the first bar lasts duration
! (a fraction of a whole note, e.g. 1/4) instead of a full bar.
:: pickup ( score duration -- score' )
    score clone duration >>partial ;

! Score header: title/subtitle/composer/opus are plain
! strings (escaped by each projection); paper is raw
! LilyPond paper-block contents passed through verbatim,
! e.g. "#(set-paper-size \"a4\")" score-paper. Each returns
! a clone; unset header slots emit nothing anywhere. Part
! extraction puts the part name in the subtitle.
:: score-title ( score title -- score' )
    score clone title >>title ;

:: score-subtitle ( score subtitle -- score' )
    score clone subtitle >>subtitle ;

:: score-composer ( score composer -- score' )
    score clone composer >>composer ;

:: score-opus ( score opus -- score' )
    score clone opus >>opus ;

:: score-paper ( score paper -- score' )
    score clone paper >>paper ;

! score-compress-rests asks the LilyPond projection to
! merge consecutive whole-bar rests into counted
! multi-measure rests (R1*4). Part extraction sets it;
! the model bars stay one rest per bar.
:: score-compress-rests ( score -- score' )
    score clone t >>compress-rests? ;

! score-swing sets the swing ratio: the first eighth of
! each beat's pair takes this share of the beat in
! performance (2/3 triplet swing, 3/4 dotted swing, 1/2
! straight). Notation is unchanged; only the MIDI
! performance layer (and audio rendered from it) delays
! the offbeat eighth. Throws outside [1/2, 1).
:: score-swing ( score ratio -- score' )
    ratio dup rational?
    [ dup 1/2 >= swap 1 < and ] [ drop f ] if
    [ "swing ratio must be a rational in [1/2, 1)" throw ]
    unless
    score clone ratio >>swing ;
