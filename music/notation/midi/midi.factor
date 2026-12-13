! Factor Music Words -- MIDI export with just-intonation bend.
!
! Writes a score as a Standard MIDI File (format 1) whose notes
! sound at their exact just-intonation ratios: each note goes to
! the nearest MIDI note number, and a 14-bit pitch bend on its
! channel realizes the remaining cents deviation. Simultaneous
! notes needing different bends are spread over a pool of
! channels (all but the drum channel 10, 1-based); a channel is
! reused once its notes have ended, or shared while sounding
! only when the bend already matches.
!
! The absolute anchor follows NOTATION-DESIGN.md: the score's
! reference slot is the frequency of A4 (default 440), and
! freq(note) = reference * ratio(note) / ratio(A4), where
! ratio(A4) is resolved from the score's tonic and tuning table.
! So in A minor triadic, A4 sounds exactly at the reference and
! C4 (ratio 1) sounds 264 Hz, about +16 cents: the tonic, not
! C, is what the anchor pins.
!
! Repeats expand and grace notes are excluded, as in the
! sounding projection. A D.C./D.S. jump expands through
! the model's score-wide performance plan (jump back
! once, stop at Fine or jump to the coda; internal
! repeats not re-taken on the jumped-back pass, coda
! repeats taken), in the note walk and in the conductor
! track's key/meter change positions alike. Expression
! state (dynamics, hairpins, pedal) carries across the
! jump in playing order.
!
! Performance layer (on by default; score>midi-bytes-with
! with f restores the plain fixed-velocity export). The
! sounding projection still ignores expression marks; MIDI
! export is the audible projection, so it realizes them:
!
! - Dynamics set the standing velocity of their voice:
!   pp 32, p 48, mp 64, mf 80, f 96, ff 112. The default
!   velocity 80 is mf, so an unmarked score exports
!   byte-identically to the plain export.
! - A cresc/dim hairpin interpolates velocity linearly in
!   time from the standing velocity at its start to the
!   next dynamic (which closes it), or, if it ends with
!   cresc-end/dim-end or is left open, to one dynamic step
!   (16) up or down, which then stands. sfz closes a
!   hairpin at its boosted velocity but does not stand.
! - accent adds 16, marcato 24, sfz 32 to the note's
!   velocity (clamped to 1..127); sfz is momentary.
! - staccato halves the sounding duration; the onset and
!   the following onsets do not move. A fermata on the same
!   event overrides staccato.
! - fermata stretches its event to fermata-factor (2)
!   times its notated duration. The extra time is inserted
!   score-wide: every later onset shifts, notes sounding
!   through the fermata are held longer, and pedal and
!   key-change times shift with them, so staves stay in
!   sync even when only one voice carries the mark.
!   Fermatas at the same onset in several voices insert
!   the extra time once (the largest).
! - pedal-start/pedal-end become sustain CC64 (127/0).
!   The pedal is global: marks from all voices merge, and
!   each event is sent on every used channel (notes are
!   spread over the channel pool for pitch bend, so one
!   channel would not sustain them all). A pedal left open
!   at the end of its voice is released there.
!
! Marks on grace notes are ignored with the grace notes.
! Dynamics, hairpins, pedal and fermata may sit on a note,
! a chord (or any of its heads), or a rest.
USING: accessors arrays assocs byte-arrays combinators
       generalizations io.encodings.binary io.files kernel locals math
       math.functions math.order music.notation.model
       music.notation.tuning sequences sets sorting vectors ;
IN: music.notation.midi

CONSTANT: midi-ppq 960
CONSTANT: default-tempo 112
CONSTANT: default-velocity 80

! Standing velocity per dynamic mark; default-velocity is mf.
CONSTANT: dynamic-velocities
    H{ { "pp" 32 } { "p" 48 } { "mp" 64 }
       { "mf" 80 } { "f" 96 } { "ff" 112 } }
CONSTANT: accent-boost 16
CONSTANT: marcato-boost 24
CONSTANT: sfz-boost 32
! Hairpin target step when no dynamic closes the hairpin.
CONSTANT: hairpin-step 16
CONSTANT: staccato-factor 1/2
CONSTANT: fermata-factor 2

: dynamic-velocity ( kind -- velocity/f )
    dynamic-velocities at ;

! Bend range in semitones, set explicitly by RPN on every used
! channel. Deviation from the nearest note is at most 50 cents,
! so +-2 semitones is ample; 14-bit resolution is then
! 400/16384 = 0.024 cents per step.
CONSTANT: bend-range 2

<PRIVATE

TUPLE: midi-note onset end note bend channel voice bend? velocity ;
TUPLE: channel-state bend active bend-tick ;
TUPLE: track-event tick order bytes ;
! Performance walk intermediates, in exact rational beats.
! perf-note velocity starts as the standing velocity and is
! resolved (hairpin interpolation, then boost) when the
! voice walk finishes; beats is the merged sounding length.
TUPLE: perf-note onset beats ratio velocity boost staccato? voice ;
TUPLE: hairpin-span
    start-onset start-velocity end-onset end-velocity kind ;
! repeats? is f on the jumped-back pass of a D.C./D.S.
TUPLE: perf-state
    onset notes pending velocity hairpin hairpins pedals
    fermatas voice performance? repeats? ;

CONSTANT: channel-pool
    { 0 1 2 3 4 5 6 7 8 10 11 12 13 14 15 }

: clamp ( x lo hi -- y ) [ max ] dip min ;

:: u16be ( n -- bytes )
    n -8 shift 255 bitand n 255 bitand 2array >byte-array ;

:: u32be ( n -- bytes )
    n -24 shift 255 bitand n -16 shift 255 bitand
    n -8 shift 255 bitand n 255 bitand 4array >byte-array ;

PRIVATE>

! Variable-length quantity: 7 bits per byte, most significant
! group first, high bit set on all but the last byte.
:: >vlq ( n -- byte-array )
    n 0 < [ "negative VLQ" throw ] when
    n 127 bitand 1array :> acc!
    n -7 shift :> m!
    [ m 0 > ] [
        acc m 127 bitand 128 + prefix acc!
        m -7 shift m!
    ] while
    acc >byte-array ;

! Cents deviation from a note number to a 14-bit bend value,
! center 8192, clamped to the +-2 semitone range.
: cents>bend ( cents -- bend )
    -200 200 clamp 200 / 8192 * round >integer 8192 + 0 16383 clamp ;

<PRIVATE

:: (float>note-bend) ( x -- note bend )
    x round >integer :> note
    note 0 127 between? [ "pitch out of MIDI range" throw ] unless
    note x note - 100 * cents>bend ;

PRIVATE>

! Nearest note and bend for a ratio measured from C4 = 1 exactly
! (note 60, bend 8192). Score export additionally shifts by the
! reference anchor; see the file header.
: ratio>note-bend ( ratio -- note bend )
    >float log 2 log / 12 * 60 + (float>note-bend) ;

<PRIVATE

! --- score structure ---

: (item-voices) ( item -- voices )
    dup staff-group?
    [ staves>> [ voices>> ] map concat ] [ voices>> ] if ;

: (score-voices) ( score -- voices )
    staves>> [ (item-voices) ] map concat ;

: (tuning-assoc) ( name -- assoc )
    {
        { "triadic" [ triadic-tuning ] }
        { "fifth-chain" [ fifth-chain-tuning ] }
        [ "unknown tuning-name" throw ]
    } case ;

! ratio(A4) under the score's tonic/tuning context.
:: (a4-ratio) ( score -- ratio )
    score tonic>> [
        score tuning-name>> (tuning-assoc) [
            33 9 spelled ratio>>
        ] with-tuning
    ] with-tonic ;

! freq = reference * ratio / ratio(A4); in MIDI-float terms
! 69 + 12*log2(ratio/a4-ratio) + 12*log2(reference/440).
:: (midi-float) ( ratio score -- x )
    ratio score (a4-ratio) / >float log 2 log / 12 *
    score reference>> 440 / >float log 2 log / 12 * + 69 + ;

! Exact rational beats to ticks, rounded to nearest. At 960 ppq
! triplets, quintuplets and 64ths are exact; septuplets and the
! like round, by at most half a tick.
: (ticks) ( beats -- n ) midi-ppq * round >integer ;

! --- performance walk ---
! Mirrors the sounding projection (ties merge per ratio,
! tuplets scale, grace notes excluded, repeats expand) and
! additionally reads the expression marks. With performance?
! false every mark is ignored, giving the plain export.
! Fermatas do not advance the walk clock; they are recorded
! as { onset extra-beats } and applied score-wide later.
! Pedals are recorded as { onset on? }.

:: <perf-state> ( voice performance? -- state )
    0 V{ } clone H{ } clone default-velocity f
    V{ } clone V{ } clone V{ } clone voice performance? t
    perf-state boa ;

: (clamp-velocity) ( velocity -- velocity' ) 1 127 clamp ;

! Close the open hairpin at the current onset. standing?
! makes the target the voice's standing velocity (a dynamic
! or a stepped hairpin end); sfz closes without standing.
:: (close-hairpin) ( state end-velocity standing? -- )
    state hairpin>> [| span |
        span state onset>> >>end-onset
        end-velocity (clamp-velocity) >>end-velocity drop
        span state hairpins>> push
        state f >>hairpin drop
        standing? [
            state end-velocity (clamp-velocity) >>velocity drop
        ] when
    ] when* ;

:: (hairpin-stepped-velocity) ( span -- velocity )
    span start-velocity>>
    span kind>> "cresc" = hairpin-step hairpin-step neg ? + ;

:: (close-hairpin-stepped) ( state -- )
    state hairpin>> :> span
    span [
        state span (hairpin-stepped-velocity) t (close-hairpin)
    ] when ;

: (dynamic-mark) ( marks -- kind/f )
    [ kind>> dynamic-velocity ] find nip
    [ kind>> ] [ f ] if* ;

:: (mark-boost) ( marks -- boost )
    marks "marcato" has-mark? [ marcato-boost ]
    [ marks "accent" has-mark? [ accent-boost ] [ 0 ] if ] if
    marks "sfz" has-mark? [ sfz-boost + ] when ;

! Mark order within one event is fixed, not authoring order:
! dynamic (or sfz) closes a hairpin, hairpin-end closes
! stepped, hairpin-start opens, pedal-end precedes
! pedal-start (a pedal change), fermata records its extra.
:: (process-dynamic) ( state marks -- )
    marks (dynamic-mark) :> dynamic
    dynamic [
        state dynamic dynamic-velocity t (close-hairpin)
        state dynamic dynamic-velocity >>velocity drop
    ] [
        marks "sfz" has-mark? [
            state state velocity>> sfz-boost + f (close-hairpin)
        ] when
    ] if ;

:: (process-hairpin) ( state marks -- )
    marks "cresc-end" has-mark?
    marks "dim-end" has-mark? or
    [ state (close-hairpin-stepped) ] when
    marks "cresc-start" has-mark?
    marks "dim-start" has-mark? or [
        state (close-hairpin-stepped)
        state state onset>> state velocity>> f f
        marks "cresc-start" has-mark? "cresc" "dim" ?
        hairpin-span boa >>hairpin drop
    ] when ;

:: (process-pedal-fermata) ( state marks beats -- )
    marks "pedal-end" has-mark?
    [ state onset>> f 2array state pedals>> push ] when
    marks "pedal-start" has-mark?
    [ state onset>> t 2array state pedals>> push ] when
    marks "fermata" has-mark? [
        state onset>> beats fermata-factor 1 - * 2array
        state fermatas>> push
    ] when ;

:: (process-marks) ( state marks beats -- )
    state performance?>> [
        state marks (process-dynamic)
        state marks (process-hairpin)
        state marks beats (process-pedal-fermata)
    ] when ;

! Record one sounding pitch, extending a pending tie of the
! same ratio as in the sounding projection. A staccato mark
! on any segment shortens the merged note.
:: (sound-pitch) ( state ratio beats boost staccato? tied? -- )
    ratio state pending>> at [
        :> index
        index state notes>> nth :> note
        note note beats>> beats + >>beats drop
        staccato? [ note t >>staccato? drop ] when
        ratio state pending>> delete-at
        tied? [ index ratio state pending>> set-at ] when
    ] [
        state onset>> beats ratio state velocity>> boost
        staccato? state voice>> perf-note boa
        state notes>> push
        tied? [
            state notes>> length 1 - ratio
            state pending>> set-at
        ] when
    ] if* ;

:: (beats) ( event scale -- beats )
    event duration>> 4 * scale * ;

! Boost and staccato for one head, from its combined marks;
! both vanish in the plain export, and a fermata anywhere
! on the event overrides staccato.
:: (head-performance) ( state marks fermata? -- boost staccato? )
    state performance?>> [ marks (mark-boost) ] [ 0 ] if
    state performance?>> marks "staccato" has-mark? and
    fermata? not and ;

DEFER: (perf-events)

:: (perf-event) ( state event scale -- )
    {
        { [ event grace-event? ] [ ] }
        { [ event note-event? ]
          [ event scale (beats) :> beats
            state event marks>> beats (process-marks)
            state event marks>>
            event marks>> "fermata" has-mark?
            (head-performance) :> staccato? :> boost
            state event pitch>> ratio>> beats boost staccato?
            event marks>> "tie" has-mark? (sound-pitch)
            state state onset>> beats + >>onset drop ] }
        { [ event chord-event? ]
          [ event scale (beats) :> beats
            event marks>>
            event heads>> [ marks>> ] map concat append :> marks
            state marks beats (process-marks)
            event heads>> [| head |
                head marks>> event marks>> append :> head-marks
                state head-marks marks "fermata" has-mark?
                (head-performance) :> staccato? :> boost
                state head pitch>> ratio>> beats boost staccato?
                head marks>> "tie" has-mark?
                event marks>> "tie" has-mark? or (sound-pitch)
            ] each
            state state onset>> beats + >>onset drop ] }
        { [ event rest-event? ]
          [ event scale (beats) :> beats
            state event marks>> beats (process-marks)
            state state onset>> beats + >>onset drop ] }
        { [ event tuplet-group? ]
          [ state event events>> scale event scale>> *
            (perf-events) ] }
        { [ event repeat-section? ]
          [ state repeats?>> [
                event alternatives>> [| alt |
                    state event body>> alt append scale
                    (perf-events)
                ] each
            ] [
                state event body>>
                event alternatives>> dup empty?
                [ drop { } ] [ last ] if append
                scale (perf-events)
            ] if ] }
        [ ]
    } cond ;

:: (perf-events) ( state events scale -- )
    events [| event | state event scale (perf-event) ] each ;

! Linear interpolation in time between the hairpin ends.
:: (hairpin-velocity) ( note span -- velocity )
    span start-velocity>>
    span end-velocity>> span start-velocity>> -
    note onset>> span start-onset>> - *
    span end-onset>> span start-onset>> - / + round >integer ;

:: (resolve-note-velocity) ( state note -- )
    state hairpins>> [| span |
        span start-onset>> note onset>> <=
        note onset>> span end-onset>> < and
    ] find nip :> span
    span [
        note note span (hairpin-velocity) >>velocity drop
    ] when
    note note velocity>> note boost>> + (clamp-velocity)
    >>velocity drop ;

! Close a hairpin left open at the voice end (stepped) and
! release a pedal left open there, then resolve velocities.
:: (finish-voice) ( state -- )
    state (close-hairpin-stepped)
    state pedals>> dup empty? not [ last second ] [ drop f ] if
    [ state onset>> f 2array state pedals>> push ] when
    state notes>> [| note |
        state note (resolve-note-velocity)
    ] each ;

:: (voice-performance) ( voice index performance? plan -- notes pedals fermatas )
    index performance? <perf-state> :> state
    plan [| entry |
        entry first voice bars>> ?nth [
            state entry second >>repeats? drop
            state swap events>> 1 (perf-events)
        ] when*
    ] each
    state (finish-voice)
    state notes>> >array state pedals>> >array
    state fermatas>> >array ;

:: (score-performance) ( score performance? -- notes pedals fermatas )
    score score-performance-plan :> plan
    score (score-voices) [| voice index |
        voice index performance? plan
        (voice-performance) 3array
    ] map-index :> results
    results [ first ] map concat
    results [ second ] map concat
    results [ third ] map concat ;

! Fermatas at one onset insert their extra time once.
:: (merge-fermatas) ( fermatas -- merged )
    H{ } clone :> table
    fermatas [| fermata |
        fermata first2 :> extra :> onset
        onset table at 0 or extra max onset table set-at
    ] each
    table >alist [ first ] sort-by ;

! Extra time inserted before an onset, and before an end:
! an end also takes the extra of a fermata it sounds
! through (fermata onset before the end), which is what
! holds the fermata note itself and any note spanning it.
:: (onset-shift) ( fermatas onset -- shift )
    fermatas [ first onset < ] filter [ second ] map sum ;

:: (end-shift) ( fermatas end -- shift )
    fermatas [ first end < ] filter [ second ] map sum ;

:: (perf-note>midi-note) ( note score fermatas -- midi-note )
    note ratio>> score (midi-float) (float>note-bend)
    :> bend :> note-number
    note onset>> :> raw-onset
    raw-onset fermatas raw-onset (onset-shift) + :> onset
    raw-onset note beats>>
    note staccato?>> [ staccato-factor * ] when + :> raw-end
    raw-end fermatas raw-end (end-shift) + :> end
    onset (ticks) :> onset-tick
    end (ticks) onset-tick 1 + max :> end-tick
    onset-tick end-tick note-number bend f note voice>> f
    note velocity>> midi-note boa ;

:: (all-notes) ( score performance? -- notes pedals fermatas )
    score performance? (score-performance)
    :> fermatas :> pedals :> perf-notes
    fermatas (merge-fermatas) :> merged
    perf-notes [| note |
        note score merged (perf-note>midi-note)
    ] map
    [ [ onset>> ] [ voice>> ] [ note>> ] tri 3array ] sort-by
    pedals merged ;

! --- channel allocation ---
! Active entries are { end-tick note bend start-tick }. A
! channel is preferred when its bend already matches and
! nothing sounding on it needs a different bend (sharing is
! then harmless), next when it is free, last when it must be
! stolen from a sounding note of another bend (only past 15
! simultaneous bends; the bend then detunes that note, a
! documented limit). A channel already sounding the same note
! number is avoided so note-offs stay unambiguous. Notes
! ending exactly at the onset still count as active, and a
! bend changed at this tick cannot be shared: tracks merge by
! tick with no order guarantee between them, so a bend change
! must never race a note-on on the same channel.

:: (prune) ( state tick -- )
    state state active>> [ first tick >= ] filter >>active drop ;

:: (channel-score) ( state note channel -- score )
    state active>> :> active
    active [ second note note>> = ] any? :> same-note?
    active [ third note bend>> = not ] any?
    state bend-tick>> note onset>> =
    active [ fourth note onset>> = ] any? and or :> conflict?
    state bend>> note bend>> = :> bend-matches?
    same-note? [ 3 ] [
        bend-matches? conflict? not and [ 0 ] [
            active empty? [ 1 ] [ 2 ] if
        ] if
    ] if
    active length channel 3array ;

:: (pick-channel) ( states note -- channel )
    channel-pool [| channel |
        channel states at note channel (channel-score)
        channel 2array
    ] map [ first ] sort-by first second ;

:: (allocate-note) ( states note -- )
    states values [ note onset>> (prune) ] each
    states note (pick-channel) :> channel
    note channel >>channel drop
    channel states at :> state
    note state bend>> note bend>> = not >>bend? drop
    state note bend>> >>bend drop
    note bend?>> [ state note onset>> >>bend-tick drop ] when
    note end>> note note>> note bend>> note onset>> 4array
    state active>> push ;

: (fresh-states) ( -- states )
    channel-pool [ 8192 V{ } clone -1 channel-state boa ]
    H{ } map>assoc ;

: (allocate-channels) ( notes -- notes )
    dup (fresh-states) swap [ dupd (allocate-note) ] each drop ;

! --- track encoding ---

: (status) ( base channel -- byte ) + ;

:: (note-events) ( note -- events )
    note channel>> :> channel
    note end>> 0
    0x80 channel (status) note note>> 0 3array >byte-array
    track-event boa
    note bend?>>
    [ note onset>> 1
      0xE0 channel (status)
      note bend>> 127 bitand note bend>> -7 shift 127 bitand
      3array >byte-array track-event boa ]
    [ f ] if
    note onset>> 2
    0x90 channel (status) note note>> note velocity>>
    3array >byte-array track-event boa
    3array sift ;

: (sort-events) ( events -- events' )
    [ [ tick>> ] [ order>> ] bi 2array ] sort-by ;

! Delta-time fold; end-of-track meta closes the track.
:: (track-data) ( events -- bytes )
    events (sort-events) :> sorted
    0 :> last! B{ } clone :> acc!
    sorted [| event |
        acc event tick>> last - >vlq append
        event bytes>> append acc!
        event tick>> last!
    ] each
    acc 0 >vlq append B{ 255 47 0 } append ;

:: (chunk) ( name data -- bytes )
    name data length u32be append data append ;

! --- conductor track ---

: (tempo-bytes) ( bpm -- bytes )
    60000000 swap / round >integer
    [ -16 shift ] [ -8 shift ] [ ] tri
    [ 255 bitand ] tri@ 3array
    B{ 255 81 3 } swap >byte-array append ;

: (time-sig-bytes) ( time -- bytes )
    first2 { 1 2 4 8 16 32 64 } index 24 8 4array
    B{ 255 88 4 } swap >byte-array append ;

:: (key-sig-bytes) ( key -- bytes )
    key key-fifths -7 7 clamp dup 0 < [ 256 + ] when
    key mode>> { "minor" "aeolian" } member? 1 0 ?
    2array B{ 255 89 2 } swap >byte-array append ;

! Performed bar duration in beats under the plan
! (repeats expanded, or suppressed on the jumped-back
! pass), for key/time-change tick positions.
DEFER: (expanded-beats)

:: (event-beats) ( event repeats? -- beats )
    {
        { [ event grace-event? ] [ 0 ] }
        { [ event tuplet-group? ]
          [ event events>> [ repeats? (event-beats) ] map sum
            event scale>> * ] }
        { [ event repeat-section? ]
          [ event body>> [ repeats? (event-beats) ] map sum
            :> body
            repeats? [
                event alternatives>>
                [ [ repeats? (event-beats) ] map sum body + ]
                map sum
            ] [
                body event alternatives>> dup empty?
                [ drop { } ] [ last ] if
                [ repeats? (event-beats) ] map sum +
            ] if ] }
        { [ event note-event? event chord-event? or
            event rest-event? or ]
          [ event duration>> 4 * ] }
        [ 0 ]
    } cond ;

! Bar-attribute changes (key or meter) from every voice
! as { beats value } pairs, deduplicated by onset; voices
! must agree at an onset, so a meter change declared in
! one staff only still lands, and conflicting declarations
! are an error. Beats, not ticks, so fermata shifts apply
! before tick conversion in the conductor track. Clef
! changes have no MIDI representation and are ignored.
:: (attribute-changes) ( score quot eq message -- pairs )
    H{ } clone :> table
    score score-performance-plan :> plan
    score (score-voices) [| voice |
        0 :> onset!
        plan [| entry |
            entry first voice bars>> ?nth [
                :> bar
                bar quot call( bar -- value/f ) :> value
                value [
                    onset table at :> existing
                    existing [
                        existing value eq call( a b -- ? )
                        [ message throw ] unless
                    ] [ value onset table set-at ] if
                ] when
                onset bar events>>
                [ entry second (event-beats) ] map sum +
                onset!
            ] when*
        ] each
    ] each
    table >alist [ first ] sort-by ;

: (key-changes) ( score -- pairs )
    [ bar-key ] [ key=? ] "conflicting key changes"
    (attribute-changes) ;

: (time-changes) ( score -- pairs )
    [ bar-time ] [ = ] "conflicting time changes"
    (attribute-changes) ;

! RPN pitch-bend range (+-2 semitones, 0 cents) and program 0,
! so playback does not depend on synth defaults.
:: (channel-setup) ( channel -- events )
    { { 101 0 } { 100 0 } }
    6 bend-range 2array suffix
    { { 38 0 } { 101 127 } { 100 127 } } append
    [| cc index |
        0 channel 10 * index + 10 +
        0xB0 channel (status) cc first2 3array >byte-array
        track-event boa
    ] map-index
    0 channel 10 * 19 + 0xC0 channel (status) 0 2array >byte-array
    track-event boa suffix ;

! Sustain pedal: merged { onset on? } marks from all
! voices, fermata-shifted, deduplicated, off before on at
! one tick, sent as CC64 on every used channel. Order
! 200/201 keeps tick-0 pedal events after channel setup.
:: (pedal-events) ( pedals fermatas channels -- events )
    pedals [| pedal |
        pedal first2 :> on? :> beats
        beats fermatas beats (onset-shift) + (ticks)
        on? 2array
    ] map members
    [ [ first ] [ second 1 0 ? ] bi 2array ] sort-by
    [| pedal |
        channels [| channel |
            pedal first pedal second 201 200 ?
            0xB0 channel (status) 64
            pedal second 127 0 ? 3array >byte-array
            track-event boa
        ] map
    ] map concat ;

:: (conductor-events) ( score bpm channels pedals fermatas -- events )
    0 0 bpm (tempo-bytes) track-event boa
    0 1 score time>> (time-sig-bytes) track-event boa
    0 2 score score-key (key-sig-bytes) track-event boa
    3array
    score (time-changes) [| pair |
        pair first dup fermatas swap (onset-shift) + (ticks)
        3 pair second (time-sig-bytes) track-event boa
    ] map append
    score (key-changes) [| pair |
        pair first dup fermatas swap (onset-shift) + (ticks)
        4 pair second (key-sig-bytes) track-event boa
    ] map append
    channels [ (channel-setup) ] map concat append
    pedals fermatas channels (pedal-events) append ;

: (header) ( ntracks -- bytes )
    B{ 77 84 104 100 } 6 u32be append
    1 u16be append swap u16be append midi-ppq u16be append ;

PRIVATE>

! One track per voice (staff groups flatten to their voices),
! preceded by a conductor track with tempo, time and key
! signatures, per-channel bend-range setup, and sustain
! pedal events. performance? realizes the expression marks
! (see the file header); f is the plain export at fixed
! velocity default-velocity, with no timing changes.
:: score>midi-bytes-with ( score bpm performance? -- bytes )
    score performance? (all-notes)
    :> fermatas :> pedals :> notes
    notes (allocate-channels) drop
    notes [ channel>> ] map members sort :> channels
    score (score-voices) length :> nvoices
    nvoices 1 + (header) :> acc!
    acc B{ 77 84 114 107 }
    score bpm channels pedals fermatas (conductor-events)
    (track-data) (chunk) append acc!
    nvoices <iota> [| voice |
        acc B{ 77 84 114 107 }
        notes [ voice>> voice = ] filter
        [ (note-events) ] map concat (track-data)
        (chunk) append acc!
    ] each
    acc ;

: score>midi-bytes ( score bpm -- bytes )
    t score>midi-bytes-with ;

: >midi-bytes ( score -- byte-array )
    default-tempo score>midi-bytes ;

: write-midi-file-with ( score bpm path -- )
    [ score>midi-bytes ] dip binary set-file-contents ;

: write-midi-file ( score path -- )
    [ >midi-bytes ] dip binary set-file-contents ;
