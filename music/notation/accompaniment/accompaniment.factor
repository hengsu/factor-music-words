! Factor Music Words -- accompaniment / texture generation.
!
! Input is a harmonic skeleton: a sequence of harmony-chord
! values, each a root pitch, a quality name and a length in
! quarter-note beats (or an explicit pitch set). Output is
! one voice-part in the notation model, barred by the meter
! in the options, ready to drop into a staff beside a melody;
! the two-hand textures at the end of the file instead
! return both hands (accompaniment-hands) or a grand-staff
! score (accompaniment-grand-staff).
!
!   [ f2 major-chord 3 chord-beats ,
!     bes2 major-chord 3 chord-beats ,
!     c3 dominant7-chord 3 chord-beats ,
!     f2 major-chord 3 chord-beats , ] progression
!   <accompaniment-options> { 3 4 } accompaniment-meter
!   oom-pah-voice
!
! Chord tones are spelled through music.notation.tuning's
! spelled, so ratios come from the current tonic/tuning
! context: under an F tonic in the septimal table the F
! major triad closes exactly, and a dominant seventh built
! on the tonic closes as 4:5:6:7. A dominant seventh built
! on the dominant degree does not close that way under the
! home anchor (its seventh is the table's fourth degree,
! 16/9 above the root); the anchored? option re-anchors
! the table at each chord root instead, so every chord is
! locally just at the price of common tones shifting by a
! comma between chords. The default keeps pitch identity
! consistent across the progression.
!
! Rootless special chords ride the same mechanism with
! the bass tone as root: italian-sixth (flat-6, 1,
! sharp-4 of the key, spelled from the flat-6), french-
! sixth (adding 2), german-sixth (adding flat-3) and
! common-tone-augmented-sixth (the german pitch set,
! function decorating the tonic) carry an augmented
! sixth { 5 10 } where dominant7 carries a minor
! seventh { 6 10 }, so spelling alone separates Ger+6
! from the enharmonic dominant seventh; common-tone-
! diminished7 (root, flat-3, flat-5, 6 above the
! decorated chord's root) likewise separates CTdim7
! from a diminished seventh proper. Roman tokens for
! these live in music.notation.roman.
!
! Voicing: "close" keeps the tones stacked from the root,
! "open" drops the second-highest tone an octave (drop-2).
! Either way the inversion actually used is the rotation
! (successive tones raised an octave) minimizing total
! semitone movement from the previous chord's voicing, so
! common tones stay put where the spelling allows, plus a
! doubling penalty (voicing-doubling-penalty, after Open
! Music Theory v2 part-writing): a doubled tendency tone
! (chordal seventh, diminished or augmented fifth) costs
! most, a doubled major third less, root and fifth least,
! and putting a tendency tone in the bass (third
! inversion, diminished fifth in the bass) costs more
! than a whole step of extra movement, while the
! root/fifth/third bass penalties are fractions that only
! break movement ties toward the plainer inversion. The
! generated candidates never double a tone themselves, so
! the doubled-tone part bites on explicit chords; the
! bass part is what steers generated inversions.
USING: accessors arrays assocs combinators kernel locals
       make math math.functions math.order
       music.notation music.notation.forms music.notation.model
       music.notation.sounding music.notation.tuning
       sequences sorting ;
IN: music.notation.accompaniment

! One harmony of the skeleton. root is a pitch (its
! register is the register the textures work in), quality
! a name from chord-qualities, beats the length in
! quarter-note beats, pitches f or, for quality
! "explicit", the chord tones themselves.
TUPLE: harmony-chord root quality beats pitches ;

! Generation options. meter is a { beats beat-type } time
! signature for barring; unit the pattern step duration as
! a whole-note fraction (1/8 eighths, 1/4 quarters);
! register an octave shift applied to every pitch; voicing
! "close" or "open"; dynamic f or a dynamic mark kind
! ("pp", "p", "mp", "mf", "f", "ff") placed on the first
! event; anchored? re-anchors the tuning table at each
! chord root (see header); melody f or a voice-part whose
! direction the countermelody answers in contrary motion;
! pedal the held pitch for pedal-voice; pattern the tone
! index pattern for ostinato-voice / pattern-voice.
TUPLE: accompaniment-options meter unit register voicing
       dynamic anchored? melody pedal pattern ;

: <accompaniment-options> ( -- options )
    { 4 4 } 1/8 0 "close" f f f f { 0 2 1 2 }
    accompaniment-options boa ;

:: accompaniment-meter ( options time -- options' )
    options clone time check-time-signature >>meter ;
:: accompaniment-unit ( options unit -- options' )
    unit dup number? [ 0 > ] [ drop f ] if
    [ "accompaniment unit must be positive" throw ] unless
    options clone unit >>unit ;
:: accompaniment-register ( options octaves -- options' )
    options clone octaves >>register ;
:: accompaniment-voicing ( options voicing -- options' )
    voicing { "close" "open" } member?
    [ "voicing must be close or open" throw ] unless
    options clone voicing >>voicing ;
:: accompaniment-dynamic ( options dynamic -- options' )
    options clone dynamic >>dynamic ;
:: accompaniment-anchored ( options anchored? -- options' )
    options clone anchored? >>anchored? ;
:: accompaniment-melody ( options melody -- options' )
    options clone melody >>melody ;

! --- skeleton authoring ---

: chord-qualities ( -- seq )
    { "major" "minor" "dominant7" "minor7" "major7"
      "diminished" "augmented" "sus4" "sus2"
      "half-diminished" "diminished7" "minor-major7"
      "italian-sixth" "french-sixth" "german-sixth"
      "common-tone-augmented-sixth"
      "common-tone-diminished7"
      "dominant9" "major9" "minor9" "dominant13"
      "dominant-flat9" "dominant-sharp11"
      "explicit" } ;

:: <harmony-chord> ( root quality -- chord )
    quality chord-qualities member?
    [ "unknown chord quality" throw ] unless
    root quality 4 f harmony-chord boa ;

: major-chord ( root -- chord ) "major" <harmony-chord> ;
: minor-chord ( root -- chord ) "minor" <harmony-chord> ;
: dominant7-chord ( root -- chord )
    "dominant7" <harmony-chord> ;
: minor7-chord ( root -- chord ) "minor7" <harmony-chord> ;
: major7-chord ( root -- chord ) "major7" <harmony-chord> ;
: diminished-chord ( root -- chord )
    "diminished" <harmony-chord> ;
: augmented-chord ( root -- chord )
    "augmented" <harmony-chord> ;
: sus4-chord ( root -- chord ) "sus4" <harmony-chord> ;
: sus2-chord ( root -- chord ) "sus2" <harmony-chord> ;
: half-diminished-chord ( root -- chord )
    "half-diminished" <harmony-chord> ;
: diminished7-chord ( root -- chord )
    "diminished7" <harmony-chord> ;
: italian-sixth-chord ( root -- chord )
    "italian-sixth" <harmony-chord> ;
: french-sixth-chord ( root -- chord )
    "french-sixth" <harmony-chord> ;
: german-sixth-chord ( root -- chord )
    "german-sixth" <harmony-chord> ;
: common-tone-augmented-sixth-chord ( root -- chord )
    "common-tone-augmented-sixth" <harmony-chord> ;
: common-tone-diminished7-chord ( root -- chord )
    "common-tone-diminished7" <harmony-chord> ;

! Tension qualities (OMT2 extension 8): the 9th is the
! compound 2nd { 8 14 }, the 13th the compound 6th
! { 12 21 }, flat-9 the compound flat-2 { 7 13 } and
! sharp-11 the compound sharp-4 { 10 18 }. Their ratios
! are whatever the spelling resolves to under the current
! tonic/tuning anchor: anchored at the root in the triadic
! table, flat-9 is 25/12 (the table's chromatic semitone
! 25/24, not 16/15) and sharp-11 is 45/16. The choice is
! the table's, stated here so it is reproducible.
: dominant9-chord ( root -- chord )
    "dominant9" <harmony-chord> ;
: major9-chord ( root -- chord ) "major9" <harmony-chord> ;
: minor9-chord ( root -- chord ) "minor9" <harmony-chord> ;
: dominant13-chord ( root -- chord )
    "dominant13" <harmony-chord> ;
: dominant-flat9-chord ( root -- chord )
    "dominant-flat9" <harmony-chord> ;
: dominant-sharp11-chord ( root -- chord )
    "dominant-sharp11" <harmony-chord> ;

:: chord-beats ( chord beats -- chord' )
    beats dup number? [ 0 > ] [ drop f ] if
    [ "chord beats must be positive" throw ] unless
    chord clone beats >>beats ;

! explicit-chord: the tones are given, not derived; root
! is recorded as the first pitch for bass textures.
:: explicit-chord ( pitches beats -- chord )
    pitches empty?
    [ "explicit chord needs pitches" throw ] when
    pitches first "explicit" beats pitches
    harmony-chord boa ;

! progression collects harmony-chord values authored with
! commas, like cmn collects events.
:: progression ( quot -- skeleton )
    [ quot call( -- ) ] { } make ;

<PRIVATE

! Quality -> { dstep dsemi } offsets from the root.
: (quality-offsets) ( quality -- offsets )
    H{
        { "major" { { 0 0 } { 2 4 } { 4 7 } } }
        { "minor" { { 0 0 } { 2 3 } { 4 7 } } }
        { "dominant7" { { 0 0 } { 2 4 } { 4 7 } { 6 10 } } }
        { "minor7" { { 0 0 } { 2 3 } { 4 7 } { 6 10 } } }
        { "major7" { { 0 0 } { 2 4 } { 4 7 } { 6 11 } } }
        { "diminished" { { 0 0 } { 2 3 } { 4 6 } } }
        { "augmented" { { 0 0 } { 2 4 } { 4 8 } } }
        { "sus4" { { 0 0 } { 3 5 } { 4 7 } } }
        { "sus2" { { 0 0 } { 1 2 } { 4 7 } } }
        { "half-diminished"
          { { 0 0 } { 2 3 } { 4 6 } { 6 10 } } }
        { "diminished7"
          { { 0 0 } { 2 3 } { 4 6 } { 6 9 } } }
        { "minor-major7"
          { { 0 0 } { 2 3 } { 4 7 } { 6 11 } } }
        { "italian-sixth"
          { { 0 0 } { 2 4 } { 5 10 } } }
        { "french-sixth"
          { { 0 0 } { 2 4 } { 3 6 } { 5 10 } } }
        { "german-sixth"
          { { 0 0 } { 2 4 } { 4 7 } { 5 10 } } }
        { "common-tone-augmented-sixth"
          { { 0 0 } { 2 4 } { 4 7 } { 5 10 } } }
        { "common-tone-diminished7"
          { { 0 0 } { 2 3 } { 4 6 } { 5 9 } } }
        { "dominant9"
          { { 0 0 } { 2 4 } { 4 7 } { 6 10 } { 8 14 } } }
        { "major9"
          { { 0 0 } { 2 4 } { 4 7 } { 6 11 } { 8 14 } } }
        { "minor9"
          { { 0 0 } { 2 3 } { 4 7 } { 6 10 } { 8 14 } } }
        { "dominant13"
          { { 0 0 } { 2 4 } { 4 7 } { 6 10 } { 12 21 } } }
        { "dominant-flat9"
          { { 0 0 } { 2 4 } { 4 7 } { 6 10 } { 7 13 } } }
        { "dominant-sharp11"
          { { 0 0 } { 2 4 } { 4 7 } { 6 10 } { 10 18 } } }
    } at ;

:: (shift-octaves) ( p octaves -- pitch' )
    p step>> octaves 7 * +
    p semi>> octaves 12 * +
    p ratio>> 2 octaves ^ * pitch boa ;

:: (tone-pitch) ( root offset anchored? -- pitch )
    root step>> offset first +
    root semi>> offset second + :> semi :> step
    anchored? [
        root [ step semi spelled ] with-tonic
    ] [ step semi spelled ] if ;

! Chord tones in root position, register-shifted. Explicit
! pitches are used as given (register still applies).
:: (tones) ( chord options -- pitches )
    chord quality>> "explicit" = [
        chord pitches>>
    ] [
        chord quality>> (quality-offsets)
        [ chord root>> swap options anchored?>> (tone-pitch) ]
        map
    ] if
    [ options register>> (shift-octaves) ] map ;

! --- voicing choice ---

:: (rotation) ( tones k -- voicing )
    tones k head [ 1 (shift-octaves) ] map
    tones k tail append
    [ semi>> ] sort-by ;

:: (drop-2) ( tones -- voicing )
    tones length 3 < [ tones ] [
        tones but-last last -1 (shift-octaves)
        tones but-last but-last swap suffix
        tones last suffix [ semi>> ] sort-by
    ] if ;

:: (voicing-candidates) ( tones options -- candidates )
    options voicing>> "open" = [ tones (drop-2) ] [ tones ] if
    :> base
    base length <iota> [ base swap (rotation) ] map ;

! Movement from the previous voicing: each candidate tone
! to its nearest previous tone, summed. Common tones cost
! 0, which is what keeps them in place.
:: (movement) ( previous candidate -- semitones )
    previous empty? [ 0 ] [
        candidate [| pitch |
            previous [ semi>> pitch semi>> - abs ] map infimum
        ] map sum
    ] if ;

! Doubling penalty of one tone by its offset from the
! root: tendency tones (seventh, diminished/augmented
! fifth) never double, major third avoids, root free.
:: (tone-doubling-penalty) ( offset -- penalty )
    {
        { [ offset { 0 0 } = ] [ 0 ] }
        { [ offset first 6 = ] [ 8 ] }
        { [ offset { { 4 6 } { 4 8 } } member? ] [ 6 ] }
        { [ offset { 2 4 } = ] [ 2 ] }
        { [ offset { 2 3 } = ] [ 1/2 ] }
        { [ offset { 4 7 } = ] [ 1/4 ] }
        [ 2 ]
    } cond ;

:: (pc-of) ( pitch -- pc )
    pitch step>> 7 floored-mod
    pitch semi>> 12 floored-mod 2array ;

:: (offset-of) ( root pitch -- offset )
    pitch step>> root step>> - 7 floored-mod
    pitch semi>> root semi>> - 12 floored-mod 2array ;

! Penalty of a voicing against its root: each doubled
! pitch class beyond the first occurrence, plus the bass
! tone's inversion penalty (fractions for root/fifth/
! third, whole steps for a tendency-tone bass).
:: (voicing-doubling-penalty) ( root voicing -- penalty )
    voicing [ (pc-of) ] map :> pcs
    voicing [| pitch index |
        pitch (pc-of) pcs index head member? [
            root pitch (offset-of)
            (tone-doubling-penalty)
        ] [ 0 ] if
    ] map-index sum
    voicing [ semi>> ] sort-by first :> bass
    root bass (offset-of) :> bass-offset
    bass-offset (tone-doubling-penalty) 4 / + ;

! The first chord keeps its authored shape (root position
! or drop-2): the penalty steers inversions in context,
! it does not re-voice the opening.
:: (choose-voicing) ( tones previous options -- voicing )
    tones options (voicing-candidates)
    [ dup previous swap (movement)
      previous empty? [ 0 ] [
          over tones first swap
          (voicing-doubling-penalty)
      ] if +
      2array ] map
    [ second ] sort-by first first ;

! --- event builders ---

:: (note) ( pitch duration -- event )
    pitch duration { } note-event boa ;

:: (chord-of) ( pitches duration -- event )
    pitches [ { } note-head boa ] map duration { }
    chord-event boa ;

! Step durations filling total in unit steps; a remainder
! shorter than the unit becomes a final short step.
DEFER: (step-durations)

:: (step-durations) ( total unit -- durations )
    total unit <= [ total 1array ] [
        total unit - unit (step-durations) unit prefix
    ] if ;

:: (floored-div) ( x y -- n )
    x y / floor >integer ;

! The tone at a virtual index: indices wrap through the
! tones, each full cycle an octave up (negative indices
! wrap downward), so arpeggios can run past one octave.
:: (tone-at) ( tones index -- pitch )
    tones length :> n
    index n floored-mod tones nth
    index n (floored-div) (shift-octaves) ;

:: (pattern-events) ( tones indices durations -- events )
    durations [| duration i |
        tones i indices length mod indices nth (tone-at)
        duration (note)
    ] map-index ;

:: (arpeggio-indices) ( texture count steps -- indices )
    {
        { [ texture "arpeggio-up" = ]
          [ steps <iota> ] }
        { [ texture "arpeggio-down" = ]
          [ steps <iota> [ count 1 - swap - ] map ] }
        [ steps <iota> [| i |
              count 1 <= [ 0 ] [
                  count 2 * 2 - :> period
                  i period mod :> r
                  r count < [ r ] [ period r - ] if
              ] if
          ] map ]
    } cond ;

:: (alberti-pattern) ( count -- indices )
    count 4 >= [ { 0 3 1 2 } ] [ { 0 2 1 2 } ] if ;

! Oom-pah: one beat of bass root, then chord stabs of the
! upper tones (the voicing without the root pitch class,
! as in the night piece's left hand) in unit steps. A
! segment of one beat or less is a single full chord.
:: (oom-pah-events) ( chord tones voicing options -- events )
    chord beats>> 4 / :> total
    total 1/4 <= [ voicing total (chord-of) 1array ] [
        tones first 1/4 (note) :> bass
        voicing [| pitch |
            pitch step>> 7 floored-mod
            tones first step>> 7 floored-mod =
            pitch semi>> 12 floored-mod
            tones first semi>> 12 floored-mod = and not
        ] filter :> upper!
        upper empty? [ voicing upper! ] when
        total 1/4 - options unit>> (step-durations)
        [ upper swap (chord-of) ] map bass prefix
    ] if ;

! Walking bass: quarter-note steps. Root first, approach
! note (a diatonic step and semitone below the next root,
! spelled in context) last, fifth and third alternating
! between. The final chord approaches nothing, so its
! last step is the fifth.
:: (approach-pitch) ( chord options -- pitch )
    chord root>> :> root
    root step>> 1 - root semi>> 1 - spelled
    options register>> (shift-octaves) ;

:: (walking-events) ( chord tones next options -- events )
    chord beats>> 4 / 1/4 (step-durations) :> durations
    durations [| duration i |
        {
            { [ i zero? ] [ tones first ] }
            { [ i durations length 1 - = ]
              [ next [ next options (approach-pitch) ]
                [ tones 2 swap nth ] if ] }
            { [ i odd? ] [ tones 2 swap nth ] }
            [ tones second ]
        } cond duration (note)
    ] map-index ;

! Countermelody: unit steps, each the chord tone (in any
! of three octaves around the voicing) minimizing leap
! from the previous note, with a repeat penalty and a
! contrary-motion penalty against the melody direction
! over this segment. Root pitch class carries a small
! penalty so the line prefers colour tones.
:: (countermelody-step) ( tones previous direction
                          -- pitch )
    { -1 0 1 } [| octave |
        tones [ octave (shift-octaves) ] map
    ] map concat :> candidates
    candidates [| pitch |
        pitch pitch semi>> previous semi>> - abs
        pitch semi>> previous semi>> = [ 2 ] [ 0 ] if +
        direction 0 > pitch semi>> previous semi>> > and
        [ 3 ] [ 0 ] if +
        direction 0 < pitch semi>> previous semi>> < and
        [ 3 ] [ 0 ] if +
        pitch step>> 7 floored-mod
        tones first step>> 7 floored-mod = [ 1/2 ] [ 0 ] if +
        2array
    ] map [ second ] sort-by first first ;

DEFER: (countermelody-events)

:: (countermelody-events) ( tones durations previous
                            direction -- events pitch' )
    durations empty? [ { } previous ] [
        tones previous direction (countermelody-step)
        :> pitch
        tones durations rest pitch direction
        (countermelody-events) :> last :> rest-events
        rest-events pitch durations first (note) prefix
        last
    ] if ;

! Melody direction over [onset, onset+beats): sign of the
! cents difference between the last melody pitch starting
! before the segment ends and the first at or after the
! segment starts; 0 with no melody or one pitch.
:: (melody-direction) ( options onset beats -- direction )
    options melody>> dup [ drop 0 ] [
        >sounding :> events
        events [ first onset >= ] filter
        [ first onset beats + < ] filter :> inside
        inside length 2 < [ 0 ] [
            inside last second ratio-cents
            inside first second ratio-cents - :> diff
            diff 0 > [ 1 ] [ diff 0 < [ -1 ] [ 0 ] if ] if
        ] if
    ] if ;

:: (segment-events) ( texture chord tones voicing next
                      previous-pitch onset options
                      -- events pitch' )
    chord beats>> 4 / :> total
    total options unit>> (step-durations) :> durations
    {
        { [ texture "oom-pah" = ]
          [ chord tones voicing options (oom-pah-events)
            voicing last ] }
        { [ texture "alberti" = ]
          [ tones tones length (alberti-pattern) durations
            (pattern-events) voicing last ] }
        { [ texture "block-chords" = ]
          [ durations [ voicing swap (chord-of) ] map
            voicing last ] }
        { [ texture "walking-bass" = ]
          [ chord tones next options (walking-events)
            tones first ] }
        { [ texture "countermelody" = ]
          [ previous-pitch
            [ voicing last 1 (shift-octaves) ] unless*
            :> start
            tones durations start
            options onset chord beats>> (melody-direction)
            (countermelody-events) ] }
        { [ texture "pedal" = ]
          [ options pedal>>
            [ "pedal-voice needs a pedal pitch" throw ]
            unless
            options pedal>> total (note) 1array
            voicing last ] }
        { [ texture "ostinato" = ]
          [ tones options pattern>> durations
            (pattern-events) voicing last ] }
        { [ texture "arpeggio-up" =
            texture "arpeggio-down" = or
            texture "arpeggio-up-down" = or ]
          [ tones
            texture tones length durations length
            (arpeggio-indices) durations (pattern-events)
            voicing last ] }
        [ "unknown accompaniment texture" throw ]
    } cond ;

DEFER: (generate-segments)

:: (generate-segments) ( skeleton index previous-voicing
                         previous-pitch onset texture
                         options -- events )
    index skeleton length >= [ { } ] [
        index skeleton nth :> chord
        chord options (tones) :> tones
        tones previous-voicing options (choose-voicing)
        :> voicing
        index 1 + skeleton length <
        [ index 1 + skeleton nth ] [ f ] if :> next
        texture chord tones voicing next previous-pitch
        onset options (segment-events)
        :> pitch' :> events
        skeleton index 1 + voicing pitch'
        onset chord beats>> + texture options
        (generate-segments) events swap append
    ] if ;

! The dynamic lands on the first sounding event (a
! two-hand right hand may open with a rest).
:: (with-dynamic) ( events dynamic -- events' )
    dynamic events [ rest-event? not ] any? and [
        events [ rest-event? not ] find drop :> index
        events index head
        index events nth clone
        index events nth marks>>
        dynamic <mark> suffix >>marks suffix
        events index 1 + tail append
    ] [ events ] if ;

PRIVATE>

: accompaniment-textures ( -- seq )
    { "oom-pah" "alberti" "arpeggio-up" "arpeggio-down"
      "arpeggio-up-down" "block-chords" "walking-bass"
      "countermelody" "pedal" "ostinato" } ;

! chord-tones: the skeleton chord's tones in root
! position under the current tonic/tuning context (the
! unanchored resolution; see the header on anchored?).
:: chord-tones ( chord -- pitches )
    chord <accompaniment-options> (tones) ;

! voicing-doubling-penalty: the doubling/inversion
! penalty choose-voicing adds to movement (see header).
: voicing-doubling-penalty ( root voicing -- penalty )
    (voicing-doubling-penalty) ;

! accompaniment-voice: generate one voice of the named
! texture over the skeleton. Bars follow the options
! meter (rebar-events/time, so events tie-split at
! barlines into writable durations); a skeleton whose
! total is not a whole number of bars leaves a short
! final bar, as re-barring does elsewhere.
:: accompaniment-voice ( skeleton texture options -- voice )
    skeleton empty?
    [ "accompaniment skeleton is empty" throw ] when
    skeleton [ beats>> 0 > ] all?
    [ "chord beats must be positive" throw ] unless
    texture accompaniment-textures member?
    [ "unknown accompaniment texture" throw ] unless
    skeleton 0 { } f 0 texture options (generate-segments)
    options dynamic>> (with-dynamic)
    options meter>> dup time-signature-duration
    rebar-events/time f voice-part boa ;

: oom-pah-voice ( skeleton options -- voice )
    "oom-pah" swap accompaniment-voice ;
: alberti-voice ( skeleton options -- voice )
    "alberti" swap accompaniment-voice ;
: arpeggio-up-voice ( skeleton options -- voice )
    "arpeggio-up" swap accompaniment-voice ;
: arpeggio-down-voice ( skeleton options -- voice )
    "arpeggio-down" swap accompaniment-voice ;
: arpeggio-up-down-voice ( skeleton options -- voice )
    "arpeggio-up-down" swap accompaniment-voice ;
: block-chord-voice ( skeleton options -- voice )
    "block-chords" swap accompaniment-voice ;
: walking-bass-voice ( skeleton options -- voice )
    "walking-bass" swap accompaniment-voice ;
: countermelody-voice ( skeleton options -- voice )
    "countermelody" swap accompaniment-voice ;
: ostinato-voice ( skeleton options -- voice )
    "ostinato" swap accompaniment-voice ;

! pattern-voice: ostinato with the tone-index pattern
! stated at the call site. Indices wrap through the
! tones with octave carry, so { 0 2 4 } over a triad
! climbs root-fifth-root-octave.
:: pattern-voice ( skeleton pattern options -- voice )
    skeleton "ostinato"
    options clone pattern >>pattern accompaniment-voice ;

! pedal-voice: one held pitch under the whole skeleton,
! one note per chord segment (barlines tie-split it).
:: pedal-voice ( skeleton pitch options -- voice )
    skeleton "pedal"
    options clone pitch >>pedal accompaniment-voice ;

! --- two-hand accompaniment ---
!
! The one-voice textures above state the harmony in a
! single staff. The two-hand textures split the work the
! way a pianist does: the left hand owns the bass (root,
! fifth, walking line) in the skeleton's register, the
! right hand owns the chord body (stabs, Alberti figure,
! arpeggio, block chords) an octave or more above. The
! right-hand register is chosen once for the whole
! skeleton -- the smallest whole-octave shift, at least
! one octave, that puts every right-hand tone strictly
! above every left-hand tone -- so the hands never cross
! and the right hand does not jump register mid-piece.
! Right-hand voicings still choose inversions by minimal
! movement plus the doubling penalty, as in one voice.
!
!   skeleton "oom-pah" opts accompaniment-hands
!     ! => { right-hand-voice left-hand-voice }
!   skeleton "stride" opts accompaniment-grand-staff
!     ! => piano-staff score, right hand treble,
!     !    left hand bass, meter from the options

<PRIVATE

:: (rest) ( duration -- event )
    duration { } rest-event boa ;

! Upper tones of a voicing: everything but the root
! pitch class (the left hand has the root). Falls back
! to the whole voicing when nothing else remains.
:: (upper-tones) ( tones voicing -- upper )
    voicing [| pitch |
        pitch (pc-of) tones first (pc-of) = not
    ] filter dup empty? [ drop voicing ] when ;

! Whole-octave right-hand shift: at least 1, and enough
! that the lowest right-hand tone clears the highest
! left-hand tone over the whole skeleton.
:: (right-hand-shift) ( skeleton options -- octaves )
    skeleton [ options (tones) ] map concat
    [ semi>> ] map dup infimum swap supremum
    :> lh-max :> rh-min
    lh-max rh-min 12 + - :> gap
    gap 0 < [ 1 ] [ gap 12 /i 2 + ] if ;

:: (split-total) ( total -- first second )
    total 2 / dup total swap - ;

! One segment of a two-hand texture, as { rh lh } event
! sequences. tones/voicing are the left-hand register;
! rh-tones/rh-voicing the shifted right hand.
:: (hands-segment) ( texture chord tones voicing
                     rh-tones rh-voicing next options
                     -- rh-events lh-events )
    chord beats>> 4 / :> total
    total options unit>> (step-durations) :> durations
    rh-tones rh-voicing (upper-tones) :> upper
    {
        { [ texture "oom-pah" = ]
          [ total 1/4 <= [
                rh-voicing total (chord-of) 1array
                tones first total (note) 1array
            ] [
                total 1/4 - options unit>> (step-durations)
                [ upper swap (chord-of) ] map
                1/4 (rest) prefix
                tones first 1/4 (note)
                total 1/4 - (rest) 2array
            ] if ] }
        { [ texture "alberti" = ]
          [ rh-tones rh-tones length (alberti-pattern)
            durations (pattern-events)
            tones first total (note) 1array ] }
        { [ texture "arpeggio" = ]
          [ rh-tones
            "arpeggio-up-down" rh-tones length
            durations length (arpeggio-indices)
            durations (pattern-events)
            total (split-total) :> second-half :> first-half
            tones first first-half (note)
            tones length 3 >=
            [ tones 2 swap nth ] [ tones last ] if
            second-half (note) 2array ] }
        { [ texture "block-chords" = ]
          [ durations [ rh-voicing swap (chord-of) ] map
            tones first total (note) 1array ] }
        { [ texture "walking" = ]
          [ total 1/4 (step-durations)
            [| duration i |
                i odd? [ upper duration (chord-of) ]
                [ duration (rest) ] if
            ] map-index
            chord tones next options (walking-events) ] }
        { [ texture "stride" = ]
          [ total 1/4 (step-durations) :> quarters
            quarters [| duration i |
                i odd? [ upper duration (chord-of) ]
                [ duration (rest) ] if
            ] map-index
            quarters [| duration i |
                i odd? [ duration (rest) ] [
                    i 4 mod zero? [ tones first ] [
                        tones length 3 >=
                        [ tones 2 swap nth ]
                        [ tones last ] if
                    ] if duration (note)
                ] if
            ] map-index ] }
        [ "unknown two-hand texture" throw ]
    } cond ;

DEFER: (generate-hands)

:: (generate-hands) ( skeleton index previous-voicing
                      texture shift options
                      -- rh-events lh-events )
    index skeleton length >= [ { } { } ] [
        index skeleton nth :> chord
        chord options (tones) :> tones
        tones [ shift (shift-octaves) ] map :> rh-tones
        rh-tones previous-voicing options (choose-voicing)
        :> rh-voicing
        index 1 + skeleton length <
        [ index 1 + skeleton nth ] [ f ] if :> next
        texture chord tones tones rh-tones rh-voicing
        next options (hands-segment)
        :> lh-events :> rh-events
        skeleton index 1 + rh-voicing texture shift
        options (generate-hands)
        :> lh-rest :> rh-rest
        rh-events rh-rest append
        lh-events lh-rest append
    ] if ;

:: (events>voice) ( events options -- voice )
    events options meter>> dup time-signature-duration
    rebar-events/time f voice-part boa ;

PRIVATE>

: two-hand-textures ( -- seq )
    { "oom-pah" "alberti" "arpeggio" "block-chords"
      "walking" "stride" } ;

! accompaniment-hands: both hands over the skeleton, as
! { right-hand-voice left-hand-voice }. The dynamic, if
! any, lands on the right hand's first event. Bars follow
! the options meter in each hand independently.
:: accompaniment-hands ( skeleton texture options -- hands )
    skeleton empty?
    [ "accompaniment skeleton is empty" throw ] when
    skeleton [ beats>> 0 > ] all?
    [ "chord beats must be positive" throw ] unless
    texture two-hand-textures member?
    [ "unknown two-hand texture" throw ] unless
    skeleton 0 { } texture
    skeleton options (right-hand-shift) options
    (generate-hands) :> lh-events :> rh-events
    rh-events options dynamic>> (with-dynamic)
    options (events>voice)
    lh-events options (events>voice) 2array ;

: oom-pah-hands ( skeleton options -- hands )
    "oom-pah" swap accompaniment-hands ;
: alberti-hands ( skeleton options -- hands )
    "alberti" swap accompaniment-hands ;
: arpeggio-hands ( skeleton options -- hands )
    "arpeggio" swap accompaniment-hands ;
: block-chord-hands ( skeleton options -- hands )
    "block-chords" swap accompaniment-hands ;
: walking-hands ( skeleton options -- hands )
    "walking" swap accompaniment-hands ;
: stride-hands ( skeleton options -- hands )
    "stride" swap accompaniment-hands ;

! accompaniment-grand-staff: the two hands as a piano
! score (right hand treble, left hand bass), meter from
! the options. Tonic, mode and tuning name keep the
! <score> defaults; set them with the slot writers, as
! the generation context is the caller's tonic/tuning.
:: accompaniment-grand-staff ( skeleton texture options
                               -- score )
    skeleton texture options accompaniment-hands :> hands
    hands first 1array treble-staff
    hands second 1array bass-staff
    2array piano-staff 1array <score>
    options meter>> >>time ;
