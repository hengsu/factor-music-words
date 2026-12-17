! Factor Music Words -- galant schemata.
!
! A galant schema (Open Music Theory v2, the galant
! schemata part, after Gjerdingen) is a stock two-voice
! prototype: a melody degree sequence over a bass degree
! sequence, placed on strong and weak beats, with a
! formal function -- opening, responding, connecting,
! pre-cadential, cadential or post-cadential. The
! prototype is abstract; ornament, register and texture
! are the realization's business (music.notation.develop
! decorates the melody, music.notation.accompaniment
! fills the harmony). This vocabulary holds the table,
! realizes it as two voices, chains schemata into a
! sentence, derives the harmonic skeleton accompaniment
! consumes, and measures what just intonation does to
! the type.
!
! Degree specs are { degree alter }: degree 1..7 from
! the tonic letter, alter one of "d" diatonic to the
! mode (in minor 3, 6 and 7 are flat), "n" the major-
! scale natural (the leading tone in minor), "f" flat
! against the major scale (Monte's flat-7 and flat-6,
! Quiescenza's flat-7) and "s" sharp against it
! (Fonte's sharp-1, the sharp-4 of Monte, Indugio and
! the converging cadence). A melody stage is a sequence
! of degree specs: one note filling the stage, or two
! (Monte's 1-flat7 and 2-1) splitting it. The bass is
! one degree spec per stage; a pedal bass (Ponte,
! Quiescenza) repeats its degree, and Cadenza Doppia's
! 5...1 is written out over its four stages. Each stage
! also carries its intended harmony as a roman token,
! major and minor separately, so schema>skeleton is a
! roman>skeleton parse and roman reads the progression
! back (the tests check every schema in both modes).
!
! Realization: one stage is a half note in 4/4, melody
! degree 1 at the tonic pitch, bass degree 1 an octave
! below. A schema whose first beat is weak starts with
! a half-bar pickup (the score's partial), the final
! stage completing it; an odd stage count lengthens
! the final stage to a whole note, as a cadence does.
! Pitches resolve under the current tonic/tuning
! context with the schema tonic as anchor, so the same
! prototype sounds under each tuning table. A chain
! concatenates stages and re-bars the whole sentence:
! only the first schema's weak start makes a pickup,
! later schemata keep their strong/weak pattern
! relative to the stage grid.
!
! The type is tuning-independent; its sound is not.
! Prinner's parallel sixths, Romanesca's descending
! fifths and the rest ask each simultaneity to close
! justly at once, which a fixed table anchored at the
! tonic cannot always do: the comma has to sit
! somewhere. schema-ji-report measures a realization
! with music.notation.analysis -- mean and max
! deviation under a named table, how much of that an
! anchored retuning (re-anchoring at each stage's bass)
! absorbs, and the meantone comparison, meantone being
! the temperament the galant style was written in.
USING: accessors arrays assocs combinators formatting
       hashtables kernel locals make math math.parser
       music.notation music.notation.accompaniment
       music.notation.analysis music.notation.forms
       music.notation.model music.notation.roman
       music.notation.tuning sequences
       sequences.generalizations sorting strings ;
IN: music.notation.schema

! One galant schema. name is the kebab-case key, title
! the display name, function one of schema-functions,
! beats the strong/weak placement ("S"/"W") per stage,
! melody a sequence of stages (each a sequence of
! { degree alter } specs), bass one spec per stage,
! major/minor the intended roman token per stage.
TUPLE: galant-schema name title function beats melody
       bass major minor ;

: schema-functions ( -- seq )
    { "opening" "responding" "connecting"
      "pre-cadential" "cadential" "post-cadential" } ;

<PRIVATE

! The table, after OMT2 section 4 (opening gambits,
! responding/connecting, pre-cadential, cadential,
! post-cadential). Degree specs: { degree alter },
! alter "d"/"n"/"f"/"s" as in the header.
CONSTANT: (table)
    {
    ! --- opening ---
    { "romanesca" "Romanesca" "opening"
      { "S" "W" "S" "W" }
      { { { 1 "d" } } { { 5 "d" } } { { 1 "d" } }
        { { 1 "d" } } }
      { { 1 "d" } { 7 "n" } { 6 "d" } { 3 "d" } }
      { "I" "V6" "vi" "I6" }
      { "i" "V6" "VI" "i6" } }
    { "do-re-mi" "Do-Re-Mi" "opening"
      { "S" "W" "S" }
      { { { 1 "d" } } { { 2 "d" } } { { 3 "d" } } }
      { { 1 "d" } { 7 "n" } { 1 "d" } }
      { "I" "V6" "I" }
      { "i" "V6" "i" } }
    { "sol-fa-mi" "Sol-Fa-Mi" "opening"
      { "W" "S" "W" "S" }
      { { { 5 "d" } } { { 4 "d" } } { { 4 "d" } }
        { { 3 "d" } } }
      { { 1 "d" } { 2 "d" } { 7 "n" } { 1 "d" } }
      { "I" "ii" "V65" "I" }
      { "i" "ii°" "V65" "i" } }
    { "meyer" "Meyer" "opening"
      { "W" "S" "W" "S" }
      { { { 1 "d" } } { { 7 "n" } } { { 4 "d" } }
        { { 3 "d" } } }
      { { 1 "d" } { 2 "d" } { 7 "n" } { 1 "d" } }
      { "I" "V43" "V65" "I" }
      { "i" "V43" "V65" "i" } }
    { "aprile" "Aprile" "opening"
      { "S" "W" "S" "W" }
      { { { 1 "d" } } { { 7 "n" } } { { 2 "d" } }
        { { 1 "d" } } }
      { { 1 "d" } { 2 "d" } { 7 "n" } { 1 "d" } }
      { "I" "V43" "V65" "I" }
      { "i" "V43" "V65" "i" } }
    { "jupiter" "Jupiter" "opening"
      { "S" "W" "S" "W" }
      { { { 1 "d" } } { { 2 "d" } } { { 4 "d" } }
        { { 3 "d" } } }
      { { 1 "d" } { 7 "n" } { 5 "d" } { 1 "d" } }
      { "I" "V65" "V7" "I" }
      { "i" "V65" "V7" "i" } }
    { "pastorella" "Pastorella" "opening"
      { "S" "W" "S" "W" }
      { { { 3 "d" } } { { 2 "d" } } { { 4 "d" } }
        { { 3 "d" } } }
      { { 1 "d" } { 5 "d" } { 5 "d" } { 1 "d" } }
      { "I" "V" "V7" "I" }
      { "i" "V" "V7" "i" } }
    ! --- responding / connecting ---
    { "prinner" "Prinner" "responding"
      { "S" "W" "S" "W" }
      { { { 6 "d" } } { { 5 "d" } } { { 4 "d" } }
        { { 3 "d" } } }
      { { 4 "d" } { 3 "d" } { 2 "d" } { 1 "d" } }
      { "IV" "I6" "ii" "I" }
      { "iv" "i6" "ii°" "i" } }
    { "prinner-modulating" "Modulating Prinner"
      "connecting"
      { "S" "W" "S" "W" }
      { { { 3 "d" } } { { 2 "d" } } { { 1 "d" } }
        { { 7 "n" } } }
      { { 1 "d" } { 7 "n" } { 6 "d" } { 5 "d" } }
      { "I" "V6" "vi" "V6" }
      { "i" "V6" "VI" "V6" } }
    { "fonte" "Fonte" "connecting"
      { "W" "S" "W" "S" }
      { { { 5 "d" } } { { 4 "d" } } { { 4 "d" } }
        { { 3 "d" } } }
      { { 1 "s" } { 2 "d" } { 7 "n" } { 1 "d" } }
      { "V65/ii" "ii" "V65" "I" }
      { "V65/ii" "ii°" "V65" "i" } }
    { "monte" "Monte" "connecting"
      { "S" "W" "S" "W" }
      { { { 1 "d" } { 7 "f" } } { { 6 "f" } }
        { { 2 "d" } { 1 "d" } } { { 7 "n" } } }
      { { 3 "d" } { 4 "d" } { 4 "s" } { 5 "d" } }
      { "I6" "iv" "V6/V" "V6" }
      { "i6" "iv" "V6/V" "V6" } }
    { "ponte" "Ponte" "connecting"
      { "S" "W" "S" }
      { { { 5 "d" } } { { 7 "n" } } { { 2 "d" } } }
      { { 5 "d" } { 5 "d" } { 5 "d" } }
      { "V" "V" "V" }
      { "V" "V" "V" } }
    ! --- pre-cadential ---
    { "fenaroli" "Fenaroli" "pre-cadential"
      { "S" "W" "S" "W" }
      { { { 4 "d" } } { { 3 "d" } } { { 7 "n" } }
        { { 1 "d" } } }
      { { 7 "n" } { 1 "d" } { 2 "d" } { 3 "d" } }
      { "V65" "I" "V43" "I6" }
      { "V65" "i" "V43" "i6" } }
    { "indugio" "Indugio" "pre-cadential"
      { "S" "W" "S" "W" "S" }
      { { { 2 "d" } } { { 4 "d" } } { { 6 "d" } }
        { { 1 "d" } } { { 7 "n" } } }
      { { 4 "d" } { 4 "d" } { 4 "d" } { 4 "s" }
        { 5 "d" } }
      { "ii6" "IV" "IV" "vii°/V" "V6" }
      { "ii°6" "iv" "iv" "vii°/V" "V6" } }
    { "passo-indietro" "Passo Indietro" "pre-cadential"
      { "S" "W" }
      { { { 7 "n" } } { { 1 "d" } } }
      { { 4 "d" } { 3 "d" } }
      { "V42" "I6" }
      { "V42" "i6" } }
    { "comma" "Comma" "pre-cadential"
      { "W" "S" }
      { { { 4 "d" } } { { 3 "d" } } }
      { { 7 "n" } { 1 "d" } }
      { "V65" "I" }
      { "V65" "i" } }
    { "converging-cadence" "Converging Cadence"
      "pre-cadential"
      { "W" "S" "W" "S" }
      { { { 3 "d" } } { { 2 "d" } } { { 1 "d" } }
        { { 7 "n" } } }
      { { 3 "d" } { 4 "d" } { 4 "s" } { 5 "d" } }
      { "I6" "ii6" "vii°/V" "V6" }
      { "i6" "ii°6" "vii°/V" "V6" } }
    ! --- cadential ---
    { "cadenza-semplice" "Cadenza Semplice" "cadential"
      { "S" "W" "S" "W" }
      { { { 1 "d" } } { { 2 "d" } } { { 2 "d" } }
        { { 1 "d" } } }
      { { 3 "d" } { 4 "d" } { 5 "d" } { 1 "d" } }
      { "I6" "ii6" "V" "I" }
      { "i6" "ii°6" "V" "i" } }
    { "cadenza-composta" "Cadenza Composta" "cadential"
      { "S" "W" "S" "W" "S" }
      { { { 1 "d" } } { { 2 "d" } } { { 3 "d" } }
        { { 2 "d" } } { { 1 "d" } } }
      { { 3 "d" } { 4 "d" } { 5 "d" } { 5 "d" }
        { 1 "d" } }
      { "I6" "ii6" "I64" "V" "I" }
      { "i6" "ii°6" "i64" "V" "i" } }
    { "cadenza-doppia" "Cadenza Doppia" "cadential"
      { "S" "W" "S" "W" }
      { { { 4 "d" } } { { 3 "d" } } { { 2 "d" } }
        { { 1 "d" } } }
      { { 5 "d" } { 5 "d" } { 5 "d" } { 1 "d" } }
      { "V7" "I64" "V" "I" }
      { "V7" "i64" "V" "i" } }
    { "deceptive-cadence" "Deceptive Cadence"
      "cadential"
      { "S" "W" "S" "W" }
      { { { 1 "d" } } { { 2 "d" } } { { 2 "d" } }
        { { 1 "d" } } }
      { { 3 "d" } { 4 "d" } { 5 "d" } { 6 "d" } }
      { "I6" "ii6" "V" "vi" }
      { "i6" "ii°6" "V" "VI" } }
    ! --- post-cadential ---
    { "quiescenza" "Quiescenza" "post-cadential"
      { "S" "W" "S" "W" }
      { { { 7 "f" } } { { 6 "d" } } { { 7 "n" } }
        { { 1 "d" } } }
      { { 1 "d" } { 1 "d" } { 1 "d" } { 1 "d" } }
      { "I7" "vi6" "IM7" "I" }
      { "i7" "VI6" "iM7" "i" } }
    }

:: (row>schema) ( row -- schema )
    row first row second row third
    row 3 swap nth row 4 swap nth row 5 swap nth
    row 6 swap nth row 7 swap nth galant-schema boa ;

PRIVATE>

! galant-schemas: the whole table as galant-schema
! tuples, in OMT2 order (opening to post-cadential).
: galant-schemas ( -- seq )
    (table) [ (row>schema) ] map ;

: schema-names ( -- seq )
    galant-schemas [ name>> ] map ;

:: schema-by-name ( name -- schema )
    galant-schemas [ name>> name = ] find nip
    dup [ "unknown galant schema" throw ] unless ;

:: schemas-by-function ( function -- seq )
    function schema-functions member?
    [ "unknown schema function" throw ] unless
    galant-schemas [ function>> function = ] filter ;

! schema-stages: the stage count (half-note stages).
: schema-stages ( schema -- n ) beats>> length ;

<PRIVATE

:: (check-mode) ( mode -- mode )
    mode { "major" "minor" } member?
    [ "mode must be major or minor" throw ] unless mode ;

! Semitones of a degree spec from the tonic: the major
! scale, adjusted by the alter code; "d" flattens 3, 6
! and 7 in minor, "n"/"f"/"s" are absolute against the
! major scale in either mode.
:: (spec-semi) ( spec mode -- dsemi )
    spec first 1 - natural-semis nth :> base
    spec second :> alter
    {
        { [ alter "d" = ]
          [ base mode "minor" =
            spec first { 3 6 7 } member? and
            [ 1 - ] when ] }
        { [ alter "n" = ] [ base ] }
        { [ alter "f" = ] [ base 1 - ] }
        { [ alter "s" = ] [ base 1 + ] }
        [ "unknown degree alter" throw ]
    } cond ;

! A degree spec as a pitch: degree 1 at the tonic,
! shifted by octaves; spelled under the tonic anchor
! in the current tuning.
:: (spec-pitch) ( spec tonic mode octaves -- pitch )
    tonic [
        tonic step>> spec first 1 - + octaves 7 * +
        tonic semi>> spec mode (spec-semi) +
        octaves 12 * + spelled
    ] with-tonic ;

PRIVATE>

! schema-stage-pitches: per stage, { melody-pitches
! bass-pitch } -- the prototype sounded at this tonic
! and mode, melody degree 1 at the tonic, bass an
! octave below. Form-plan fills sections from this at
! its own meter; schema-realize bars it in 4/4.
:: schema-stage-pitches ( schema tonic mode -- stages )
    mode (check-mode) drop
    schema melody>> schema bass>>
    [| stage bass-spec |
        stage [ tonic mode 0 (spec-pitch) ] map
        bass-spec tonic mode -1 (spec-pitch) 2array
    ] 2map ;

! schema-progression: the intended roman tokens.
:: schema-progression ( schema mode -- labels )
    mode (check-mode) drop
    mode "major" = schema major>> schema minor>> ? ;

! schema>skeleton: the harmonic skeleton for
! music.notation.accompaniment, one chord per stage
! (2 beats), roots an octave below the tonic as
! roman>skeleton places them. Feed it to any
! accompaniment texture, or read it back with
! skeleton>roman-labels.
:: schema>skeleton ( schema tonic mode -- skeleton )
    schema mode schema-progression " " join
    tonic mode 2 roman>skeleton/beats ;

<PRIVATE

! Events for a stage sequence: each stage lasts
! stage-duration (whole-note fraction); a two-note
! melody stage splits it. The final stage doubles when
! lengthen? (odd stage count closing a sentence).
:: (stage-events) ( stages stage-duration lengthen?
                    -- melody-events bass-events )
    stages [| stage index |
        index stages length 1 - =
        lengthen? and [ 2 ] [ 1 ] if :> factor
        stage first :> pitches
        pitches [| pitch |
            pitch stage-duration factor *
            pitches length / { } note-event boa
        ] map
        stage second stage-duration factor *
        { } note-event boa 1array 2array
    ] map-index
    dup [ first ] map concat
    swap [ second ] map concat ;

! Bar stage events in 4/4: half-note stages, a weak
! first beat making a half-bar pickup.
:: (bar-voices) ( stages weak-start? -- voices )
    stages length odd? weak-start? not and :> lengthen?
    stages 1/2 lengthen? (stage-events)
    [ { 4 4 } weak-start? 1/2 1 ? rebar-events/time
      f voice-part boa ] bi@ 2array ;

:: (weak-start?) ( schema -- ? )
    schema beats>> first "W" = ;

:: (score-of) ( voices tonic mode weak-start? -- score )
    voices first 1array treble-staff
    voices second 1array bass-staff 2array piano-staff
    1array <score>
    tonic >>tonic mode >>mode { 4 4 } >>time
    weak-start? [ 1/2 pickup ] when ;

PRIVATE>

! schema-realize: the two voices, { melody bass },
! half-note stages in 4/4 (see the header for pickup
! and final lengthening). Pitches resolve under the
! current tuning with the schema tonic as anchor.
:: schema-realize ( schema tonic mode -- voices )
    schema tonic mode schema-stage-pitches
    schema (weak-start?) (bar-voices) ;

! schema-score: schema-realize as a grand-staff score
! carrying tonic, mode, 4/4 and the pickup partial.
:: schema-score ( schema tonic mode -- score )
    schema tonic mode schema-realize tonic mode
    schema (weak-start?) (score-of) ;

! schema-chain: a sentence of schemata by name, e.g.
! { "romanesca" "prinner" "monte" "ponte"
!   "cadenza-semplice" } -- stages concatenated and
! re-barred as one span, only the first schema's weak
! start making a pickup.
:: schema-chain ( names tonic mode -- voices )
    names empty?
    [ "schema chain needs at least one schema" throw ]
    when
    names [ schema-by-name ] map :> schemata
    schemata
    [ tonic mode schema-stage-pitches ] map concat
    schemata first (weak-start?) (bar-voices) ;

:: schema-chain-score ( names tonic mode -- score )
    names tonic mode schema-chain tonic mode
    names first schema-by-name (weak-start?) (score-of) ;

! schema-chain-skeleton: the chain's harmonic skeleton,
! one 2-beat chord per stage across all schemata.
:: schema-chain-skeleton ( names tonic mode -- skeleton )
    names [ schema-by-name tonic mode schema>skeleton ]
    map concat ;

! --- just-intonation deviation report ---

! One realization measured: mean/max deviation in cents
! under tuning (analysis mean-deviation, duration
! weighted), the same when each stage re-anchors the
! table at its bass pitch (as accompaniment's anchored?
! does per chord), absorbed = mean - anchored-mean
! (what the anchor movement takes up; negative when
! anchoring hurts), and the meantone comparison.
TUPLE: schema-ji-report name mode tuning mean-deviation
       max-deviation anchored-mean-deviation
       anchored-max-deviation absorbed
       meantone-mean-deviation meantone-max-deviation ;

<PRIVATE

DEFER: (octave-reduce)

:: (octave-reduce) ( ratio -- ratio' )
    {
        { [ ratio 2 >= ] [ ratio 2 / (octave-reduce) ] }
        { [ ratio 1 < ] [ ratio 2 * (octave-reduce) ] }
        [ ratio ]
    } cond ;

! One stage's sonorities with the table re-anchored at
! the stage bass: melody pitches respelled under the
! bass as tonic, ratios read against the bass and
! octave-reduced. A two-note melody stage is two
! sonorities of half the stage duration.
:: (anchored-sonorities) ( stage tuning duration
                           -- sonorities )
    stage second :> bass
    stage first [| pitch |
        bass [ tuning tuning-by-name [
            pitch step>> pitch semi>> spelled
        ] with-tuning ] with-tonic ratio>>
        bass ratio>> / (octave-reduce) :> ratio
        0 duration stage first length /
        ratio 1 2array sort >array sonority boa
    ] map ;

! Duration-weighted mean and max deviation over the
! anchored sonorities of every stage; the final stage
! doubles when lengthen? as in realization.
:: (anchored-deviation) ( stages tuning lengthen?
                          -- mean max )
    stages [| stage index |
        index stages length 1 - = lengthen? and
        [ 4 ] [ 2 ] if :> duration
        stage tuning duration (anchored-sonorities)
    ] map-index concat :> sonorities
    sonorities [ duration>> ] map sum :> total
    sonorities
    [ [ duration>> ] [ sonority-mean-deviation ] bi * ]
    map sum total /
    sonorities [ sonority-max-deviation ] map supremum ;

:: (ji-report) ( name score stages weak-start? mode
                 tuning -- report )
    score tuning analyze-tuning :> plain
    stages tuning
    stages length odd? weak-start? not and
    (anchored-deviation) :> anchored-max :> anchored-mean
    score "meantone" analyze-tuning :> meantone
    name mode tuning
    plain mean-deviation>> plain max-deviation>>
    anchored-mean anchored-max
    plain mean-deviation>> anchored-mean -
    meantone mean-deviation>> meantone max-deviation>>
    schema-ji-report boa ;

PRIVATE>

! schema-ji-report-of: measure one schema's realization
! under the named tuning table. The score is re-voiced
! from spelling per table (analysis), so the report
! measures the table against the type, not the tuning
! the realization happened to be built under.
:: schema-ji-report-of ( schema tonic mode tuning
                         -- report )
    schema name>> schema tonic mode schema-score
    schema tonic mode schema-stage-pitches
    schema (weak-start?) mode tuning (ji-report) ;

:: schema-chain-ji-report ( names tonic mode tuning
                            -- report )
    names "+" join names tonic mode schema-chain-score
    names [ schema-by-name tonic mode
            schema-stage-pitches ] map concat
    names first schema-by-name (weak-start?)
    mode tuning (ji-report) ;

! schema-ji-summary: one Japanese line for notebook
! prose: mean deviation, anchored absorption and the
! meantone figure, cents to one decimal.
:: schema-ji-summary ( report -- string )
    report name>> report mode>> report tuning>>
    report mean-deviation>> report max-deviation>>
    report anchored-mean-deviation>> report absorbed>>
    report meantone-mean-deviation>>
    report meantone-max-deviation>>
    "%s（%s, %s）平均偏差 %.1f セント、最大 %.1f、ステージ再アンカーで %.1f（吸収 %.1f）、ミーントーン平均 %.1f 最大 %.1f"
    sprintf ;

<PRIVATE

:: (spec-string) ( spec -- string )
    spec second :> alter
    alter "f" = "♭" alter "s" = "♯" "" ? ?
    spec first number>string append ;

:: (stage-string) ( stage -- string )
    stage [ (spec-string) ] map "-" join ;

PRIVATE>

! schema-summary: one Japanese line naming the schema,
! its function, degree sequences, beat placement and
! intended progression in the given mode.
:: schema-summary ( schema mode -- string )
    [ schema title>> % "（" % schema function>> %
      "）旋律 " %
      schema melody>> [ (stage-string) ] map "–" join %
      " / 低音 " %
      schema bass>> [ (spec-string) ] map "–" join %
      " / 拍 " % schema beats>> "" join %
      " / " % schema mode schema-progression " " join %
    ] "" make ;
