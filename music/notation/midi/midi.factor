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
! - Ornaments are realized on the beat (Baroque
!   convention): prall = main-upper-main, mordent =
!   main-lower-main, turn = upper-main-lower-main, each
!   short segment min(duration/4, a sixteenth) and the
!   remainder on the main pitch; trill alternates
!   upper-main in sixteenths (duration/4 segments on
!   notes shorter than a quarter, at least four
!   segments) and terminates lower-main. Neighbors are
!   diatonic, altered by the key signature in force at
!   the bar (bar-local accidentals do not carry into
!   the ornament), resolved through the score tuning
!   table with the main pitch's comma deviation
!   preserved. Arpeggio strums a chord bottom-to-top,
!   staggering heads by a 128th (30 ticks), capped so
!   the last head starts within the first half of the
!   chord; every head still ends with the chord. An
!   ornament on a tie continuation is not rearticulated,
!   and the final segment of an ornamented tied note
!   carries the tie. One ornament per head is realized
!   (prall, mordent, turn, trill in that priority);
!   arpeggio combines with a head ornament by shifting
!   its segments. Staccato scales the whole realization
!   to half duration; a fermata stretches only the
!   final segment.
! - Tempo marks drive the conductor track: metronome
!   sets the tempo (and the a-tempo home), ritardando /
!   accelerando spans interpolate the quarter-note bpm
!   linearly in beats to their target (default 3/4 /
!   4/3 of the starting tempo), sampled every beat,
!   and a-tempo restores the home tempo. The bpm
!   argument is the initial/home tempo until a
!   metronome mark. Tempo is score-wide; identical
!   declarations in several voices merge, conflicting
!   ones at one onset throw. Fermata extra time shifts
!   tempo points after it, as it shifts notes; the rit.
!   curve is sampled in written beats, so a fermata
!   inside a rit. pauses the curve.
!
! A transposing staff sounds at concert pitch: written
! ratios are multiplied by the staff's transposition
! interval ratio (group declarations inherited) before
! note/bend conversion, ornament neighbors included --
! neighbors are spelled in written space (written key
! signature, tuning table) and then shifted by the same
! interval, so the realization is concert-consistent.
! The A4 anchor is unchanged: ratio(A4) resolves under
! the score's authored (written) tonic, which is what
! makes a B-flat clarinet's written D-major tonic sound
! at the concert C the anchor implies. The conductor
! key-signature meta event is the concert key when every
! staff shares one transposition; with mixed
! transpositions no single concert key exists and the
! written key is written instead (the meta event is
! advisory; notes are concert either way).
!
! - String technique switches the MIDI program of the
!   voice: pizzicato 45 (pizzicato strings), arco 48
!   (string ensemble), con sordino 49 (string ensemble 2,
!   velocity scaled 7/8) until senza sordino. A voice
!   with no technique mark stays on program 0, so
!   unmarked scores are byte-identical; the first
!   technique mark opts the voice into string programs
!   from that event on. Program is a channel property,
!   so channel allocation also matches on program:
!   notes share a channel only when bend and program
!   both match. down-bow adds 8 velocity, up-bow
!   subtracts 4.
! - breath inserts breath-gap (1/4 beat) of silence in
!   its voice after the marked event; a following rest
!   (or cue span) in the same voice absorbs the gap, so
!   a breath taken in written silence does not shift
!   the voice against the ensemble, and only the
!   unabsorbed remainder delays later onsets in that
!   voice (an ensemble-wide pause is a fermata).
! - A phrase slur shapes velocity in an arc: +phrase-arc
!   (8) at the span's midpoint, 0 at its ends, sine
!   shaped over the span's onsets. Nested phrase slurs
!   add, capped by the 1..127 clamp.
! - Swing (score-swing, ratio in [1/2, 1)) delays the
!   offbeat eighth of each beat by ratio - 1/2 beats
!   and lengthens the onbeat eighth by the same; other
!   subdivisions, tuplets and ornament segments are
!   untouched, and the notation is unchanged.
! - Humanization is opt-in via score>midi-bytes/options
!   (seeded, deterministic): per-note timing and
!   velocity jitter from a hash of seed, voice, onset
!   and pitch. Off by default; existing export words
!   are byte-identical.
!
! Marks on grace notes are ignored with the grace notes,
! ornament and tempo marks included.
! Dynamics, hairpins, pedal and fermata may sit on a note,
! a chord (or any of its heads), or a rest.
USING: accessors arrays assocs byte-arrays combinators
       generalizations hashtables io.encodings.binary io.files kernel
       locals math math.constants math.functions math.order
       music.notation.model music.notation.tuning sequences
       sequences.generalizations sets sorting vectors ;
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
! Ornament short segment cap (a sixteenth) and arpeggio
! stagger (a 128th = 30 ticks), in beats.
CONSTANT: ornament-segment 1/4
CONSTANT: arpeggio-stagger 1/32
CONSTANT: ritardando-factor 3/4
CONSTANT: accelerando-factor 4/3
! General MIDI programs for string technique; a voice
! with no technique mark stays on program 0.
CONSTANT: pizzicato-program 45
CONSTANT: arco-program 48
CONSTANT: muted-program 49
CONSTANT: down-bow-boost 8
CONSTANT: up-bow-boost -4
! Silence inserted in the voice after a breath mark.
CONSTANT: breath-gap 1/4
! Peak velocity added at a phrase slur's midpoint.
CONSTANT: phrase-arc 8
! Muted velocity scale under con sordino.
CONSTANT: muted-velocity-factor 7/8

: dynamic-velocity ( kind -- velocity/f )
    dynamic-velocities at ;

! Bend range in semitones, set explicitly by RPN on every used
! channel. Deviation from the nearest note is at most 50 cents,
! so +-2 semitones is ample; 14-bit resolution is then
! 400/16384 = 0.024 cents per step.
CONSTANT: bend-range 2

<PRIVATE

TUPLE: midi-note onset end note bend channel voice bend? velocity program program? freq ;
TUPLE: channel-state bend active bend-tick program ;
TUPLE: track-event tick order bytes ;
! Performance walk intermediates, in exact rational beats.
! perf-note velocity starts as the standing velocity and is
! resolved (hairpin interpolation, then boost) when the
! voice walk finishes; beats is the merged sounding length.
TUPLE: perf-note onset beats ratio velocity boost staccato? voice end-shift? onset-shift? program muted? ;
TUPLE: hairpin-span
    start-onset start-velocity end-onset end-velocity kind ;
! repeats? is f on the jumped-back pass of a D.C./D.S.
TUPLE: perf-state
    onset notes pending velocity hairpin hairpins pedals
    fermatas voice performance? repeats? tempos key keys
    score factor pizz? muted? technique? phrase-starts
    phrases breath ;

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

DEFER: (item-voices)

! Voices under an item, through nested ensemble groups.
: (item-voices) ( item -- voices )
    dup staff-group?
    [ staves>> [ (item-voices) ] map concat ] [ voices>> ] if ;

: (score-voices) ( score -- voices )
    staves>> [ (item-voices) ] map concat ;

: (tuning-assoc) ( name -- assoc ) tuning-by-name ;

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

! Key signature in force at each written bar of a voice:
! the score key, replaced from any bar carrying a key
! change. Ornament neighbors read this, in written order
! even on a jumped-back pass.
:: (voice-keys) ( score voice -- keys )
    score score-key :> current!
    voice bars>> [| bar |
        bar bar-key [ current! ] when* current
    ] map ;

:: <perf-state> ( score voice index performance? factor -- state )
    0 V{ } clone H{ } clone default-velocity f
    V{ } clone V{ } clone V{ } clone index performance? t
    V{ } clone score score-key score voice (voice-keys)
    score factor f f f V{ } clone V{ } clone 0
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
    marks "sfz" has-mark? [ sfz-boost + ] when
    marks "down-bow" has-mark? [ down-bow-boost + ] when
    marks "up-bow" has-mark? [ up-bow-boost + ] when ;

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

:: (process-tempo) ( state marks -- )
    marks [| mark |
        mark kind>> { "metronome" "ritardando-start"
            "ritardando-end" "accelerando-start"
            "accelerando-end" "a-tempo" } member? [
            state onset>> mark kind>> mark value>> 3array
            state tempos>> push
        ] when
    ] each ;

! Pizzicato is a standing technique: it shortens notes
! (the staccato factor) from the marked event until arco.
! Technique marks also select the voice's MIDI program;
! con/senza sordino switch the mute standing over it.
:: (process-technique) ( state marks -- )
    marks "pizzicato" has-mark? [
        state t >>pizz? t >>technique? drop
    ] when
    marks "arco" has-mark? [
        state f >>pizz? t >>technique? drop
    ] when
    marks "con-sordino" has-mark? [
        state t >>muted? t >>technique? drop
    ] when
    marks "senza-sordino" has-mark? [
        state f >>muted? t >>technique? drop
    ] when ;

:: (state-program) ( state -- program )
    state technique?>> [
        state muted?>> [ muted-program ] [
            state pizz?>> pizzicato-program arco-program ?
        ] if
    ] [ 0 ] if ;

! Phrase slur spans { start-onset end-onset } for the
! velocity arc; starts stack, an end pops the latest.
:: (process-phrase) ( state marks -- )
    marks "phrase-slur-start" has-mark? [
        state onset>> state phrase-starts>> push
    ] when
    marks "phrase-slur-end" has-mark? [
        state phrase-starts>> dup empty? [
            drop
        ] [
            pop state onset>> 2array state phrases>> push
        ] if
    ] when ;

:: (process-marks) ( state marks beats -- )
    state performance?>> [
        state marks (process-technique)
        state marks (process-phrase)
        state marks (process-dynamic)
        state marks (process-hairpin)
        state marks beats (process-pedal-fermata)
        state marks (process-tempo)
    ] when ;

! Record one sounding pitch at an onset, extending a
! pending tie of the same ratio as in the sounding
! projection. A staccato mark on any segment shortens
! the merged note. end-shift? is f for ornament segments
! before the last, so a fermata stretches only the
! final segment, and onset-shift? is f inside an
! ornament/arpeggio, so its segments stay in the
! written span (see perf-note>midi-note).
:: (sound-pitch-at)
    ( state onset ratio beats boost staccato? tied?
      end-shift? onset-shift? -- )
    ratio state pending>> at [
        :> index
        index state notes>> nth :> note
        note note beats>> beats + >>beats drop
        staccato? [ note t >>staccato? drop ] when
        ratio state pending>> delete-at
        tied? [ index ratio state pending>> set-at ] when
    ] [
        onset beats ratio state velocity>> boost
        staccato? state voice>> end-shift? onset-shift?
        state (state-program) state muted?>>
        perf-note boa
        state notes>> push
        tied? [
            state notes>> length 1 - ratio
            state pending>> set-at
        ] when
    ] if* ;

! --- ornament realization ---

! Alter the key signature gives a letter index (c = 0).
:: (key-letter-alter) ( fifths letter -- alter )
    fifths 0 > [
        letter { 3 0 4 1 5 2 6 } fifths head member? 1 0 ?
    ] [
        fifths 0 < [
            letter { 6 2 5 1 4 0 3 } fifths neg head member?
            -1 0 ?
        ] [ 0 ] if
    ] if ;

:: (spelled-in-score) ( score step semi -- pitch )
    score tonic>> [
        score tuning-name>> (tuning-assoc) [
            step semi spelled
        ] with-tuning
    ] with-tonic ;

! Diatonic neighbor (delta = +1 upper, -1 lower): the
! letter shifts, the alter comes from the key signature
! in force, and the ratio resolves through the tuning
! table with the main pitch's deviation from the table
! preserved (as diatonic transposition preserves it).
! Diatonic neighbor (delta = +1 upper, -1 lower): the
! letter shifts, the alter comes from the key signature
! in force, and the ratio resolves through the tuning
! table with the main pitch's deviation from the table
! preserved (as diatonic transposition preserves it).
:: (neighbor-pitch) ( state main delta -- pitch' )
    main step>> delta + :> step
    step 7 floored-mod :> letter
    state key>> key-fifths letter (key-letter-alter) :> alter
    step natural-semi alter + :> semi
    state score>> :> score
    score step semi (spelled-in-score) :> neighbor
    score main step>> main semi>> (spelled-in-score)
    ratio>> :> table-ratio
    step semi
    neighbor ratio>> main ratio>> table-ratio / * pitch boa ;

:: (ornament-kind) ( marks -- kind/f )
    { "prall" "mordent" "turn" "trill" }
    [ marks swap has-mark? ] find nip ;

! Segments as { pitch offset beats }, on the beat; see
! the file header for the timing rules.
:: (ornament-segments) ( state main beats kind -- segments )
    beats 4 / ornament-segment min :> short
    state main 1 (neighbor-pitch) :> upper
    state main -1 (neighbor-pitch) :> lower
    {
        { [ kind "prall" = ]
          [ main 0 short 3array upper short short 3array
            main short 2 * beats short 2 * - 3array 3array ] }
        { [ kind "mordent" = ]
          [ main 0 short 3array lower short short 3array
            main short 2 * beats short 2 * - 3array 3array ] }
        { [ kind "turn" = ]
          [ upper 0 short 3array main short short 3array
            lower short 2 * short 3array
            main short 3 * beats short 3 * - 3array
            4array ] }
        [ ! trill
          beats 1 < [ beats 4 / ] [ ornament-segment ] if
          :> seg
          beats seg / floor >integer 4 max :> n
          n <iota> [| i |
              i n 2 - = [ lower ] [
                  i n 1 - = [ main ] [
                      i even? upper main ?
                  ] if
              ] if
              i seg *
              i n 1 - = [ beats i seg * - ] [ seg ] if
              3array
          ] map ]
    } cond ;

! Sound one head, realizing its ornament if any. offset
! is the arpeggio stagger: segments shift by it and the
! total still ends with the event. A tie continuation
! (pending ratio) is not rearticulated.
:: (sound-head)
    ( state main marks beats boost staccato? tied? offset -- )
    marks (ornament-kind) :> kind
    state performance?>> kind and
    main ratio>> state factor>> * state pending>> key? not and [
        beats offset - :> total
        total staccato? [ staccato-factor * ] when :> sounding
        state main sounding kind (ornament-segments)
        :> segments
        segments [| segment index |
            state
            state onset>> offset + segment second +
            segment first ratio>> state factor>> *
            segment third
            boost f
            tied? index segments length 1 - = and
            index segments length 1 - = f
            (sound-pitch-at)
        ] each-index
    ] [
        state state onset>> offset +
        main ratio>> state factor>> * beats offset -
        boost staccato? tied? t offset 0 =
        (sound-pitch-at)
    ] if ;

:: (beats) ( event scale -- beats )
    event duration>> 4 * scale * ;

! Boost and staccato for one head, from its combined marks;
! both vanish in the plain export, and a fermata anywhere
! on the event overrides staccato.
:: (head-performance) ( state marks fermata? -- boost staccato? )
    state performance?>> [ marks (mark-boost) ] [ 0 ] if
    state performance?>> marks "staccato" has-mark?
    state pizz?>> or and
    fermata? not and ;

DEFER: (perf-events)

! A breath mark queues breath-gap of silence in this
! voice after the marked event. A following rest or cue
! span absorbs the queued gap (the breath is taken in
! written silence); a pitched event first flushes any
! unabsorbed remainder into the walk clock.
:: (breath-after) ( state marks -- )
    state performance?>> marks "breath" has-mark? and [
        state state breath>> breath-gap + >>breath drop
    ] when ;

! Written silence counts toward the queued gap: the
! rest still advances its full written length, and only
! the gap beyond it remains queued for the next note.
:: (breath-absorb) ( state beats -- beats )
    state state breath>> beats - 0 max >>breath drop
    beats ;

:: (breath-flush) ( state -- )
    state dup onset>> state breath>> + >>onset
    0 >>breath drop ;

! One percussion hit as a perf-note whose ratio slot
! holds the instrument name string; perf-note>midi-note
! turns it into a GM key on channel 10, or drops it
! when the instrument has no GM sound. A roll repeats
! the hit every 32nd note; flam/drag add grace hits at
! the onset and delay the main hit by an eighth/sixteenth
! of a beat, shortened to end with the event.
:: (sound-percussion)
    ( state head marks beats boost -- )
    marks "roll" has-mark? :> roll?
    marks "flam" has-mark? :> flam?
    marks "drag" has-mark? :> drag?
    flam? [ 1 ] [ drag? [ 2 ] [ 0 ] if ] if :> graces
    graces 8 / :> delay
    graces <iota> [| i |
        state onset>> i 16 / +
        1/16 head instrument>>
        state velocity>> boost + 20 - 1 max
        0 f state voice>> t t 0 f perf-note boa
        state notes>> push
    ] each
    roll? [
        beats delay - 8 * ceiling >integer 1 max :> hits
        hits <iota> [| i |
            state onset>> delay + i 8 / +
            1/8 head instrument>>
            state velocity>> boost +
            0 f state voice>> t t 0 f perf-note boa
            state notes>> push
        ] each
    ] [
        state onset>> delay +
        beats delay - 1/16 max head instrument>>
        state velocity>> boost +
        0 f state voice>> t t 0 f perf-note boa
        state notes>> push
    ] if ;

:: (perf-event) ( state event scale -- )
    {
        { [ event grace-event? ] [ ] }
        { [ event cue-event? ]
          [ event scale (beats) state swap (breath-absorb)
            :> beats
            state state onset>> beats + >>onset drop ] }
        { [ event note-event? ]
          [ state (breath-flush)
            event scale (beats) :> beats
            state event marks>> beats (process-marks)
            state event marks>>
            event marks>> "fermata" has-mark?
            (head-performance) :> staccato? :> boost
            state event pitch>> event marks>> beats boost
            staccato? event marks>> "tie" has-mark? 0
            (sound-head)
            state state onset>> beats + >>onset drop
            state event marks>> (breath-after) ] }
        { [ event chord-event? ]
          [ state (breath-flush)
            event scale (beats) :> beats
            event marks>>
            event heads>> [ marks>> ] map concat append :> marks
            state marks beats (process-marks)
            marks "arpeggio" has-mark?
            state performance?>> and :> arpeggio?
            event heads>> length :> nheads
            arpeggio? nheads 1 > and [
                arpeggio-stagger
                beats nheads 1 - 2 * / min
            ] [ 0 ] if :> stagger
            event heads>>
            [ head-pitch [ semi>> ] [ 0 ] if* ]
            sort-by :> sorted-heads
            sorted-heads [| head index |
                head marks>> event marks>> append :> head-marks
                state head-marks marks "fermata" has-mark?
                (head-performance) :> staccato? :> boost
                head percussion-head? [
                    state head head-marks beats boost
                    (sound-percussion)
                ] [
                    state head pitch>> head-marks beats boost
                    staccato?
                    head marks>> "tie" has-mark?
                    event marks>> "tie" has-mark? or
                    index stagger * (sound-head)
                ] if
            ] each-index
            state state onset>> beats + >>onset drop
            state marks (breath-after) ] }
        { [ event rest-event? ]
          [ event scale (beats) :> beats!
            state event marks>> beats (process-marks)
            state beats (breath-absorb) beats!
            state state onset>> beats + >>onset drop
            state event marks>> (breath-after) ] }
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

! Sine arc over a phrase span: 0 at the ends, phrase-arc
! at the midpoint. Notes outside every span get 0.
:: (phrase-boost) ( state note -- boost )
    state phrases>> [| span |
        span first note onset>> <=
        note onset>> span second <= and
        span second span first > and [
            note onset>> span first -
            span second span first - / >float
            pi * sin phrase-arc * round >integer
        ] [ 0 ] if
    ] map sum ;

:: (resolve-note-velocity) ( state note -- )
    state hairpins>> [| span |
        span start-onset>> note onset>> <=
        note onset>> span end-onset>> < and
    ] find nip :> span
    span [
        note note span (hairpin-velocity) >>velocity drop
    ] when
    note note velocity>> state note (phrase-boost) +
    note muted?>> [ muted-velocity-factor * round >integer ]
    when
    note boost>> + (clamp-velocity)
    >>velocity drop ;

! Close a hairpin left open at the voice end (stepped) and
! release a pedal left open there, then resolve velocities.
:: (finish-voice) ( state -- )
    state phrase-starts>> [| start |
        start state onset>> 2array state phrases>> push
    ] each
    state (close-hairpin-stepped)
    state pedals>> dup empty? not [ last second ] [ drop f ] if
    [ state onset>> f 2array state pedals>> push ] when
    state notes>> [| note |
        state note (resolve-note-velocity)
    ] each ;

:: (voice-performance)
    ( score voice index performance? plan factor
      -- notes pedals fermatas tempos )
    score voice index performance? factor <perf-state>
    :> state
    plan [| entry |
        entry first voice bars>> ?nth [
            :> bar
            state entry second >>repeats? drop
            entry first state keys>> ?nth
            [ state swap >>key drop ] when*
            state bar events>> 1 (perf-events)
        ] when*
    ] each
    state (finish-voice)
    state notes>> >array state pedals>> >array
    state fermatas>> >array state tempos>> >array ;

:: (score-performance)
    ( score performance? -- notes pedals fermatas tempos )
    score score-performance-plan :> plan
    score score-voice-transpositions [| pair index |
        score pair first index performance? plan
        pair second [ ratio>> ] [ 1 ] if*
        (voice-performance) 4array
    ] map-index :> results
    results [ first ] map concat
    results [ second ] map concat
    results [ third ] map concat
    results [ fourth ] map concat ;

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

! Swing timing for one note: the offbeat eighth of a
! beat (onset fraction 1/2, written length at most an
! eighth) starts swing - 1/2 beats late and ends on
! time; the onbeat eighth stretches to meet it. Ornament
! segments (onset-shift? f) keep their written span.
:: (swing-adjust) ( note swing -- onset beats )
    note onset>> note beats>>
    swing note onset-shift?>> and [
        note onset>> dup floor - :> frac
        swing 1/2 - :> delay
        frac 1/2 = note beats>> 1/2 <= and [
            swap delay + swap delay -
        ] [
            frac 0 = note beats>> 1/2 = and [
                delay +
            ] when
        ] if
    ] when ;

! Deterministic humanization hash: an integer LCG mix of
! seed, voice, onset tick and pitch, mapped to [-1, 1).
! Same inputs, same jitter, on every run and platform.
:: (humanize-unit) ( seed voice tick note salt -- x )
    seed 1103515245 * voice 12345 * + tick 2654435761 *
    + note 97 * + salt 40503 * + 2147483648 mod
    1073741824 / 1 - ;

! humanize is f or { seed timing-beats velocity }.
:: (perf-note>midi-note)
    ( note score fermatas swing humanize -- midi-note/f )
    note ratio>> string? :> percussion?
    percussion? [
        note ratio>> percussion-gm-note :> gm
        gm [ gm 8192 ] [ f f ] if
    ] [
        note ratio>> score (midi-float) (float>note-bend)
    ] if
    :> bend :> note-number
    note-number not [ f ] [
    note swing (swing-adjust) :> beats :> raw-onset
    raw-onset note onset-shift?>>
    [ fermatas raw-onset (onset-shift) + ] when :> onset
    raw-onset beats
    note staccato?>> [ staccato-factor * ] when + :> raw-end
    raw-end note end-shift?>>
    [ fermatas raw-end (end-shift) + ] when :> end
    onset (ticks) :> onset-tick!
    end (ticks) onset-tick 1 + max :> end-tick!
    note velocity>> :> velocity!
    humanize [
        humanize first3 :> hvel :> htime :> seed
        seed note voice>> onset-tick note-number 1
        (humanize-unit) htime * (ticks) :> shift
        onset-tick shift + 0 max onset-tick!
        end-tick shift + onset-tick 1 + max end-tick!
        seed note voice>> onset-tick note-number 2
        (humanize-unit) hvel * round >integer
        velocity + (clamp-velocity) velocity!
    ] when
    onset-tick end-tick note-number bend
    percussion? 9 f ? note voice>> f
    velocity note program>> f
    percussion? [ 0 ] [
        note ratio>> score (midi-float) 69 - 12 / 2 swap ^
        440 *
    ] if
    midi-note boa ] if ;

:: (all-notes)
    ( score performance? humanize
      -- notes pedals fermatas tempos end-beats )
    score performance? (score-performance)
    :> tempos :> fermatas :> pedals :> perf-notes
    fermatas (merge-fermatas) :> merged
    performance? score swing>> f ? :> swing
    perf-notes [| note |
        note score merged swing humanize
        (perf-note>midi-note)
    ] map sift
    [ [ onset>> ] [ voice>> ] [ note>> ] tri 3array ] sort-by
    pedals merged tempos
    perf-notes [ [ onset>> ] [ beats>> ] bi + ] map
    dup empty? [ drop 0 ] [ maximum ] if ;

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
    state program>> note program>> = :> program-matches?
    same-note? [ 3 ] [
        bend-matches? program-matches? and
        conflict? not and [ 0 ] [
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
    note state program>> note program>> = not
    >>program? drop
    state note bend>> >>bend note program>> >>program drop
    note bend?>> [ state note onset>> >>bend-tick drop ] when
    note end>> note note>> note bend>> note onset>> 4array
    state active>> push ;

: (fresh-states) ( -- states )
    channel-pool [ 8192 V{ } clone -1 0 channel-state boa ]
    H{ } map>assoc ;

:: (allocate-channels) ( notes -- notes )
    (fresh-states) :> states
    notes [| note |
        note channel>> [ states note (allocate-note) ]
        unless
    ] each notes ;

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
    note program?>>
    [ note onset>> 1
      0xC0 channel (status) note program>>
      2array >byte-array track-event boa ]
    [ f ] if
    note onset>> 2
    0x90 channel (status) note note>> note velocity>>
    3array >byte-array track-event boa
    4array sift ;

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


! --- tempo map ---
! Collected tempo marks { onset kind value } from every
! voice merge score-wide: identical declarations are
! one mark; at one onset an -end may combine with a
! metronome/a-tempo/start, anything else conflicting
! throws. Points are { onset quarter-bpm }; a rit./
! accel. span samples its linear-in-beats interpolation
! at every whole beat inside the span plus the end.

:: (tempo-priority) ( kind -- n )
    kind { "ritardando-end" "accelerando-end" } member?
    [ 0 ] [
        kind "metronome" = [ 1 ] [
            kind "a-tempo" = [ 2 ] [ 3 ] if
        ] if
    ] if ;

:: (merge-tempos) ( tempos -- tempos' )
    tempos members
    [ [ first ] [ second (tempo-priority) ] bi 2array ] sort-by
    :> sorted
    sorted [| tempo index |
        index 1 + sorted length < [
            index 1 + sorted nth :> next
            tempo first next first =
            tempo second (tempo-priority)
            next second (tempo-priority) = and [
                "conflicting tempo marks" throw
            ] when
        ] when
    ] each-index
    sorted ;

TUPLE: tempo-state current home open points ;
! open span: { start-onset start-bpm target-bpm } or f.

:: (tempo-point) ( state onset bpm -- )
    state points>> dup empty? [
        drop onset bpm 2array state points>> push
    ] [
        last second bpm = [ ] [
            onset bpm 2array state points>> push
        ] if
    ] if ;

:: (span-bpm-at) ( span end onset -- bpm )
    span first3 :> target :> start-bpm :> start
    start-bpm target start-bpm -
    onset start - * end start - 1 max / + ;

! Sample an open span up to end (exclusive whole beats,
! then the end point at the interpolated bpm, which is
! the target when end is the span's own end mark).
:: (close-tempo-span) ( state end -- )
    state open>> [
        :> span
        span first 1 + ceiling >integer :> beat!
        [ beat end < ] [
            state beat span end beat (span-bpm-at) (tempo-point)
            beat 1 + beat!
        ] while
        end span first > [
            state end span end end (span-bpm-at) (tempo-point)
            state span end end (span-bpm-at) >>current drop
        ] when
        state f >>open drop
    ] when* ;

:: (tempo-step) ( state tempo -- )
    tempo first3 :> value :> kind :> onset
    {
        { [ kind { "ritardando-end" "accelerando-end" }
            member? ]
          [ state onset (close-tempo-span) ] }
        { [ kind "metronome" = ]
          [ state onset (close-tempo-span)
            value metronome-quarter-bpm :> bpm
            state onset bpm (tempo-point)
            state bpm >>current bpm >>home drop ] }
        { [ kind "a-tempo" = ]
          [ state onset (close-tempo-span)
            state onset state home>> (tempo-point)
            state state home>> >>current drop ] }
        [ state onset (close-tempo-span)
          value dup [ ] [
              drop state current>>
              kind "ritardando-start" =
              ritardando-factor accelerando-factor ? *
          ] if :> target
          state onset state current>> target 3array
          >>open drop ]
    } cond ;

:: (tempo-points) ( tempos bpm end-beats -- points )
    bpm bpm f V{ } clone tempo-state boa :> state
    tempos (merge-tempos)
    [ state swap (tempo-step) ] each
    state open>> [
        end-beats state open>> first max
        state swap (close-tempo-span)
    ] when
    state points>> dup empty? [ drop { } ] [ >array ] if
    dup [ first 0 = ] any?
    [ ] [ 0 bpm 2array prefix ] if ;

:: (tempo-events) ( points fermatas -- events )
    points [| point index |
        point first dup fermatas swap (onset-shift) + (ticks)
        index 1000 / point second (tempo-bytes)
        track-event boa
    ] map-index ;

:: (conductor-events)
    ( score bpm channels pedals fermatas tempos end-beats
      -- events )
    tempos bpm end-beats (tempo-points) fermatas
    (tempo-events)
    score uniform-transposition :> uniform? :> interval!
    uniform? not [ f interval! ] when
    0 1 score time>> (time-sig-bytes) track-event boa suffix
    0 2 score score-key interval concert-key
    (key-sig-bytes) track-event boa suffix
    score (time-changes) [| pair |
        pair first dup fermatas swap (onset-shift) + (ticks)
        3 pair second (time-sig-bytes) track-event boa
    ] map append
    score (key-changes) [| pair |
        pair first dup fermatas swap (onset-shift) + (ticks)
        4 pair second interval concert-key
        (key-sig-bytes) track-event boa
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
:: (humanize-option) ( options -- humanize/f )
    "humanize-seed" options at [
        :> seed
        seed integer? seed 0 >= and
        [ "humanize-seed must be a non-negative integer" throw ]
        unless
        "humanize-timing" options at 1/64 or :> timing
        "humanize-velocity" options at 4 or :> velocity
        timing rational? timing 0 >= and
        [ "humanize-timing must be a non-negative rational" throw ]
        unless
        velocity integer? velocity 0 >= and
        [ "humanize-velocity must be a non-negative integer" throw ]
        unless
        seed timing velocity 3array
    ] [ f ] if* ;

! Options assoc for score>midi-bytes/options:
! "performance" (default t), "humanize-seed" (integer;
! its presence enables humanization), "humanize-timing"
! (max timing jitter in beats, default 1/64),
! "humanize-velocity" (max velocity jitter, default 4).
:: score>midi-bytes/options ( score bpm options -- bytes )
    "performance" options key?
    [ "performance" options at ] [ t ] if :> performance?
    score performance? options (humanize-option) (all-notes)
    :> end-beats :> tempos :> fermatas :> pedals :> notes
    notes (allocate-channels) drop
    notes [ channel>> ] map members sort :> channels
    score (score-voices) length :> nvoices
    nvoices 1 + (header) :> acc!
    acc B{ 77 84 114 107 }
    score bpm channels pedals fermatas tempos end-beats
    (conductor-events)
    (track-data) (chunk) append acc!
    nvoices <iota> [| voice |
        acc B{ 77 84 114 107 }
        notes [ voice>> voice = ] filter
        [ (note-events) ] map concat (track-data)
        (chunk) append acc!
    ] each
    acc ;

:: score>midi-bytes-with ( score bpm performance? -- bytes )
    score bpm "performance" performance? 2array 1array
    >hashtable score>midi-bytes/options ;

: score>midi-bytes ( score bpm -- bytes )
    t score>midi-bytes-with ;

! Performed events for audio rendering outside MIDI:
! { onset-beats beats frequency velocity program } per
! note, performance layer applied (dynamics, ornaments,
! fermata and breath timing, swing, technique program).
! Frequency is the exact-ratio anchor frequency.
:: score>performance-events ( score -- events )
    score t f (all-notes) 4drop
    [| note |
        note onset>> midi-ppq /
        note end>> note onset>> - midi-ppq /
        note freq>>
        note velocity>> note program>> 5 narray
    ] map ;

: >midi-bytes ( score -- byte-array )
    default-tempo score>midi-bytes ;

: write-midi-file-with ( score bpm path -- )
    [ score>midi-bytes ] dip binary set-file-contents ;

: write-midi-file ( score path -- )
    [ >midi-bytes ] dip binary set-file-contents ;
