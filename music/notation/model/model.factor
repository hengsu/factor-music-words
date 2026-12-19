! Factor Music Words -- notation model.
!
! The canonical score model for the music.notation DSL (see
! NOTATION-DESIGN.md). Authoring quotations execute into these
! tuples; the LilyPond and sounding vocabularies are projections
! out of them. Nothing here knows about a rendering target.
!
! Pitch is a triple { step, semi, ratio }: step is the diatonic
! index (C4 = 28, seven steps per octave), semi the chromatic
! position relative to C4 = 0, and ratio the exact just-intonation
! frequency ratio relative to C4 = 1. Spelling (step/semi) drives
! engraving, ratio drives sounding. Interval is the same triple
! read as a difference; pitches form an affine space over the
! interval group Z x Z x Q>0.
!
! semi is a multiple of 1/2, not just an integer: a half-integer
! semi is a quarter-tone spelling (C half-sharp is step 28,
! semi 1/2; pitch-alter 1/2), and dsemi likewise. Every
! componentwise operation above is unchanged by this -- the
! group is Z x (1/2)Z x Q>0 -- and pitch-cents-deviation reads
! semi*100 as the 24-TET spelling position. What stays integer
! is a key signature's tonic alter (key-fifths throws
! otherwise) and the tuning table's degree grid; quarter-tone
! ratios resolve through music.notation.tuning's
! quarter-tone-factor. Projections that cannot spell a
! half-integer alter (ABC export) throw rather than round.
USING: accessors arrays assocs combinators continuations
       kernel locals math math.functions math.order math.parser
       sequences sorting strings ;
IN: music.notation.model

TUPLE: pitch step semi ratio ;
TUPLE: interval dstep dsemi ratio ;
TUPLE: mark kind value placement ;
! One lyric syllable, carried as the value of a mark of
! kind "lyric" on a note-event or chord-event (never on a
! chord head or a rest; validate-score reports those).
! Lyrics are a mark kind, not a dedicated event slot, so
! every transform that carries marks (transpose, inversion,
! augmentation, fold-repeats, emit's factored definitions)
! carries syllables with their notes for free, and several
! verses are several marks on one event. verse is a
! positive integer (1 is the first verse), text the plain
! syllable string, syllabic one of "single", "begin",
! "middle", "end" (the MusicXML syllabic values: begin and
! middle take a hyphen after them, middle and end had one
! before), and extend a boolean: a melisma extender line
! follows the syllable. The mark placement slot is unused
! (f). See parse-lyric-text for the authoring conventions.
TUPLE: lyric-syllable verse text syllabic extend ;
TUPLE: note-head pitch marks ;
! An unpitched percussion head: instrument is a key of
! percussion-instruments below, position the staff step
! it prints on (same diatonic index as pitch step,
! C4 = 28; f means the instrument's default position),
! marks as on a note-head. A percussion head lives in a
! chord-event's heads (a single hit is a one-head chord),
! never in a note-event, so pitch arithmetic never sees
! it. Pitched percussion (timpani) is an ordinary pitch
! carrying an "instrument" mark instead.
TUPLE: percussion-head instrument position marks ;
TUPLE: note-event pitch duration marks ;
TUPLE: chord-event heads duration marks ;
TUPLE: rest-event duration marks ;
TUPLE: tuplet-group events scale label ;
TUPLE: repeat-section body alternatives ;
TUPLE: barline-marker ;
! A key signature: tonic spelling (a pitch; only letter and
! alter matter) plus mode name. The score tuple carries the
! initial one as its tonic/mode slots; a mid-score change is
! stored in the attributes of the bar where it takes effect,
! under the "key" key. Engraving and accidental display follow
! it from that bar on. It is not a tonic shift: pitches already
! resolved keep their ratios (NOTATION-DESIGN.md s.3-4).
TUPLE: key-signature tonic mode ;
! Authoring marker, folded into bar attributes by voice
! normalization, like barline-marker folds into bars.
TUPLE: key-change-marker tonic mode ;
! A time change is a { beats beat-type } pair (the same
! shape as the score time slot) under the "time" attribute
! key; a clef change is a clef name string under "clef".
! Meter is score-wide, clef is per staff; both take effect
! at the bar carrying them.
TUPLE: time-change-marker time ;
TUPLE: clef-change-marker clef ;
! A clef-change marker at a bar boundary folds into the
! bar attributes (above); the same marker inside a bar
! stays in the bar's event sequence at its position, a
! mid-bar clef change. A staff-change marker likewise
! stays in the event sequence wherever it is authored:
! from that point the voice engraves on another staff of
! its staff group, named by 0-based index into the
! group's staves (cross-staff voice). Sounding is
! unaffected by either marker.
TUPLE: staff-change-marker staff ;
! Authoring marker for a D.C./D.S./Coda/Fine jump sign,
! folded into bar attributes by voice normalization under
! the "jumps" key, as a sequence of kind strings in
! authored order. Kinds: "segno" and "coda" stand at the
! head of their bar; "fine", "to-coda" and the four jump
! instructions "dc-al-fine", "dc-al-coda", "ds-al-fine",
! "ds-al-coda" stand at the tail of theirs. The jump
! structure is score-wide (like the meter): markers may be
! declared in any or all voices, identical declarations
! merge, and sounding/MIDI apply one performance plan to
! every voice. See jump-performance-plan below.
TUPLE: jump-marker kind ;
TUPLE: bar events attributes ;
TUPLE: voice-part bars stem ;
! transposition is f (a concert-pitch staff) or an interval
! triple taking written pitch to concert pitch: a B-flat
! clarinet staff stores written pitches and key signature
! exactly as authored, and its transposition {-1,-2,9/10}
! says written C sounds B-flat below. Sounding projections
! (sounding, MIDI) apply the interval; engraving projections
! show the written pitch and declare the transposition
! (LilyPond \transposition, MusicXML transpose, ABC
! transpose=), with an opt-in concert-pitch rendering where
! the target supports one. The authored score key is the
! written key; a concert rendering transposes the tonic
! spelling (mode unchanged, fifths derived). A staff-group
! transposition is inherited by every staff inside it that
! does not declare its own; declaring a different interval
! on a staff inside a transposing group is a conflict
! (validate-score reports it, projections throw), while
! redeclaring the same interval is harmless. A cross-staff
! voice keeps its home staff's transposition: staff-change
! is engraving only, the instrument does not change.
! name is f or the part name as printed (instrumentName in
! LilyPond, part-name in MusicXML): "Clarinet in B-flat",
! "Soprano". It is also how part extraction finds a part
! by name (music.notation.parts).
TUPLE: staff clef voices transposition name ;
! A staff-group bundles staves that engrave as one unit, e.g.
! kind "PianoStaff" for a piano grand staff. A score's staves
! sequence may mix staff and staff-group values. A plain
! staff-group is one part in interchange (MusicXML: one part
! with several staves).
TUPLE: staff-group kind staves transposition name ;
! An ensemble-group bundles parts that engrave as one system
! -- a string quartet under one bracket, orchestra sections
! nested inside the whole -- while each part inside stays
! its own part in interchange (MusicXML part-group around
! separate score-parts). It is a staff-group subclass, so
! flattening traversals (voices, staves, transpositions)
! treat it as a group; projections that care about part
! identity check ensemble-group? first. kind is the LilyPond
! context ("StaffGroup" connects barlines, "ChoirStaff" does
! not; authoring words in music.notation set it from
! barline?). delimiter is "bracket", "brace", or f (no system
! start delimiter beyond the barline); barline? says whether
! barlines connect across the group. name, when set, is the
! group name (engraved as a bold section label in the
! group context's instrumentName slot, clear of the part
! names inside; MusicXML group-name), not a part name.
! A transposition
! declared here inherits inward like any staff-group's.
TUPLE: ensemble-group < staff-group delimiter barline? ;
! partial is the pickup (anacrusis) duration as a fraction of a
! whole note, or f for none; the first bar is then that long.
! title/subtitle/composer/opus are header strings or f; paper
! is f or raw LilyPond paper-block contents, passed through
! verbatim by the LilyPond projection (trusted, unescaped).
! compress-rests? asks the LilyPond projection to merge
! consecutive whole-bar rests into counted multi-measure
! rests (R1*4); part extraction sets it, the model bars
! themselves stay one rest per bar so sounding, MIDI and
! the other projections are unaffected. swing is f
! (straight) or the first eighth of a swung pair's share
! of the beat, a rational in [1/2, 1): 2/3 is triplet
! swing, 3/4 dotted swing. It is performance only: the
! notation, sounding projection and engraving keep the
! written eighths; the MIDI performance layer delays the
! offbeat eighth (see music.notation.midi).
TUPLE: score tonic mode tuning-name reference time partial staves
       title subtitle composer opus paper compress-rests? swing ;
! One finding from validate-voice / validate-score (below):
! severity is "error" or "warning", kind a stable string tag
! (e.g. "unbalanced-span"), voice and bar are 0-based indices
! or f when not applicable, message is human-readable detail.
TUPLE: validation-issue severity kind voice bar message ;

! --- pitch spelling ---

CONSTANT: natural-semis { 0 2 4 5 7 9 11 }
CONSTANT: letter-names "cdefgab"

! Factor's mod truncates toward zero; degree arithmetic needs
! floored modulo so negative differences wrap into 0..y-1.
:: floored-mod ( x y -- n ) x y mod dup 0 < [ y + ] when ;

! natural-semi: chromatic position of a diatonic step with no
! accidental. C4 (step 28) is 0.
:: step-octave ( step -- n )
    step step 7 floored-mod - 7 /i ;

:: natural-semi ( step -- semi )
    step step-octave 4 - 12 *
    step 7 floored-mod natural-semis nth + ;

: pitch-alter ( pitch -- alter )
    dup semi>> swap step>> natural-semi - ;

: pitch-letter ( pitch -- string )
    step>> 7 floored-mod letter-names nth 1string ;

: pitch-octave ( pitch -- n ) step>> step-octave ;

! --- key signatures ---


! --- percussion instruments ---
! One table for drum kit and orchestral percussion.
! Each entry: { short-name default-position notehead
! gm-note lilypond-name }. default-position is a staff
! step (C4 = 28) on a five-line staff; notehead is
! "normal", "x", "diamond" or "harmonic" (the
! valid-notehead? kinds). gm-note is the General MIDI
! percussion key number (channel 10) or f when GM has
! no such sound: the entry then either maps to the
! nearest GM sound (tamtam -> china cymbal, say, and
! the mapping is the number written here) or is f,
! meaning silent in MIDI with a validation warning
! (whip, anvil, brake-drum). lilypond-name is the
! \drummode word, or f when LilyPond has none (the
! projection then prints the short name as a markup
! note on the default position). Short names follow
! LilyPond's drum mode where it has one.
CONSTANT: percussion-instruments
    H{
      { "kick" { "bd" 31 "normal" 36 "bd" } }
      { "snare" { "sd" 35 "normal" 38 "sn" } }
      { "side-stick" { "ss" 35 "x" 37 "ss" } }
      { "clap" { "cp" 35 "x" 39 "hc" } }
      { "hihat-closed" { "hh" 39 "x" 42 "hh" } }
      { "hihat-pedal" { "hhp" 27 "x" 44 "hhp" } }
      { "hihat-open" { "hho" 39 "x" 46 "hho" } }
      { "tom-floor-low" { "tomfl" 29 "normal" 41 "tomfl" } }
      { "tom-floor-high" { "tomfh" 30 "normal" 43 "tomfh" } }
      { "tom-low" { "toml" 32 "normal" 45 "toml" } }
      { "tom-mid-low" { "tomml" 33 "normal" 47 "tomml" } }
      { "tom-mid-high" { "tommh" 34 "normal" 48 "tommh" } }
      { "tom-high" { "tomh" 36 "normal" 50 "tomh" } }
      { "crash" { "cymc" 40 "x" 49 "cymc" } }
      { "ride" { "cymr" 38 "x" 51 "cymr" } }
      { "china" { "cymch" 40 "x" 52 "cymch" } }
      { "ride-bell" { "rb" 38 "diamond" 53 "rb" } }
      { "tambourine" { "tamb" 37 "x" 54 "tamb" } }
      { "splash" { "cyms" 40 "x" 55 "cyms" } }
      { "cowbell" { "cb" 37 "x" 56 "cb" } }
      { "crash-2" { "cymc2" 40 "x" 57 "cymc" } }
      { "vibraslap" { "vibs" 37 "x" 58 "vibs" } }
      { "ride-2" { "cymr2" 38 "x" 59 "cymr" } }
      { "bongo-high" { "boh" 36 "normal" 60 "boh" } }
      { "bongo-low" { "bol" 34 "normal" 61 "bol" } }
      { "conga-mute" { "cgm" 33 "normal" 62 "cgm" } }
      { "conga-open" { "cgo" 33 "normal" 63 "cgo" } }
      { "conga-low" { "cgl" 31 "normal" 64 "cgl" } }
      { "timbale-high" { "tih" 36 "normal" 65 "tih" } }
      { "timbale-low" { "til" 34 "normal" 66 "til" } }
      { "agogo-high" { "agh" 37 "x" 67 "agh" } }
      { "agogo-low" { "agl" 35 "x" 68 "agl" } }
      { "cabasa" { "cab" 37 "x" 69 "cab" } }
      { "maracas" { "mar" 37 "x" 70 "mar" } }
      { "whistle-short" { "whs" 39 "x" 71 "whs" } }
      { "whistle-long" { "whl" 39 "x" 72 "whl" } }
      { "guiro-short" { "guis" 37 "x" 73 "guis" } }
      { "guiro-long" { "guil" 37 "x" 74 "guil" } }
      { "claves" { "cl" 37 "x" 75 "cl" } }
      { "woodblock-high" { "wbh" 37 "x" 76 "wbh" } }
      { "woodblock-low" { "wbl" 35 "x" 77 "wbl" } }
      { "cuica-mute" { "cuim" 33 "normal" 78 "cuim" } }
      { "cuica-open" { "cuio" 33 "normal" 79 "cuio" } }
      { "triangle" { "tri" 39 "normal" 80 "tri" } }
      { "triangle-open" { "trio" 39 "normal" 81 "trio" } }
      { "bass-drum" { "bassdrum" 31 "normal" 36 "bd" } }
      { "snare-drum" { "snaredrum" 35 "normal" 38 "sn" } }
      { "cymbal" { "cym" 40 "x" 49 "cymc" } }
      { "suspended-cymbal" { "suscym" 40 "x" 49 "cymc" } }
      { "tamtam" { "tt" 35 "normal" 52 f } }
      { "gong" { "gong" 33 "normal" 52 f } }
      { "temple-block" { "tblk" 37 "x" 76 f } }
      { "castanets" { "cast" 37 "x" 75 f } }
      { "whip" { "whip" 37 "x" f f } }
      { "anvil" { "anvil" 37 "x" f f } }
      { "brake-drum" { "brake" 35 "x" f f } }
    }

: percussion-instrument-names ( -- names )
    percussion-instruments keys ;

: percussion-instrument? ( name -- ? )
    percussion-instruments key? ;

! The table entry for an instrument name, or f.
: percussion-entry ( name -- entry/f )
    percussion-instruments at ;

! Short (LilyPond-style) name to full name, or f.
:: percussion-full-name ( short -- name/f )
    percussion-instruments [ nip first short = ] assoc-find
    [ 2drop ] [ 2drop f ] if* ;

: percussion-short-name ( name -- short/f )
    percussion-entry [ first ] [ f ] if* ;

: percussion-default-position ( name -- step/f )
    percussion-entry [ second ] [ f ] if* ;

: percussion-default-notehead ( name -- kind/f )
    percussion-entry [ third ] [ f ] if* ;

! General MIDI percussion key, or f (silent in MIDI).
: percussion-gm-note ( name -- note/f )
    percussion-entry [ fourth ] [ f ] if* ;

: percussion-lilypond-name ( name -- word/f )
    percussion-entry [ 4 swap nth ] [ f ] if* ;

! The staff step a head prints on: its own position,
! else the instrument default, else middle line.
: percussion-head-position ( head -- step )
    dup position>> [ nip ] [
        instrument>> percussion-default-position 35 or
    ] if* ;

! A head's pitches: one for a note-head, none for a
! percussion head. The branch every pitch traversal
! takes so percussion never enters pitch arithmetic.
: head-pitch ( head -- pitch/f )
    dup note-head? [ pitch>> ] [ drop f ] if ;

: event-percussion-heads ( event -- heads )
    dup chord-event?
    [ heads>> [ percussion-head? ] filter ]
    [ drop { } ] if ;

: event-percussion? ( event -- ? )
    event-percussion-heads empty? not ;

CONSTANT: letter-fifths { 0 2 4 -1 1 3 5 }
CONSTANT: mode-fifths-offsets
    H{ { "major" 0 } { "ionian" 0 } { "lydian" 1 }
       { "mixolydian" -1 } { "dorian" -2 } { "minor" -3 }
       { "aeolian" -3 } { "phrygian" -4 } { "locrian" -5 } }

! Fifths count of a key signature: sharps positive, flats
! negative. A major is 3, A minor is 0, F major is -1.
:: key-fifths ( key -- n )
    key tonic>> pitch-alter integer?
    [ "key tonic alter is not an integer" throw ] unless
    key mode>> mode-fifths-offsets at [
        key tonic>> step>> 7 floored-mod letter-fifths nth
        key tonic>> pitch-alter 7 * + +
    ] [ "unknown mode" throw ] if* ;

! Same signature, spelling-wise: tonic letter and alter and
! mode. Octave and ratio of the tonic pitch do not matter.
:: key=? ( key1 key2 -- ? )
    key1 tonic>> pitch-letter key2 tonic>> pitch-letter =
    key1 tonic>> pitch-alter key2 tonic>> pitch-alter = and
    key1 mode>> key2 mode>> = and ;

: score-key ( score -- key )
    [ tonic>> ] [ mode>> ] bi key-signature boa ;

<PRIVATE

: (bar-attribute) ( bar key -- value/f )
    swap attributes>> dup [ at ] [ 2drop f ] if ;

:: (bar-with-attribute) ( bar value key -- bar' )
    bar clone
    bar attributes>> [ clone ] [ H{ } clone ] if*
    dup value key rot set-at >>attributes ;

PRIVATE>

! The key change taking effect at this bar, or f.
: bar-key ( bar -- key/f ) "key" (bar-attribute) ;

: bar-with-key ( bar key -- bar' ) "key" (bar-with-attribute) ;

! --- meter and clef changes ---
! A time signature is { beats beat-type }: beats a positive
! count (a MIDI byte, so at most 255), beat-type a power of
! two up to 64. A clef is a non-empty name string; which
! names engrave is the projection's business (LilyPond
! passes any name through, MusicXML knows a fixed set).

:: valid-time-signature? ( time -- ? )
    time sequence? [
        time length 2 = [
            time first2 :> beat-type :> beats
            beats integer? beat-type integer? and
            beats 1 255 between? and
            beat-type { 1 2 4 8 16 32 64 } member? and
        ] [ f ] if
    ] [ f ] if ;

:: check-time-signature ( time -- time )
    time valid-time-signature?
    [ time ] [ "invalid time signature" throw ] if ;

:: (valid-clef?) ( clef -- ? )
    clef dup string? [ empty? not ] [ drop f ] if ;

:: check-clef ( clef -- clef )
    clef string? clef empty? not and
    [ clef ] [ "invalid clef" throw ] if ;

:: check-staff-index ( staff -- staff )
    staff dup integer? [ 0 >= ] [ drop f ] if
    [ staff ] [ "invalid staff index" throw ] if ;

! Whole-note duration of one bar in this meter: 3/4 is 3/4.
: time-signature-duration ( time -- duration ) first2 / ;

! The meter / clef change taking effect at this bar, or f.
: bar-time ( bar -- time/f ) "time" (bar-attribute) ;
: bar-clef ( bar -- clef/f ) "clef" (bar-attribute) ;

:: bar-with-time ( bar time -- bar' )
    bar time check-time-signature "time" (bar-with-attribute) ;

:: bar-with-clef ( bar clef -- bar' )
    bar clef check-clef "clef" (bar-with-attribute) ;

! --- jump markers (D.C./D.S./Coda/Fine) ---
! Canonical order doubles as print order within a bar:
! head signs first, then tail signs, instruction last.

CONSTANT: jump-kinds
    { "segno" "coda" "fine" "to-coda"
      "dc-al-fine" "dc-al-coda" "ds-al-fine" "ds-al-coda" }
CONSTANT: jump-head-kinds { "segno" "coda" }
CONSTANT: jump-tail-kinds
    { "fine" "to-coda"
      "dc-al-fine" "dc-al-coda" "ds-al-fine" "ds-al-coda" }
CONSTANT: jump-instruction-kinds
    { "dc-al-fine" "dc-al-coda" "ds-al-fine" "ds-al-coda" }

: jump-kind? ( kind -- ? ) jump-kinds member? ;
: jump-head-kind? ( kind -- ? ) jump-head-kinds member? ;
: jump-tail-kind? ( kind -- ? ) jump-tail-kinds member? ;

: jump-instruction-kind? ( kind -- ? )
    jump-instruction-kinds member? ;

:: check-jump-kind ( kind -- kind )
    kind jump-kind?
    [ kind ] [ "unknown jump marker" throw ] if ;

! The jump marker kinds declared on this bar, in authored
! order (empty when none).
: bar-jump-markers ( bar -- kinds )
    "jumps" (bar-attribute) { } or ;

:: bar-with-jump-marker ( bar kind -- bar' )
    bar bar bar-jump-markers >array kind check-jump-kind suffix
    "jumps" (bar-with-attribute) ;

! Marker declarations of a voice as { kind bar } pairs,
! bar 0-based, in authored order.
:: voice-jump-markers ( voice -- pairs )
    voice bars>> [| bar index |
        bar bar-jump-markers [ index 2array ] map
    ] map-index concat ;

<PRIVATE

: (dedupe-pairs) ( pairs -- pairs' )
    { } [| kept pair |
        kept pair member? [ kept ] [ kept pair suffix ] if
    ] reduce ;

PRIVATE>

! Marker declarations of several voices merged: identical
! { kind bar } declarations (the same sign written in
! every voice) collapse to one.
: voices-jump-markers ( voices -- pairs )
    [ voice-jump-markers ] map concat (dedupe-pairs) ;

<PRIVATE

:: (jump-bar) ( markers kind -- bar/f )
    markers [ first kind = ] find nip
    [ second ] [ f ] if* ;

:: (check-jump-duplicate) ( markers kind -- )
    markers [ first kind = ] filter length 1 >
    [ "duplicate jump marker: " kind append throw ] when ;

! The one jump instruction in markers, or f. Throws when
! the structure cannot be performed as written: several
! instructions, a duplicated sign the instruction uses, a
! missing segno/fine/to-coda/coda target, or a target
! outside the repeated section. Signs the instruction
! does not use are inert here (validate-score warns).
:: (jump-instruction) ( markers -- pair/f )
    markers [ first jump-instruction-kind? ] filter :> found
    found length 1 >
    [ "multiple D.C./D.S. instructions" throw ] when
    found empty? [ f ] [
        found first :> instruction
        instruction first :> kind
        instruction second :> jump-bar
        kind { "ds-al-fine" "ds-al-coda" } member? :> ds?
        kind { "dc-al-fine" "ds-al-fine" } member? :> al-fine?
        ds? [
            markers "segno" (check-jump-duplicate)
            markers "segno" (jump-bar) [
                dup jump-bar >
                [ "segno after the D.S. instruction" throw ]
                when drop
            ] [ "D.S. without a segno" throw ] if*
        ] when
        ds? [ markers "segno" (jump-bar) ] [ 0 ] if :> start
        al-fine? [
            markers "fine" (check-jump-duplicate)
            markers "fine" (jump-bar) [
                dup start < swap jump-bar > or
                [ "Fine outside the repeated section" throw ]
                when
            ] [ "al Fine without a Fine" throw ] if*
        ] [
            markers "to-coda" (check-jump-duplicate)
            markers "coda" (check-jump-duplicate)
            markers "to-coda" (jump-bar) [
                dup start < swap jump-bar > or
                [ "To Coda outside the repeated section" throw ]
                when
            ] [ "al Coda without a To Coda" throw ] if*
            markers "coda" (jump-bar) [
                jump-bar <=
                [ "coda sign must follow the D.C./D.S. instruction"
                  throw ] when
            ] [ "al Coda without a coda sign" throw ] if*
        ] if
        instruction
    ] if ;

:: (plan-range) ( from to repeats? -- entries )
    to from - 1 + <iota>
    [ from + repeats? 2array ] map ;

: (written-plan) ( bar-count -- entries )
    dup 0 > [ 0 swap 1 - t (plan-range) ] [ drop { } ] if ;

PRIVATE>

! jump-performance-plan turns marker declarations
! ({ kind bar } pairs, as voice-jump-markers returns) and
! a bar count into the performed bar sequence: entries
! { bar-index repeats? } in playing order. With no jump
! instruction the plan is the written order, repeats
! taken. With one, the music plays to the instruction
! bar, jumps back to the start (D.C.) or the segno
! (D.S.), and plays to Fine (stop) or to To Coda, then
! the coda section to the end. The jump happens once.
! repeats? is f only on the jumped-back pass: internal
! repeat-sections are not re-taken there (the standard
! convention without con replica) -- a volta repeat plays
! its body with its last ending, a plain repeat its body
! once. Repeats in the coda section, not yet played, are
! taken. Bars between the instruction and the coda sign,
! and bars after an al Fine instruction, never play
! (validate-score warns). Throws on a structure that
! cannot be performed; see (jump-instruction).
:: jump-performance-plan ( markers bar-count -- entries )
    markers (dedupe-pairs) :> markers
    markers (jump-instruction) [
        :> instruction
        instruction first :> kind
        instruction second :> jump-bar
        kind { "ds-al-fine" "ds-al-coda" } member?
        [ markers "segno" (jump-bar) ] [ 0 ] if :> start
        kind { "dc-al-fine" "ds-al-fine" } member? :> al-fine?
        al-fine?
        [ markers "fine" (jump-bar) ]
        [ markers "to-coda" (jump-bar) ] if :> end-bar
        0 jump-bar t (plan-range)
        start end-bar f (plan-range) append
        al-fine? [
            markers "coda" (jump-bar) :> coda-bar
            coda-bar bar-count < [
                coda-bar bar-count 1 - t (plan-range) append
            ] when
        ] unless
    ] [ bar-count (written-plan) ] if* ;

: voice-performance-plan ( voice -- entries )
    [ voice-jump-markers ] [ bars>> length ] bi
    jump-performance-plan ;

! The score-wide plan for several voices: declarations
! merge across voices and the bar count is the longest
! voice. Voices are assumed bar-aligned; a voice shorter
! than the plan simply has no bar at the missing indices.
:: voices-performance-plan ( voices -- entries )
    voices voices-jump-markers
    voices [ bars>> length ] map
    dup empty? [ drop 0 ] [ supremum ] if
    jump-performance-plan ;

: staff-performance-plan ( staff -- entries )
    voices>> voices-performance-plan ;

! --- interval algebra ---
! transpose/compose/pitch-interval are componentwise
! add/add/multiply (or subtract/subtract/divide).

:: transpose ( p iv -- pitch' )
    p step>> iv dstep>> +
    p semi>> iv dsemi>> +
    p ratio>> iv ratio>> * pitch boa ;

:: compose ( iv1 iv2 -- interval' )
    iv1 dstep>> iv2 dstep>> +
    iv1 dsemi>> iv2 dsemi>> +
    iv1 ratio>> iv2 ratio>> * interval boa ;

:: pitch-interval ( p1 p2 -- interval )
    p1 step>> p2 step>> -
    p1 semi>> p2 semi>> -
    p1 ratio>> p2 ratio>> / interval boa ;

: negate-interval ( interval -- interval' )
    [ dstep>> neg ] [ dsemi>> neg ] [ ratio>> recip ] tri
    interval boa ;

! respell-up: the enharmonic respelling interval { 1, 0, 1 }.
: respell-up ( -- interval ) 1 0 1 interval boa ;
: respell-down ( -- interval ) -1 0 1 interval boa ;

! Named intervals. The name fixes step and semi; the ratio names
! the just-intonation variant (a major tone may be 9/8 or 10/9).
: octave-interval ( -- interval ) 7 12 2 interval boa ;
: fifth-interval ( -- interval ) 4 7 3/2 interval boa ;
: fourth-interval ( -- interval ) 3 5 4/3 interval boa ;
: major-third-interval ( -- interval ) 2 4 5/4 interval boa ;
: minor-third-interval ( -- interval ) 2 3 6/5 interval boa ;
: major-tone-interval ( -- interval ) 1 2 9/8 interval boa ;
: minor-tone-interval ( -- interval ) 1 2 10/9 interval boa ;
: syntonic-comma-interval ( -- interval ) 0 0 81/80 interval boa ;

! --- cents ---

: ratio-cents ( ratio -- cents )
    >float log 2 log / 1200 * ;

! Deviation of the exact ratio from the equal-tempered pitch
! the spelling names (12-TET, or 24-TET when semi is a
! half-integer): positive is sharper than the spelling. Over
! about 50 cents suggests spelling/ratio mismatch.
:: pitch-cents-deviation ( p -- cents )
    p ratio>> ratio-cents p semi>> 100 * - ;

! --- transposing instruments ---
! A transposition interval is valid when its spelling is a
! real interval spelling (integer dstep, dsemi a multiple
! of 1/2, the alter of written C transposed by it within
! -2..2) and its ratio is a positive number within 50
! cents of the spelling, the same tolerance pitch
! validation warns past. The ratio is the exact factor
! concert = written * ratio; it is not re-resolved through
! a tuning table, so a written pitch's comma deviation
! from the table carries into concert pitch unchanged
! (deviation is preserved, as in transpose generally).
:: valid-transposition? ( interval -- ? )
    interval interval? [
        interval dstep>> integer?
        interval dsemi>> dup number?
        [ 2 * integer? ] [ drop f ] if and
        interval ratio>> dup number?
        [ 0 > ] [ drop f ] if and [
            interval dsemi>>
            28 interval dstep>> + natural-semi - abs 2 <=
            interval ratio>> ratio-cents
            interval dsemi>> 100 * - abs 50 <= and
        ] [ f ] if
    ] [ f ] if ;

:: check-transposition ( interval -- interval )
    interval valid-transposition?
    [ interval ] [ "invalid transposition interval" throw ] if ;

! Same transposition, componentwise; f (no transposition)
! equals only f.
:: transposition=? ( iv1 iv2 -- ? )
    iv1 iv2 and [
        iv1 dstep>> iv2 dstep>> =
        iv1 dsemi>> iv2 dsemi>> = and
        iv1 ratio>> iv2 ratio>> = and
    ] [ iv1 iv2 = ] if ;

! Written pitch to concert pitch under a transposition
! interval (f is the identity, returning the pitch
! itself). Spelling and ratio move together, so the
! concert cents deviation is the written deviation plus
! the interval's own deviation from its spelling.
:: concert-pitch ( pitch interval -- pitch' )
    interval [ pitch interval transpose ] [ pitch ] if ;

! Written key signature to concert key signature: the
! tonic spelling transposes, the mode is unchanged, and
! the fifths count follows from the new tonic (a B-flat
! clarinet's written D major is concert C major). The
! tonic ratio moves with the spelling; only letter and
! alter are read by engraving.
:: concert-key ( key interval -- key' )
    interval [
        key tonic>> interval concert-pitch key mode>>
        key-signature boa
    ] [ key ] if ;

! --- marks ---

: <mark> ( kind -- mark ) f f mark boa ;
: <mark-value> ( kind value -- mark ) f mark boa ;

: mark-kind? ( mark kind -- ? ) swap kind>> = ;

: has-mark? ( marks kind -- ? )
    [ mark-kind? ] curry any? ;

: find-mark ( marks kind -- mark/f )
    [ mark-kind? ] curry find nip ;

! Rehearsal marks are marks of kind "rehearsal" on a note,
! chord or rest event (never a chord head): the value is
! f for an automatic label (A, B, C, ... in authored
! order within the voice or part that declares them), a
! non-empty string for a letter or free label, or a
! positive integer for a numbered mark. The placement
! slot is unused (f); the mark always stands above the
! staff. Declare rehearsal marks in one voice of the
! score, like tempo marks; part extraction merges them
! into every extracted part.
:: valid-rehearsal-value? ( value -- ? )
    value f = [
        t
    ] [
        value string? [
            value empty? not
        ] [
            value integer? [ value 0 > ] [ f ] if
        ] if
    ] if ;

! The printed label of an explicit rehearsal value, or f
! for the automatic sequence.
: rehearsal-label ( value -- string/f )
    dup integer? [ number>string ] when ;

! Automatic rehearsal label by 0-based index: A..Z, then
! AA, AB, ... (the LilyPond \mark \default sequence;
! projections that need explicit text compute it).
:: auto-rehearsal-label ( n -- string )
    n 26 < [
        CHAR: A n + 1string
    ] [
        n 26 /i 1 - auto-rehearsal-label
        CHAR: A n 26 mod + 1string append
    ] if ;

! Notehead changes are marks of kind "notehead" on a
! note event or a chord head (never the chord event or
! a rest), the value one of these kinds. "normal" is the
! explicit ordinary head, for overriding an earlier
! modifier or round-tripping an explicit normal head.
! The sounding pitch is unchanged whatever the head:
! an x head still sounds its written pitch and a
! harmonic head sounds the written pitch, not the
! harmonic partial (write the sounding pitch, or use a
! cue/rest, when that is what is meant).
CONSTANT: notehead-kinds { "normal" "x" "diamond" "harmonic" }

: valid-notehead? ( value -- ? )
    notehead-kinds member? ;

! --- lyrics ---
! A lyric mark's value is a lyric-syllable (see the tuple
! comment). Authoring writes a syllable as one string with
! conventions borrowed from ABC w: lines: a trailing "-"
! is syllabic begin, a leading "-" end, both middle, and
! a trailing "_" (after any hyphen) the melisma extender:
! "a-" begin, "-men" end, "-a-_" middle with extender,
! "la_" single with extender. parse-lyric-text and
! lyric-syllable>text are exact inverses on strings whose
! text part is non-empty; a text that itself ends in "-"
! or "_" round-trips through one more convention character
! ("a--" is the text "a-" with a hyphen after it).

CONSTANT: lyric-syllabic-kinds
    { "single" "begin" "middle" "end" }

:: valid-lyric-syllable? ( value -- ? )
    value lyric-syllable? [
        value verse>> dup integer? [ 0 > ] [ drop f ] if
        value text>> dup string? [ empty? not ] [ drop f ] if
        and
        value syllabic>> lyric-syllabic-kinds member? and
        value extend>> { t f } member? and
    ] [ f ] if ;

:: check-lyric-syllable ( value -- value )
    value valid-lyric-syllable?
    [ value ] [ "invalid lyric syllable" throw ] if ;

:: make-lyric-mark ( verse text syllabic extend -- mark )
    "lyric" verse text syllabic extend lyric-syllable boa
    check-lyric-syllable f mark boa ;

: lyric-mark? ( mark -- ? ) "lyric" mark-kind? ;

: lyric-marks ( marks -- marks ) [ lyric-mark? ] filter ;

! The lyric marks of one event: a note's or chord's own
! marks (chord heads never carry lyrics), a rest's marks
! (invalid, but reported by validation), else none.
:: event-lyric-marks ( event -- marks )
    event note-event? event chord-event? or
    event rest-event? or
    [ event marks>> lyric-marks ] [ { } ] if ;

! Verse of a lyric mark, or f when the mark is not a
! lyric or its value is not a valid syllable.
:: lyric-mark-verse ( mark -- verse/f )
    mark lyric-mark? mark value>> valid-lyric-syllable?
    and [ mark value>> verse>> ] [ f ] if ;

:: parse-lyric-text ( string -- text syllabic extend )
    string string?
    [ "lyric text is not a string" throw ] unless
    string :> text! f :> extend!
    text "_" tail? text length 1 > and [
        text but-last text! t extend!
    ] when
    text "-" head? :> leading?
    leading? [ text rest text! ] when
    text "-" tail? :> trailing?
    trailing? [ text but-last text! ] when
    text empty?
    [ "lyric text is empty" throw ] when
    text
    leading? trailing? and [ "middle" ] [
        leading? [ "end" ] [
            trailing? [ "begin" ] [ "single" ] if
        ] if
    ] if
    extend ;

:: lyric-syllable>text ( syllable -- string )
    syllable syllabic>> { "middle" "end" } member?
    "-" "" ? :> prefix
    syllable syllabic>> { "begin" "middle" } member?
    "-" "" ? :> suffix
    prefix syllable text>> append suffix append
    syllable extend>> [ "_" append ] when ;

<PRIVATE

DEFER: (event-lyric-verses)

:: (event-lyric-verses) ( event -- verses )
    {
        { [ event tuplet-group? ]
          [ event events>> [ (event-lyric-verses) ] map concat ] }
        { [ event repeat-section? ]
          [ event body>> [ (event-lyric-verses) ] map concat
            event alternatives>>
            [ [ (event-lyric-verses) ] map concat ] map concat
            append ] }
        { [ event rest-event? ] [ { } ] }
        [ event event-lyric-marks [ lyric-mark-verse ] map sift ]
    } cond ;

PRIVATE>

! Verses present in a voice, ascending, each once. Only
! valid syllables on note/chord events count (a lyric on
! a rest or chord head is a validation error and creates
! no lyric line). Projections emit one lyric line per
! verse in this order.
:: voice-lyric-verses ( voice -- verses )
    voice bars>> [ events>> ] map concat
    [ (event-lyric-verses) ] map concat
    { } [| kept verse |
        verse kept member? [ kept ] [ kept verse suffix ] if
    ] reduce sort ;

! Tempo marks. A metronome mark's value is
! { beat-duration bpm }: beat-duration a fraction of a
! whole note (1/4 quarter, 3/8 dotted quarter), bpm the
! count of those beats per minute. ritardando-start /
! accelerando-start carry a target quarter-note bpm, or
! f for the performance layer's default factor (3/4 /
! 4/3 of the tempo at the start); their -end marks and
! a-tempo carry no value. A metronome or a-tempo mark
! closes an open ritardando/accelerando span.
: valid-bpm? ( bpm -- ? )
    dup number? [ 4 1000 between? ] [ drop f ] if ;

:: valid-metronome-value? ( value -- ? )
    value sequence? [
        value length 2 = [
            value first2 :> bpm :> duration
            duration dup number? [ 0 3/2 between? ] [ drop f ] if
            bpm valid-bpm? and
        ] [ f ] if
    ] [ f ] if ;

! Quarter-note bpm of a metronome value: a dotted-quarter
! beat at 72 is quarter = 108.
: metronome-quarter-bpm ( value -- bpm )
    first2 swap 4 * * ;

<PRIVATE

: event-marks ( event -- marks )
    {
        { [ dup note-event? ] [ marks>> ] }
        { [ dup rest-event? ] [ marks>> ] }
        { [ dup chord-event? ]
          [ [ marks>> ] [ heads>> [ marks>> ] map concat ] bi append ] }
        { [ dup tuplet-group? ] [ events>> [ event-marks ] map concat ] }
        { [ dup repeat-section? ]
          [ [ body>> ] [ alternatives>> concat ] bi append
            [ event-marks ] map concat ] }
        { [ dup bar? ] [ events>> [ event-marks ] map concat ] }
        [ drop { } ]
    } cond ;

PRIVATE>

: events-marks ( events -- marks ) [ event-marks ] map concat ;

! Span marks are validated by per-kind open counts, not a single
! stack: a slur and a hairpin normally cross. A dynamic mark
! closes an open hairpin.
CONSTANT: dynamic-kinds { "pp" "p" "mp" "mf" "f" "ff" "sfz" }
CONSTANT: span-kinds
    H{ { "ritardando-start" "ritardando" }
       { "ritardando-end" "ritardando" }
       { "accelerando-start" "accelerando" }
       { "accelerando-end" "accelerando" }
       { "slur-start" "slur" } { "slur-end" "slur" }
       { "phrase-slur-start" "phrase-slur" }
       { "phrase-slur-end" "phrase-slur" }
       { "cresc-start" "cresc" } { "cresc-end" "cresc" }
       { "dim-start" "dim" } { "dim-end" "dim" }
       { "beam-start" "beam" } { "beam-end" "beam" }
       { "pedal-start" "pedal" } { "pedal-end" "pedal" }
       { "ottava-start" "ottava" } { "ottava-end" "ottava" } }

<PRIVATE

: start-mark? ( kind -- ? ) "-start" tail? ;

:: (span-step) ( counts mark -- counts' ok? )
    mark kind>> :> kind
    kind dynamic-kinds member? [
        0 "cresc" counts set-at 0 "dim" counts set-at
        counts t
    ] [
    kind { "a-tempo" "metronome" } member? [
        0 "ritardando" counts set-at
        0 "accelerando" counts set-at
        counts t
    ] [
        kind span-kinds at [
            kind span-kinds at counts at 0 or :> n
            kind start-mark? [
                n 1 + kind span-kinds at counts set-at counts t
            ] [
                n 0 > [
                    n 1 - kind span-kinds at counts set-at counts t
                ] [ counts f ] if
            ] if
        ] [ counts t ] if
    ] if ] if ;

! Simulate span counts over marks. ok? is f when an end mark
! has no matching start; counts then floors that family at 0
! so later marks still simulate. A dynamic resets the
! hairpin counts to 0 (it closes an open hairpin).
:: (span-simulate) ( marks -- counts ok? )
    H{ } clone :> counts t :> ok!
    marks [| mark |
        counts mark (span-step) :> step-ok drop
        step-ok ok and ok!
    ] each
    counts ok ;

PRIVATE>

! Open span counts after marks, by family ("slur", "cresc",
! ...). Stray ends floor at 0; see (span-simulate).
: span-open-counts ( marks -- counts )
    (span-simulate) drop ;

! Marks are span-balanced when no end lacks a start and no
! span is left open. This is the relative check: a span
! opened before these marks and closed inside them is not
! balanced here, which is what fold-repeats needs.
:: marks-span-balanced? ( marks -- ? )
    marks (span-simulate) :> ok :> counts
    ok counts values [ 0 = ] all? and ;

: spans-valid? ( events -- ? )
    events-marks marks-span-balanced? ;

! --- durations ---
! Notated duration is a fraction of a whole note (quarter = 1/4).
! event-duration is real time in the same unit: tuplet scaling
! applied, grace notes count 0.

: grace-event? ( event -- ? )
    dup note-event? [ marks>> "grace" has-mark? ] [ drop f ] if ;

! A cue note/chord: another part's line printed small in
! this part as a playing cue. It occupies its written time
! but does not sound in this part.
: cue-event? ( event -- ? )
    dup dup note-event? swap chord-event? or
    [ marks>> "cue" has-mark? ] [ drop f ] if ;

! A spacer rest occupies time but prints nothing (LilyPond s).
! It closes a bar that grace notes stole time from, and stands
! in for rests in delayed voices where printed rests collide.
: spacer-event? ( event -- ? )
    dup rest-event? [ marks>> "spacer" has-mark? ] [ drop f ] if ;

: event-duration ( event -- duration )
    {
        { [ dup grace-event? ] [ drop 0 ] }
        { [ dup note-event? ] [ duration>> ] }
        { [ dup chord-event? ] [ duration>> ] }
        { [ dup rest-event? ] [ duration>> ] }
        { [ dup tuplet-group? ]
          [ [ events>> [ event-duration ] map sum ] [ scale>> ] bi * ] }
        { [ dup repeat-section? ]
          [ [ body>> [ event-duration ] map sum ]
            [ alternatives>> first [ event-duration ] map sum ] bi + ] }
        [ drop 0 ]
    } cond ;

: bar-total ( bar -- duration )
    events>> [ event-duration ] map sum ;

: voice-bar-totals ( voice -- totals )
    bars>> [ bar-total ] map ;

! All events of a voice as one flat sequence (bars concatenated).
: voice-events ( voice -- events )
    bars>> [ events>> ] map concat ;

! --- bar totals against the meter ---
! The meter in force at each bar of a voice: the initial
! time signature, replaced from any bar carrying a time
! change on. An entry is f while no meter is known yet
! (initial-time f and no change so far).

:: effective-bar-times ( voice initial-time -- times )
    initial-time :> current!
    voice bars>> [| bar |
        bar bar-time [ current! ] when* current
    ] map ;

<PRIVATE

:: (expected-bar-duration) ( index partial time -- duration/f )
    index 0 = partial and [ partial ] [
        time [ time-signature-duration ] [ f ] if*
    ] if ;

DEFER: (item-voices)

: (item-voices) ( item -- voices )
    dup staff-group?
    [ staves>> [ (item-voices) ] map concat ] [ voices>> ] if ;

PRIVATE>

! Every voice of a score, staff groups flattened, in order.
: score-voices ( score -- voices )
    staves>> [ (item-voices) ] map concat ;

! Jump declarations of a whole score, merged across
! voices, and the one performance plan every voice of
! the score follows.
: score-jump-markers ( score -- pairs )
    score-voices voices-jump-markers ;

: score-performance-plan ( score -- entries )
    score-voices voices-performance-plan ;

! Effective transpositions, staff-group declarations
! inherited inward. A staff (or inner group) redeclaring
! the inherited interval keeps it; declaring a different
! one is a conflict and throws here -- validate-score
! reports the same conflict as an issue instead.
:: effective-transposition ( declared inherited -- interval/f )
    declared [
        inherited [
            declared inherited transposition=?
            [ declared ]
            [ "conflicting transposition declarations" throw ]
            if
        ] [ declared ] if
    ] [ inherited ] if ;

<PRIVATE

DEFER: (item-staff-transpositions)

:: (item-staff-transpositions) ( item inherited -- pairs )
    item transposition>> inherited
    effective-transposition :> effective
    item staff-group? [
        item staves>>
        [ effective (item-staff-transpositions) ] map concat
    ] [ item effective 2array 1array ] if ;

PRIVATE>

! { { staff interval/f } ... } for every staff of a score,
! flattened in score order, group declarations resolved.
: score-staff-transpositions ( score -- pairs )
    staves>> [ f (item-staff-transpositions) ] map concat ;

! { { voice interval/f } ... } in score-voices order: the
! transposition each voice sounds under (its home staff's,
! however far a staff-change marker moves its engraving).
: score-voice-transpositions ( score -- pairs )
    score-staff-transpositions [| pair |
        pair first voices>>
        [ pair second 2array ] map
    ] map concat ;

! The one transposition every staff of the score shares,
! as { interval/f uniform? }: uniform? is t when all
! staves agree (all f counts, interval f), f when staves
! transpose differently and no single concert key exists.
:: uniform-transposition ( score -- interval/f uniform? )
    score score-staff-transpositions [ second ] map :> ivs
    ivs empty? [ f t ] [
        ivs first
        ivs [ ivs first transposition=? ] all?
    ] if ;

! Bar validation against the meter: each bar's total must
! equal the meter in force at that bar, except a pickup
! first bar, which must equal partial. Bars before any
! known meter are unchecked. This is a strict check, not a
! repair: a deliberately incomplete final bar, a volta
! ending sharing a bar, or a repeat bar whose total counts
! one pass (see event-duration) can all fail it; compare
! voice-bar-totals with effective-bar-times to inspect.
:: voice-bars-valid? ( voice initial-time partial -- ? )
    voice initial-time effective-bar-times :> times
    voice bars>> times zip [| pair index |
        index partial pair second (expected-bar-duration)
        [ pair first bar-total = ] [ t ] if*
    ] map-index [ ] all? ;

:: score-bars-valid? ( score -- ? )
    score score-voices
    [ score time>> score partial>> voice-bars-valid? ] map
    [ ] all? ;

! --- structured validation report ---
! validate-events / validate-voice / validate-score return a
! sequence of validation-issue tuples instead of a boolean,
! so a caller can show every problem with its location
! (0-based voice and bar indices, f when not applicable).
! Severity policy:
!   error   -- the score cannot engrave or sound as written:
!              unbalanced span, bar total against the meter,
!              conflicting key/meter/clef declarations at one
!              bar, tie to a different pitch or to nothing,
!              empty repeat body/alternatives, invalid
!              key/meter/clef/partial/duration/ratio values,
!              a jump structure that cannot be performed
!              (duplicate sign, several instructions,
!              missing or misplaced segno/fine/to-coda/coda
!              target, jump marker inside events), an
!              invalid lyric syllable, a lyric on a rest or
!              chord head, two syllables of one verse on
!              one event.
!   warning -- it engraves and sounds, but is probably not
!              what was meant: ratio more than 50 cents from
!              the spelling (12-TET, or 24-TET for a
!              quarter-tone spelling), nonstandard duration,
!              alter outside -2..2 or not a multiple of 1/2,
!              unknown mark kind, empty
!              volta ending among non-empty ones, degenerate
!              repeat, respelled (enharmonic) tie, a jump
!              sign no instruction uses, bars that never
!              play under a jump instruction, a lyric on a
!              grace note (LilyPond/ABC lyric lines drop it).
! Bar totals are errors because the meter is a declared
! contract, with the musical exceptions: a pickup first bar
! must equal partial, a final bar may complete the pickup
! (meter - partial), bars before any known meter are
! unchecked, and a bar containing a repeat-section is
! unchecked (its total spans several written bars, e.g.
! after fold-repeats). voice-bars-valid? / score-bars-valid?
! stay the strict predicates without the final-bar and
! repeat-bar exceptions. Span marks are checked in authored
! order (as spans-valid?); ties are checked in played order
! (repeats expanded), because a tie's target is the next
! sounded note. Validation assumes tuple shapes are as
! authored; it checks musical consistency, not arbitrary
! garbage, and never throws on the values it checks.

<PRIVATE

:: (issue) ( severity kind voice bar message -- issue )
    severity kind voice bar message validation-issue boa ;

CONSTANT: known-mark-kinds
    { "tie" "tenuto" "staccato" "accent" "marcato" "fermata"
      "prall" "mordent" "turn" "trill" "arpeggio"
      "slur-start" "slur-end" "phrase-slur-start"
      "phrase-slur-end" "cresc-start" "cresc-end" "dim-start"
      "dim-end" "beam-start" "beam-end" "pedal-start"
      "pedal-end" "ottava-start" "ottava-end" "grace"
      "forced-accidental" "cautionary-accidental"
      "parenthesized-accidental" "rehearsal" "notehead"
      "fingering"
      "text" "lyric" "spacer" "pp" "p" "mp" "mf" "f" "ff" "sfz"
      "metronome" "ritardando-start" "ritardando-end"
      "accelerando-start" "accelerando-end" "a-tempo"
      "pizzicato" "arco" "down-bow" "up-bow" "cue"
      "breath" "con-sordino" "senza-sordino"
      "roll" "flam" "drag" "instrument" }

! Located events are { event bar } pairs, containers
! (tuplet/repeat) included before their contents, in
! authored order.
DEFER: (flatten-located)

:: (flatten-located) ( events bar -- located )
    events [| event |
        {
            { [ event tuplet-group? ]
              [ event bar 2array 1array
                event events>> bar (flatten-located) append ] }
            { [ event repeat-section? ]
              [ event bar 2array 1array
                event body>> bar (flatten-located) append
                event alternatives>>
                [ bar (flatten-located) ] map concat append ] }
            [ event bar 2array 1array ]
        } cond
    ] map concat ;

! Played order: repeats expanded (body before each
! alternative; all-empty alternatives replay the body).
! With repeats? f -- the jumped-back pass of a D.C./D.S.
! -- a repeat-section plays its body with its last
! alternative once. Containers themselves are omitted.
DEFER: (played-located)

:: (played-located) ( events bar repeats? -- located )
    events [| event |
        {
            { [ event tuplet-group? ]
              [ event events>> bar repeats? (played-located) ] }
            { [ event repeat-section? ]
              [ repeats? [
                    event alternatives>> [| alt |
                        event body>> bar repeats? (played-located)
                        alt bar repeats? (played-located) append
                    ] map concat
                ] [
                    event body>> bar repeats? (played-located)
                    event alternatives>> dup empty?
                    [ drop { } ] [ last ] if
                    bar repeats? (played-located) append
                ] if ] }
            [ event bar 2array 1array ]
        } cond
    ] map concat ;

! Played order of a whole voice under a performance plan
! (jump-performance-plan entries). A plan index past the
! voice's bars contributes nothing.
:: (voice-played-located) ( voice plan -- located )
    plan [| entry |
        entry first voice bars>> ?nth [
            events>> entry first entry second (played-located)
        ] [ { } ] if*
    ] map concat ;

! The plan for validation: an unperformable jump
! structure falls back to written order for the tie
! check (the structure itself is reported as issues;
! validation never throws).
:: (tolerant-plan) ( markers bar-count -- entries )
    [ markers bar-count jump-performance-plan ]
    [ drop bar-count (written-plan) ] recover ;

:: (voice-located) ( voice quot -- located )
    voice bars>> [| bar index |
        bar events>> index quot call( events bar -- located )
    ] map-index concat ;

! Containers are skipped: flatten-located lists a tuplet
! or repeat-section before its contents, and event-marks
! recurses into containers, so counting both would double
! every mark inside one (a slur starting inside a triplet
! and ending after it read as unclosed).
: (located-marks) ( located -- pairs )
    [ first dup tuplet-group? swap repeat-section? or not ]
    filter
    [| pair |
        pair first event-marks
        [ pair second 2array ] map
    ] map concat ;

:: (span-issues) ( located voice -- issues )
    H{ } clone :> open { } :> issues!
    located (located-marks) [| pair |
        pair first :> mark pair second :> bar
        mark kind>> :> kind
        kind dynamic-kinds member? [
            { } "cresc" open set-at { } "dim" open set-at
        ] [
        kind { "a-tempo" "metronome" } member? [
            { } "ritardando" open set-at
            { } "accelerando" open set-at
        ] [
            kind span-kinds at :> family
            family [
                family open at { } or :> stack
                kind start-mark? [
                    stack bar suffix family open set-at
                ] [
                    stack empty? [
                        issues "error" "unbalanced-span" voice bar
                        kind " with no matching start" append
                        (issue) suffix issues!
                    ] [
                        stack but-last family open set-at
                    ] if
                ] if
            ] when
        ] if ] if
    ] each
    ! A pedal span may stay open to the end of the voice
    ! ("sempre Ped."); the MIDI layer releases it at the
    ! voice's end. A stray pedal-end is still an error.
    open [| family stack |
        family "pedal" = not [
            stack [| bar |
                issues "error" "unbalanced-span" voice bar
                "unclosed " family append " span" append
                (issue) suffix issues!
            ] each
        ] when
    ] assoc-each
    issues ;

:: (pitch-issues) ( pitch voice bar -- issues )
    pitch pitch? not [
        "error" "invalid-pitch" voice bar
        "event pitch is missing" (issue) 1array
    ] [
    { } :> issues!
    pitch ratio>> dup number? [ 0 > ] [ drop f ] if [
        pitch pitch-cents-deviation abs 50 > [
            issues "warning" "cents-deviation" voice bar
            "ratio is "
            pitch pitch-cents-deviation round >integer
            number>string append
            " cents from 12-TET spelling" append
            (issue) suffix issues!
        ] when
    ] [
        issues "error" "invalid-ratio" voice bar
        "pitch ratio is not positive" (issue) suffix issues!
    ] if
    pitch pitch-alter abs 2 > [
        issues "warning" "alter-out-of-range" voice bar
        "alter outside -2..2; projections may reject it"
        (issue) suffix issues!
    ] when
    pitch pitch-alter 2 * integer? [
        issues "warning" "alter-not-half-integer" voice bar
        "alter is not a multiple of 1/2; projections may reject it"
        (issue) suffix issues!
    ] unless
    issues ] if ;

:: (standard-duration?) ( duration -- ? )
    { 1 1/2 1/4 1/8 1/16 1/32 1/64 }
    [| base | duration base / { 1 3/2 7/4 } member? ] any? ;

:: (duration-issues) ( duration voice bar -- issues )
    duration dup number? [ 0 > ] [ drop f ] if [
        duration (standard-duration?) [ { } ] [
            "warning" "nonstandard-duration" voice bar
            "duration " duration number>string append
            " is not a single note value; use tied notes" append
            (issue) 1array
        ] if
    ] [
        "error" "invalid-duration" voice bar
        "duration is missing or not positive" (issue) 1array
    ] if ;

:: (mark-issues) ( mark voice bar -- issues )
    { } :> issues!
    mark kind>> :> kind
    kind known-mark-kinds member? not [
        issues "warning" "unknown-mark" voice bar
        "unknown mark kind " kind append
        (issue) suffix issues!
    ] when
    kind "text" = [
        mark value>> dup string? [ empty? not ] [ drop f ] if
        not [
            issues "error" "invalid-text-mark" voice bar
            "text mark value is not a non-empty string"
            (issue) suffix issues!
        ] when
        mark placement>> { f "above" "below" } member? not [
            issues "warning" "invalid-placement" voice bar
            "text placement is not above or below"
            (issue) suffix issues!
        ] when
    ] when
    kind "lyric" = [
        mark value>> valid-lyric-syllable? not [
            issues "error" "invalid-lyric" voice bar
            "lyric value is not a valid lyric-syllable"
            (issue) suffix issues!
        ] when
        mark placement>> [
            issues "warning" "invalid-placement" voice bar
            "lyric placement is unused; it should be f"
            (issue) suffix issues!
        ] when
    ] when
    kind "rehearsal" = [
        mark value>> valid-rehearsal-value? not [
            issues "error" "invalid-rehearsal" voice bar
            "rehearsal value is not f, a non-empty string or a positive integer"
            (issue) suffix issues!
        ] when
        mark placement>> [
            issues "warning" "invalid-placement" voice bar
            "rehearsal placement is unused; it should be f"
            (issue) suffix issues!
        ] when
    ] when
    kind "notehead" = [
        mark value>> valid-notehead? not [
            issues "error" "invalid-notehead" voice bar
            "notehead value is not normal, x, diamond or harmonic"
            (issue) suffix issues!
        ] when
        mark placement>> [
            issues "warning" "invalid-placement" voice bar
            "notehead placement is unused; it should be f"
            (issue) suffix issues!
        ] when
    ] when
    kind "ottava-start" = [
        mark value>> { -2 -1 1 2 } member? not [
            issues "warning" "invalid-ottava" voice bar
            "ottava level is not -2, -1, 1 or 2"
            (issue) suffix issues!
        ] when
    ] when
    kind "fingering" = [
        mark value>> dup integer? [ 0 5 between? ]
        [ drop f ] if not [
            issues "warning" "invalid-fingering" voice bar
            "fingering is not an integer in 0..5"
            (issue) suffix issues!
        ] when
    ] when
    kind "metronome" = [
        mark value>> valid-metronome-value? not [
            issues "error" "invalid-metronome" voice bar
            "metronome value is not { beat-duration bpm }"
            (issue) suffix issues!
        ] when
    ] when
    kind { "ritardando-start" "accelerando-start" }
    member? [
        mark value>> dup [ valid-bpm? ] [ drop t ] if not [
            issues "error" "invalid-tempo-target" voice bar
            "tempo span target is not a bpm in 4..1000"
            (issue) suffix issues!
        ] when
    ] when
    issues ;

:: (marks-issues) ( marks voice bar -- issues )
    marks [| mark | mark voice bar (mark-issues) ] map concat ;

:: (repeat-issues) ( event voice bar -- issues )
    { } :> issues!
    event body>> empty? [
        issues "error" "empty-repeat-body" voice bar
        "repeat body is empty" (issue) suffix issues!
    ] when
    event alternatives>> :> alts
    alts empty? [
        issues "error" "empty-repeat-alternatives" voice bar
        "repeat has no alternatives; it never plays"
        (issue) suffix issues!
    ] [
        alts [ empty? ] any?
        alts [ empty? ] all? not and [
            issues "warning" "empty-repeat-alternative"
            voice bar
            "empty volta ending among non-empty endings"
            (issue) suffix issues!
        ] when
        alts length 1 = alts first empty? and [
            issues "warning" "degenerate-repeat" voice bar
            "repeat plays its body once" (issue)
            suffix issues!
        ] when
    ] if
    issues ;

:: (tuplet-issues) ( event voice bar -- issues )
    { } :> issues!
    event events>> empty? [
        issues "error" "empty-tuplet" voice bar
        "tuplet has no events" (issue) suffix issues!
    ] when
    event scale>> dup number? [ 0 > ] [ drop f ] if not [
        issues "error" "invalid-tuplet-scale" voice bar
        "tuplet scale is not positive" (issue) suffix issues!
    ] when
    issues ;

! Lyric placement checks for one event. A lyric on a rest
! or a chord head cannot engrave where it sits (lyrics
! belong on the note or chord event), and two syllables
! of one verse on one event have no defined order in a
! lyric line: errors. A lyric on a grace note is a
! warning: MusicXML carries it, but LilyPond and ABC
! lyric lines do not align syllables on grace notes, so
! those projections drop it.
:: (lyric-event-issues) ( event voice bar -- issues )
    { } :> issues!
    event event-lyric-marks :> lyrics
    event rest-event? lyrics empty? not and [
        issues "error" "lyric-on-rest" voice bar
        "lyric syllable on a rest" (issue) suffix issues!
    ] when
    event chord-event? [
        event heads>> [| head |
            head marks>> lyric-marks empty? not [
                issues "error" "lyric-on-chord-head" voice bar
                "lyric syllable on a chord head; it belongs on the chord event"
                (issue) suffix issues!
            ] when
        ] each
    ] when
    lyrics [ lyric-mark-verse ] map sift :> verses
    verses length verses { } [| kept verse |
        verse kept member? [ kept ] [ kept verse suffix ] if
    ] reduce length > [
        issues "error" "duplicate-lyric-verse" voice bar
        "two lyric syllables of one verse on one event"
        (issue) suffix issues!
    ] when
    event grace-event? lyrics empty? not and [
        issues "warning" "lyric-on-grace" voice bar
        "lyric syllable on a grace note; LilyPond and ABC lyric lines drop it"
        (issue) suffix issues!
    ] when
    issues ;

! Placement checks for rehearsal, notehead and
! parenthesized-accidental marks. A rehearsal mark
! belongs on the event (note, chord or rest), once; on a
! chord head it has no engraving position, and on a
! grace note it would stand before the bar it heads
! (warning). A notehead or parenthesized accidental
! belongs on a note or one chord head, once each; on
! the chord event or a rest there is no head or
! accidental to change.
:: (notation-event-issues) ( event voice bar -- issues )
    { } :> issues!
    event dup note-event? swap chord-event? or
    event rest-event? or [
        event marks>> [ kind>> "rehearsal" = ] filter
        length 1 > [
            issues "error" "duplicate-rehearsal" voice bar
            "two rehearsal marks on one event"
            (issue) suffix issues!
        ] when
        event grace-event?
        event marks>> "rehearsal" has-mark? and [
            issues "warning" "rehearsal-on-grace" voice bar
            "rehearsal mark on a grace note; it stands before the bar"
            (issue) suffix issues!
        ] when
    ] when
    event chord-event? [
        event heads>> [| head |
            head marks>> "rehearsal" has-mark? [
                issues "error" "rehearsal-on-chord-head"
                voice bar
                "rehearsal mark on a chord head; it belongs on the chord event"
                (issue) suffix issues!
            ] when
            head marks>> [ kind>> "notehead" = ] filter
            length 1 > [
                issues "error" "duplicate-notehead" voice bar
                "two notehead marks on one chord head"
                (issue) suffix issues!
            ] when
        ] each
        event marks>> "notehead" has-mark? [
            issues "error" "notehead-on-chord" voice bar
            "notehead mark on a chord event; it belongs on each head"
            (issue) suffix issues!
        ] when
        event marks>>
        "parenthesized-accidental" has-mark? [
            issues "error" "parenthesized-on-chord" voice bar
            "parenthesized-accidental on a chord event; it belongs on each head"
            (issue) suffix issues!
        ] when
    ] when
    event note-event? [
        event marks>> [ kind>> "notehead" = ] filter
        length 1 > [
            issues "error" "duplicate-notehead" voice bar
            "two notehead marks on one note"
            (issue) suffix issues!
        ] when
    ] when
    event rest-event? [
        event marks>> "notehead" has-mark? [
            issues "error" "notehead-on-rest" voice bar
            "notehead mark on a rest" (issue) suffix issues!
        ] when
        event marks>>
        "parenthesized-accidental" has-mark? [
            issues "error" "parenthesized-on-rest" voice bar
            "parenthesized-accidental mark on a rest"
            (issue) suffix issues!
        ] when
    ] when
    issues ;

:: (percussion-head-issues) ( head voice bar -- issues )
    { } :> issues!
    head instrument>> percussion-instrument? not [
        issues "error" "unknown-percussion-instrument"
        voice bar
        "unknown percussion instrument: "
        head instrument>> append (issue) suffix issues!
    ] when
    head position>> dup [
        integer? not [
            issues "error" "invalid-percussion-position"
            voice bar
            "percussion position is not an integer staff step"
            (issue) suffix issues!
        ] when
    ] [ drop ] if
    head instrument>> percussion-gm-note not
    head instrument>> percussion-instrument? and [
        issues "warning" "percussion-no-gm-sound" voice bar
        "no General MIDI sound for "
        head instrument>> append
        "; silent in MIDI" append (issue) suffix issues!
    ] when
    head marks>> "tie" has-mark? [
        issues "warning" "tie-on-percussion" voice bar
        "tie mark on a percussion head; it does not sound"
        (issue) suffix issues!
    ] when
    issues ;

:: (event-issues) ( event voice bar -- issues )
    {
        { [ event note-event? ]
          [ event pitch>> voice bar (pitch-issues)
            event duration>> voice bar (duration-issues) append
            event marks>> voice bar (marks-issues) append
            event voice bar (lyric-event-issues) append
            event voice bar (notation-event-issues) append ] }
        { [ event chord-event? ]
          [ event heads>> empty?
            [ "error" "empty-chord" voice bar
              "chord has no heads" (issue) 1array ]
            [ { } ] if
            event heads>> [| head |
                head percussion-head? [
                    head voice bar (percussion-head-issues)
                ] [
                    head pitch>> voice bar (pitch-issues)
                ] if
                head marks>> voice bar (marks-issues) append
            ] map concat append
            event duration>> voice bar (duration-issues) append
            event marks>> voice bar (marks-issues) append
            event voice bar (lyric-event-issues) append
            event voice bar (notation-event-issues) append ] }
        { [ event rest-event? ]
          [ event duration>> voice bar (duration-issues)
            event marks>> voice bar (marks-issues) append
            event voice bar (lyric-event-issues) append
            event voice bar (notation-event-issues) append
            event marks>> "tie" has-mark?
            [ "warning" "tie-on-rest" voice bar
              "tie mark on a rest" (issue) 1array ]
            [ { } ] if append ] }
        { [ event tuplet-group? ]
          [ event voice bar (tuplet-issues) ] }
        { [ event repeat-section? ]
          [ event voice bar (repeat-issues) ] }
        { [ event jump-marker? ]
          [ "error" "misplaced-jump-marker" voice bar
            "jump marker " event kind>> append
            " inside events; it belongs on a bar" append
            (issue) 1array ] }
        { [ event clef-change-marker? ]
          [ event clef>> (valid-clef?) [ { } ] [
                "error" "invalid-clef" voice bar
                "invalid clef in mid-bar clef change"
                (issue) 1array
            ] if ] }
        { [ event staff-change-marker? ]
          [ event staff>> dup integer? [ 0 >= ] [ drop f ] if
            [ { } ] [
                "error" "invalid-staff-change" voice bar
                "staff-change target is not a non-negative integer"
                (issue) 1array
            ] if ] }
        [ { } ]
    } cond ;

:: (located-event-issues) ( located voice -- issues )
    located [| pair |
        pair first voice pair second (event-issues)
    ] map concat ;

:: (slot?) ( pair -- ? )
    pair first :> event
    event note-event? event chord-event? or
    event rest-event? or event grace-event? not and ;

:: (tied-pitches) ( event -- pitches )
    {
        { [ event note-event? ]
          [ event marks>> "tie" has-mark?
            [ event pitch>> 1array ] [ { } ] if ] }
        { [ event chord-event? ]
          [ event heads>> [| head |
                head marks>> "tie" has-mark?
                event marks>> "tie" has-mark? or
            ] filter [ pitch>> ] map ] }
        [ { } ]
    } cond ;

:: (target-pitches) ( event -- pitches )
    {
        { [ event note-event? ] [ event pitch>> 1array ] }
        { [ event chord-event? ]
          [ event heads>> [ note-head? ] filter
            [ pitch>> ] map ] }
        [ { } ]
    } cond ;

:: (tie-issues) ( located voice -- issues )
    located [ (slot?) ] filter :> slots
    { } :> issues!
    slots [| pair index |
        pair first (tied-pitches) :> tied
        tied empty? not [
            index 1 + slots length < [
                index 1 + slots nth :> next
                next first rest-event? [
                    issues "error" "tie-without-target"
                    voice pair second "tie into a rest"
                    (issue) suffix issues!
                ] [
                    tied [| pitch |
                        next first (target-pitches) [| target |
                            target pitch? pitch pitch? and [
                                target semi>> pitch semi>> =
                                target ratio>> pitch ratio>> =
                                and
                            ] [ f ] if
                        ] find nip :> match
                        match [
                            match step>> pitch step>> = not [
                                issues "warning" "tie-respelled"
                                voice pair second
                                "tie respells the pitch enharmonically"
                                (issue) suffix issues!
                            ] when
                        ] [
                            issues "error" "tie-pitch-mismatch"
                            voice pair second
                            "tie to a different pitch"
                            (issue) suffix issues!
                        ] if
                    ] each
                ] if
            ] [
                issues "error" "tie-without-target"
                voice pair second
                "tie with no following note"
                (issue) suffix issues!
            ] if
        ] when
    ] each-index
    issues ;

: (valid-key?) ( key -- ? )
    dup key-signature?
    [ [ tonic>> dup pitch?
        [ pitch-alter integer? ] [ drop f ] if ]
      [ mode>> mode-fifths-offsets key? ] bi and ]
    [ drop f ] if ;

! Jump declarations as { kind bar voice } triples from
! { voice index } pairs. Identical { kind bar }
! declarations in several voices are one sign.
:: (jump-declarations) ( voice-pairs -- declarations )
    voice-pairs [| pair |
        pair first bars>> [| bar index |
            bar bar-jump-markers
            [ index pair second 3array ] map
        ] map-index concat
    ] map concat ;

:: (find-decl) ( declarations kind -- decl/f )
    declarations [ first kind = ] find nip ;

! Jump structure issues over merged declarations.
! Errors: a sign declared at two bars, several jump
! instructions, a missing segno/fine/to-coda/coda
! target, a target outside the repeated section.
! Warnings: a sign no instruction uses, and bars that
! never play (after an al Fine instruction, or between
! the instruction and the coda sign).
:: (jump-issues) ( declarations bar-count -- issues )
    declarations [ first jump-kind? ] filter
    { } [| kept decl |
        kept [ first2 2array decl first2 2array = ] any?
        [ kept ] [ kept decl suffix ] if
    ] reduce :> decls
    { } :> issues!
    jump-kinds [| kind |
        decls [ first kind = ] filter dup length 1 > [
            rest [| decl |
                issues "error" "duplicate-jump-marker"
                decl third decl second
                "jump marker " kind append
                " declared at more than one bar" append
                (issue) suffix issues!
            ] each
        ] [ drop ] if
    ] each
    decls [ first jump-instruction-kind? ] filter
    :> instructions
    instructions length 1 > [
        instructions rest [| decl |
            issues "error" "multiple-jump-instructions"
            decl third decl second
            "more than one D.C./D.S. instruction"
            (issue) suffix issues!
        ] each
    ] when
    instructions length 1 = [
        instructions first :> instruction
        instruction first :> kind
        instruction second :> jump-bar
        kind { "ds-al-fine" "ds-al-coda" } member? :> ds?
        kind { "dc-al-fine" "ds-al-fine" } member? :> al-fine?
        ds? [
            decls "segno" (find-decl) [
                :> decl
                decl second jump-bar > [
                    issues "error" "jump-target-order"
                    decl third decl second
                    "segno after the D.S. instruction"
                    (issue) suffix issues!
                ] when
            ] [
                issues "error" "missing-jump-target"
                instruction third jump-bar
                kind " without a segno" append
                (issue) suffix issues!
            ] if*
        ] when
        ds? decls "segno" (find-decl) and
        [ decls "segno" (find-decl) second ] [ 0 ] if :> start
        al-fine? [
            decls "fine" (find-decl) [
                :> decl
                decl second start < decl second jump-bar > or [
                    issues "error" "jump-target-order"
                    decl third decl second
                    "Fine outside the repeated section"
                    (issue) suffix issues!
                ] when
            ] [
                issues "error" "missing-jump-target"
                instruction third jump-bar
                kind " without a Fine" append
                (issue) suffix issues!
            ] if*
            jump-bar bar-count 1 - < [
                issues "warning" "unplayed-bars"
                instruction third jump-bar
                "bars after the al Fine instruction never play"
                (issue) suffix issues!
            ] when
        ] [
            decls "to-coda" (find-decl) [
                :> decl
                decl second start < decl second jump-bar > or [
                    issues "error" "jump-target-order"
                    decl third decl second
                    "To Coda outside the repeated section"
                    (issue) suffix issues!
                ] when
            ] [
                issues "error" "missing-jump-target"
                instruction third jump-bar
                kind " without a To Coda" append
                (issue) suffix issues!
            ] if*
            decls "coda" (find-decl) [
                :> decl
                decl second jump-bar <= [
                    issues "error" "jump-target-order"
                    decl third decl second
                    "coda sign must follow the instruction"
                    (issue) suffix issues!
                ] when
                decl second jump-bar 1 + > [
                    issues "warning" "unplayed-bars"
                    instruction third jump-bar 1 +
                    "bars between the instruction and the coda sign never play"
                    (issue) suffix issues!
                ] when
            ] [
                issues "error" "missing-jump-target"
                instruction third jump-bar
                kind " without a coda sign" append
                (issue) suffix issues!
            ] if*
        ] if
        { kind }
        ds? [ "segno" suffix ] when
        al-fine? [ "fine" suffix ]
        [ "to-coda" suffix "coda" suffix ] if :> used
        decls [| decl |
            decl first used member? not
            decls decl first (find-decl) decl eq? and [
                issues "warning" "unused-jump-marker"
                decl third decl second
                "jump marker " decl first append
                " is not used by the instruction" append
                (issue) suffix issues!
            ] when
        ] each
    ] when
    instructions empty? [
        decls [| decl |
            decls decl first (find-decl) decl eq? [
                issues "warning" "unused-jump-marker"
                decl third decl second
                "jump marker " decl first append
                " with no D.C./D.S. instruction" append
                (issue) suffix issues!
            ] when
        ] each
    ] when
    issues ;

:: (bar-attribute-issues) ( bar voice index -- issues )
    { } :> issues!
    bar bar-time dup [ valid-time-signature? not ] [ drop f ]
    if [
        issues "error" "invalid-time" voice index
        "invalid time signature in bar attributes"
        (issue) suffix issues!
    ] when
    bar bar-key dup [ (valid-key?) not ] [ drop f ] if [
        issues "error" "invalid-key" voice index
        "invalid key signature in bar attributes"
        (issue) suffix issues!
    ] when
    bar bar-clef dup [ (valid-clef?) not ] [ drop f ] if [
        issues "error" "invalid-clef" voice index
        "invalid clef in bar attributes"
        (issue) suffix issues!
    ] when
    bar attributes>> dup [ "jumps" swap at ] [ drop f ] if
    :> jumps
    jumps [
        jumps sequence? jumps string? not and
        [ jumps [ dup string? [ jump-kind? ] [ drop f ] if ]
          all? ] [ f ] if [
            jump-kinds [| kind |
                jumps [ kind = ] filter length 1 >
            ] any? [
                issues "error" "duplicate-jump-marker"
                voice index
                "same jump marker twice on one bar"
                (issue) suffix issues!
            ] when
        ] [
            issues "error" "invalid-jump-marker" voice index
            "invalid jump markers in bar attributes"
            (issue) suffix issues!
        ] if
    ] when
    issues ;

:: (bar-duration-issue) ( bar index bar-count voice-index time pickup -- issues )
    time time valid-time-signature? and
    bar events>> [ repeat-section? ] any? not and [
        index 0 = pickup and
        [ pickup ] [ time time-signature-duration ] if
        :> expected
        bar bar-total :> total
        total expected = :> ok!
        index bar-count 1 - = index 0 > and pickup and [
            total time time-signature-duration pickup - =
            ok or ok!
        ] when
        ok [
            { }
        ] [
            "error" "bar-duration" voice-index index
            "bar total " total number>string append
            ", expected " append expected number>string append
            (issue) 1array
        ] if
    ] [ { } ] if ;

:: (bar-duration-issues) ( voice voice-index initial-time partial -- issues )
    partial dup number? [ ] [ drop f ] if :> pickup
    voice initial-time effective-bar-times :> times
    voice bars>> [| bar index |
        bar index voice bars>> length voice-index
        index times nth pickup (bar-duration-issue)
    ] map-index concat ;

:: (header-issues) ( initial-time partial -- issues )
    { } :> issues!
    initial-time initial-time valid-time-signature? not and [
        issues "error" "invalid-time" f f
        "invalid initial time signature" (issue)
        suffix issues!
    ] when
    partial [
        partial dup number? [ 0 > ] [ drop f ] if not
        initial-time valid-time-signature?
        partial number? and
        [ partial initial-time time-signature-duration >= ]
        [ f ] if or [
            issues "error" "invalid-partial" f f
            "pickup is not a positive part of a bar"
            (issue) suffix issues!
        ] when
    ] when
    issues ;

:: (issue=?) ( a b -- ? )
    a severity>> b severity>> =
    a kind>> b kind>> = and
    a voice>> b voice>> = and
    a bar>> b bar>> = and
    a message>> b message>> = and ;

: (dedupe-issues) ( issues -- issues' )
    { } [| kept issue |
        kept [ issue (issue=?) ] any?
        [ kept ] [ kept issue suffix ] if
    ] reduce ;

: (sort-issues) ( issues -- issues' )
    [ [ voice>> -1 or ] [ bar>> -1 or ] bi 2array ] sort-by ;

: (finish-issues) ( issues -- issues' )
    (dedupe-issues) (sort-issues) ;

! plan is the performance plan the tie check follows
! (the score plan in validate-score, so a jump declared
! in one voice governs every voice); jump? adds this
! voice's own jump-structure issues (validate-score
! checks the merged declarations instead).
:: (validate-voice-at) ( voice index initial-time partial header? plan jump? -- issues )
    voice [ (flatten-located) ] (voice-located) :> located
    located index (span-issues)
    located index (located-event-issues) append
    voice plan (voice-played-located) index
    (tie-issues) append
    jump? [
        voice index 2array 1array (jump-declarations)
        voice bars>> length (jump-issues) append
    ] when
    voice bars>> [| bar bar-index |
        bar index bar-index (bar-attribute-issues)
    ] map-index concat append
    voice index initial-time partial (bar-duration-issues)
    append
    voice bars>> empty?
    [ "warning" "empty-voice" index f "voice has no bars"
      (issue) 1array ]
    [ { } ] if append
    header?
    [ initial-time partial (header-issues) append ] when ;

PRIVATE>

! Span, tie, pitch, duration, mark and repeat checks over a
! flat event sequence; locations carry bar f. No meter or
! bar checks (there are no bars).
:: validate-events ( events -- issues )
    events f (flatten-located) :> located
    located f (span-issues)
    located f (located-event-issues) append
    events f t (played-located) f (tie-issues) append
    (finish-issues) ;

! All checks for one voice against the meter in force
! (initial-time, replaced by bar time changes) and pickup
! partial. Issue voice indices are f; validate-score fills
! them in.
:: validate-voice ( voice initial-time partial -- issues )
    voice f initial-time partial t
    voice voice-jump-markers voice bars>> length
    (tolerant-plan) t (validate-voice-at)
    (finish-issues) ;

<PRIVATE

DEFER: (item-staves)

: (item-staves) ( item -- staves )
    dup staff-group?
    [ staves>> [ (item-staves) ] map concat ]
    [ 1array ] if ;

! { { staff { { voice index } ... } } ... } in score order.
:: (score-staff-voices) ( score -- staffs )
    0 :> next!
    score staves>> [ (item-staves) ] map concat [| staff |
        staff staff voices>> [| voice |
            voice next 2array next 1 + next!
        ] map 2array
    ] map ;

! Declarations of one attribute kind: { voice bar value }
! triples for bars where quot ( bar -- value/f ) is truthy.
:: (declarations) ( voice-pairs quot -- declarations )
    voice-pairs [| pair |
        pair first bars>> [| bar index |
            bar quot call( bar -- value/f ) :> value
            value [ pair second index value 3array ] [ f ] if
        ] map-index sift
    ] map concat ;

! A declaration conflicting with the first declaration at
! the same bar is an error at the conflicting voice/bar.
:: (conflict-issues) ( declarations kind message eq -- issues )
    { } :> issues!
    declarations [| decl |
        declarations [ second decl second = ] find nip
        :> first-decl
        decl first-decl eq? not [
            decl third first-decl third eq call( a b -- ? )
            not [
                issues "error" kind decl first decl second
                message (issue) suffix issues!
            ] when
        ] when
    ] each
    issues ;

:: (score-header-issues) ( score -- issues )
    score time>> score partial>> (header-issues) :> issues!
    score score-key (valid-key?) not [
        issues "error" "invalid-key" f f
        "invalid initial key signature" (issue)
        suffix issues!
    ] when
    score swing>> dup [
        dup rational? [ dup 1/2 >= swap 1 < and ]
        [ drop f ] if not
    ] [ drop f ] if [
        issues "error" "invalid-swing" f f
        "swing is not a rational in [1/2, 1)" (issue)
        suffix issues!
    ] when
    score reference>> dup
    [ dup number? [ 0 > ] [ drop f ] if not ] [ drop f ] if [
        issues "warning" "invalid-reference" f f
        "reference pitch is not positive" (issue)
        suffix issues!
    ] when
    issues ;

! Staff-change targets are indices into the voice's
! staff group (an ungrouped staff is a group of one, so
! only target 0 is valid there). Collect
! { voice voice-index group-size } in score order; a
! nested group bounds its own voices.
DEFER: (staff-change-entries)

:: (staff-change-entries) ( item group-size next -- entries next' )
    item staff-group? [
        item staves>> [ (item-staves) ] map concat length
        :> size
        next :> n!
        item staves>> [| sub |
            sub size n (staff-change-entries) n!
        ] map concat n
    ] [
        next :> n!
        item voices>> [| voice |
            voice n group-size 3array n 1 + n!
        ] map n
    ] if ;

:: (staff-change-issues) ( score -- issues )
    0 :> next!
    score staves>> [| item |
        item 1 next (staff-change-entries) next!
    ] map concat [| entry |
        entry first [ (flatten-located) ] (voice-located)
        [| pair |
            pair first staff-change-marker? [
                pair first staff>> dup integer?
                [ entry third >= ] [ drop f ] if
            ] [ f ] if
        ] filter [| pair |
            "error" "invalid-staff-change" entry second
            pair second
            "staff-change target " pair first staff>>
            number>string append " is outside its staff group"
            append (issue)
        ] map
    ] map concat ;

! Transposition declarations: an invalid interval on a
! staff or staff-group, or a declaration conflicting with
! an enclosing group's, is an error. Redeclaring the
! inherited interval is not. Locations are f/f: the
! declaration belongs to a staff, not a voice or bar.
DEFER: (transposition-issues)

:: (transposition-issues) ( item inherited -- issues )
    item transposition>> :> declared
    { } :> issues!
    declared [
        declared valid-transposition? [
            inherited declared inherited
            transposition=? not and [
                issues "error" "conflicting-transposition" f f
                "transposition conflicts with enclosing "
                "staff-group transposition" append
                (issue) suffix issues!
            ] when
        ] [
            issues "error" "invalid-transposition" f f
            "invalid transposition interval on staff"
            (issue) suffix issues!
        ] if
    ] when
    declared dup valid-transposition? [ ] [ drop inherited ] if
    :> effective
    item staff-group? [
        issues item staves>>
        [ effective (transposition-issues) ] map concat
        append issues!
    ] when
    issues ;

:: (score-transposition-issues) ( score -- issues )
    score staves>> [ f (transposition-issues) ] map concat ;

! Part names and header strings: f or a non-empty string.
! compress-rests? is a boolean. Locations are f/f.
:: (valid-name?) ( value -- ? )
    value [
        value string? [ value empty? not ] [ f ] if
    ] [ t ] if ;

DEFER: (name-issues)

:: (name-issues) ( item -- issues )
    item name>> (valid-name?) [ { } ] [
        "error" "invalid-name" f f
        "part name is not a non-empty string" (issue) 1array
    ] if
    item staff-group? [
        item staves>> [ (name-issues) ] map concat append
    ] when ;

:: (score-name-issues) ( score -- issues )
    score staves>> [ (name-issues) ] map concat
    score subtitle>> (valid-name?) [ ] [
        "error" "invalid-name" f f
        "subtitle is not a non-empty string" (issue) suffix
    ] if
    score compress-rests?>> dup t = swap f = or [ ] [
        "error" "invalid-compress-rests" f f
        "compress-rests? is not a boolean" (issue) suffix
    ] if ;

! Ensemble groups: delimiter "bracket"/"brace"/f, barline?
! a boolean, at least two items to bundle (a one-item
! ensemble is a plain staff or group misdeclared).
DEFER: (ensemble-issues)

:: (ensemble-issues) ( item -- issues )
    item ensemble-group? [
        { } :> issues!
        item delimiter>> dup f =
        swap { "bracket" "brace" } member? or [
            issues "error" "invalid-ensemble-group" f f
            "ensemble delimiter is not bracket, brace or f"
            (issue) suffix issues!
        ] unless
        item barline?>> dup t = swap f = or [
            issues "error" "invalid-ensemble-group" f f
            "ensemble barline? is not a boolean"
            (issue) suffix issues!
        ] unless
        item staves>> length 2 >= [
            issues "error" "invalid-ensemble-group" f f
            "ensemble group bundles fewer than two items"
            (issue) suffix issues!
        ] unless
        issues
    ] [ { } ] if
    item staff-group? [
        item staves>> [ (ensemble-issues) ] map concat append
    ] when ;

:: (score-ensemble-issues) ( score -- issues )
    score staves>> [ (ensemble-issues) ] map concat ;

PRIVATE>

! All checks for a score: per-voice checks with voice
! indices filled in, plus score header checks and
! conflicting declarations -- meter score-wide, key and
! clef per staff (voices of one staff must agree at a bar;
! different staves may differ).
:: validate-score ( score -- issues )
    score (score-staff-voices) :> staffs
    staffs [ second ] map concat :> voice-pairs
    score (score-header-issues)
    staffs [| staff-pair |
        staff-pair first clef>> (valid-clef?)
        [ { } ]
        [ "error" "invalid-clef" f f
          "invalid staff clef" (issue) 1array ] if
    ] map concat append
    voice-pairs
    [ bar-time dup valid-time-signature? [ ] [ drop f ] if ]
    (declarations)
    "conflicting-time-change"
    "conflicting time changes at this bar" [ = ]
    (conflict-issues) append
    staffs [| staff-pair |
        staff-pair second
        [ bar-key dup (valid-key?) [ ] [ drop f ] if ]
        (declarations)
        "conflicting-key-change"
        "conflicting key changes in staff at this bar"
        [ key=? ] (conflict-issues)
        staff-pair second
        [ bar-clef dup (valid-clef?) [ ] [ drop f ] if ]
        (declarations)
        "conflicting-clef-change"
        "conflicting clef changes in staff at this bar"
        [ = ] (conflict-issues) append
    ] map concat append
    voice-pairs [ first bars>> length ] map
    dup empty? [ drop 0 ] [ supremum ] if :> bar-count
    voice-pairs (jump-declarations) bar-count
    (jump-issues) append
    score score-jump-markers bar-count (tolerant-plan)
    :> plan
    voice-pairs [| pair |
        pair first pair second score time>> score partial>>
        f plan f (validate-voice-at)
    ] map concat append
    score (staff-change-issues) append
    score (score-transposition-issues) append
    score (score-name-issues) append
    score (score-ensemble-issues) append
    (finish-issues) ;

: validation-errors ( issues -- errors )
    [ severity>> "error" = ] filter ;

: validation-warnings ( issues -- warnings )
    [ severity>> "warning" = ] filter ;

! True when the report has no errors (warnings may remain).
: validation-ok? ( issues -- ? )
    validation-errors empty? ;
