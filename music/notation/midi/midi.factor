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
! sounding projection. Dynamics and articulations are ignored
! (fixed velocity), like >sounding; they belong to a future
! performance layer.
USING: accessors arrays assocs byte-arrays combinators
       generalizations io.encodings.binary io.files kernel locals math
       math.functions math.order music.notation.model
       music.notation.sounding music.notation.tuning
       sequences sets sorting vectors ;
IN: music.notation.midi

CONSTANT: midi-ppq 960
CONSTANT: default-tempo 112
CONSTANT: default-velocity 80

! Bend range in semitones, set explicitly by RPN on every used
! channel. Deviation from the nearest note is at most 50 cents,
! so +-2 semitones is ample; 14-bit resolution is then
! 400/16384 = 0.024 cents per step.
CONSTANT: bend-range 2

<PRIVATE

TUPLE: midi-note onset end note bend channel voice bend? ;
TUPLE: channel-state bend active bend-tick ;
TUPLE: track-event tick order bytes ;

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

:: (sounding>note) ( event score voice -- note )
    event first3 :> beats :> ratio :> onset
    ratio score (midi-float) (float>note-bend) :> bend :> note
    onset (ticks) onset beats + (ticks) note bend f voice f
    midi-note boa ;

:: (voice-notes) ( score voice index -- notes )
    voice >sounding
    [ score index (sounding>note) ] map ;

:: (all-notes) ( score -- notes )
    score (score-voices) [| voice index |
        score voice index (voice-notes)
    ] map-index concat
    [ [ onset>> ] [ voice>> ] [ note>> ] tri 3array ] sort-by ;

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
    0x90 channel (status) note note>> default-velocity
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

! Expanded bar duration in beats (repeats play every
! alternative), for key-change tick positions.
DEFER: (expanded-beats)

:: (event-beats) ( event -- beats )
    {
        { [ event grace-event? ] [ 0 ] }
        { [ event tuplet-group? ]
          [ event events>> [ (event-beats) ] map sum
            event scale>> * ] }
        { [ event repeat-section? ]
          [ event body>> [ (event-beats) ] map sum :> body
            event alternatives>>
            [ [ (event-beats) ] map sum body + ] map sum ] }
        { [ event note-event? event chord-event? or
            event rest-event? or ]
          [ event duration>> 4 * ] }
        [ 0 ]
    } cond ;

! Key changes from every voice as { tick key } pairs,
! deduplicated by tick; voices must agree at a tick.
:: (key-changes) ( score -- pairs )
    H{ } clone :> table
    score (score-voices) [| voice |
        0 :> onset!
        voice bars>> [| bar |
            bar bar-key :> key
            key [
                onset (ticks) :> tick
                tick table at :> existing
                existing [
                    existing key key=?
                    [ "conflicting key changes" throw ] unless
                ] [ key tick table set-at ] if
            ] when
            onset bar events>> [ (event-beats) ] map sum +
            onset!
        ] each
    ] each
    table >alist [ first ] sort-by ;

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

:: (conductor-events) ( score bpm channels -- events )
    0 0 bpm (tempo-bytes) track-event boa
    0 1 score time>> (time-sig-bytes) track-event boa
    0 2 score score-key (key-sig-bytes) track-event boa
    3array
    score (key-changes) [| pair |
        pair first 3 pair second (key-sig-bytes)
        track-event boa
    ] map append
    channels [ (channel-setup) ] map concat append ;

: (header) ( ntracks -- bytes )
    B{ 77 84 104 100 } 6 u32be append
    1 u16be append swap u16be append midi-ppq u16be append ;

PRIVATE>

! One track per voice (staff groups flatten to their voices),
! preceded by a conductor track with tempo, time and key
! signatures and per-channel bend-range setup.
:: score>midi-bytes ( score bpm -- bytes )
    score (all-notes) (allocate-channels) :> notes
    notes [ channel>> ] map members sort :> channels
    score (score-voices) length :> nvoices
    nvoices 1 + (header) :> acc!
    acc B{ 77 84 114 107 }
    score bpm channels (conductor-events) (track-data)
    (chunk) append acc!
    nvoices <iota> [| voice |
        acc B{ 77 84 114 107 }
        notes [ voice>> voice = ] filter
        [ (note-events) ] map concat (track-data)
        (chunk) append acc!
    ] each
    acc ;

: >midi-bytes ( score -- byte-array )
    default-tempo score>midi-bytes ;

: write-midi-file-with ( score bpm path -- )
    [ score>midi-bytes ] dip binary set-file-contents ;

: write-midi-file ( score path -- )
    [ >midi-bytes ] dip binary set-file-contents ;
