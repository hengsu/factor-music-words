! Factor Music Words -- form skeleton generation.
!
! A form plan is a skeleton above the harmonic skeleton of
! music.notation.accompaniment: a sequence of sections,
! each with a role ("refrain", "episode", "trio", ...), a
! bar allocation, a key relation to the home key, a
! cadence type closing the section, and a phrase-structure
! label ("antecedent", "consequent", "presentation", ...).
! Constructors build the standard forms from a home tonic,
! a mode and either the section bar counts or a total:
!
!   f4 "major" { 8 8 8 } ternary-plan
!   f4 "major" 40 rondo-plan/total
!
! Key relations are a principled set read against the home
! mode: I ii iii IV V vi in major, i III iv V VI VII in
! minor, plus parallel / relative / neapolitan and the
! functional aliases tonic / dominant / subdominant /
! supertonic / mediant / submediant / subtonic. A section
! tonic is computed on demand, spelled and resolved under
! the home tonic anchor in the plan's tuning, so pitch
! identity stays consistent across sections (the same
! choice accompaniment makes by default: no re-anchoring
! at section keys, so a dominant seventh in a dominant
! section keeps the home comma placement).
!
! Each section carries a harmonic skeleton: one chord per
! bar, opening and middle bars cycling through the key's
! tonic-side harmonies, the last two bars stating the
! cadence (perfect V-I, half I-V, deceptive V-vi/VI,
! plagal IV-I, in minor iv-V-i and friends). The whole
! plan's skeleton feeds accompaniment-voice directly.
!
! Realization fills sections with a motive voice written
! in the home key: strict transposition by the section
! key interval, or diatonic transposition by its step
! distance, repeated to the section's bar count. Combined
! with the accompaniment over the plan skeleton, key
! changes and rehearsal marks at section heads, and the
! plan tempo, plan-realize returns a grand-staff score;
! plan-realize/single puts both voices on one staff.
!
! The alternative fill is galant schemata
! (music.notation.schema): each section is a schema
! chain in the section key -- opening/responding/
! connecting schemata cycling, closed by a cadential
! schema chosen by the section cadence -- giving melody
! and bass together, so plan-realize/schema needs no
! accompaniment texture. Schema degrees are spelled in
! the section key and respelled under the home anchor,
! keeping pitch identity across sections as elsewhere.
USING: accessors arrays assocs combinators kernel locals
       make math math.functions math.order math.parser
       math.statistics music.notation
       music.notation.accompaniment music.notation.forms
       music.notation.model music.notation.schema
       music.notation.tuning
       sequences sequences.generalizations strings ;
IN: music.notation.form-plan

! One section of a form plan. relation is a key relation
! name read against the home mode (see header); mode is
! the section key's mode, derived from the relation at
! construction; cadence one of cadence-types; phrase a
! phrase-structure label.
TUPLE: form-section role bars relation mode cadence
       phrase ;

! A whole form skeleton. tonic/mode are the home key,
! meter a time signature, tempo quarter-note bpm or f,
! tuning a tuning-table name, sections form-sections.
TUPLE: form-plan form tonic mode meter tempo tuning
       sections ;

: cadence-types ( -- seq )
    { "perfect" "half" "deceptive" "plagal" "none" } ;

: form-names ( -- seq )
    { "binary" "rounded-binary" "ternary" "rondo"
      "sonata" "minuet-trio" "scherzo" "variations"
      "sentence" "period" } ;

<PRIVATE

! Relation -> { dstep dsemi mode }, keyed by
! { relation home-mode }.
CONSTANT: relation-specs
    H{
        { { "I" "major" } { 0 0 "major" } }
        { { "ii" "major" } { 1 2 "minor" } }
        { { "iii" "major" } { 2 4 "minor" } }
        { { "IV" "major" } { 3 5 "major" } }
        { { "V" "major" } { 4 7 "major" } }
        { { "vi" "major" } { 5 9 "minor" } }
        { { "flat-VI" "major" } { 5 8 "major" } }
        { { "parallel-minor" "major" } { 0 0 "minor" } }
        { { "parallel" "major" } { 0 0 "minor" } }
        { { "relative-minor" "major" } { 5 9 "minor" } }
        { { "relative" "major" } { 5 9 "minor" } }
        { { "neapolitan" "major" } { 1 1 "major" } }
        { { "tonic" "major" } { 0 0 "major" } }
        { { "supertonic" "major" } { 1 2 "minor" } }
        { { "mediant" "major" } { 2 4 "minor" } }
        { { "subdominant" "major" } { 3 5 "major" } }
        { { "dominant" "major" } { 4 7 "major" } }
        { { "submediant" "major" } { 5 9 "minor" } }
        { { "i" "minor" } { 0 0 "minor" } }
        { { "III" "minor" } { 2 3 "major" } }
        { { "iv" "minor" } { 3 5 "minor" } }
        { { "V" "minor" } { 4 7 "major" } }
        { { "VI" "minor" } { 5 8 "major" } }
        { { "VII" "minor" } { 6 10 "major" } }
        { { "parallel-major" "minor" } { 0 0 "major" } }
        { { "parallel" "minor" } { 0 0 "major" } }
        { { "relative-major" "minor" } { 2 3 "major" } }
        { { "relative" "minor" } { 2 3 "major" } }
        { { "neapolitan" "minor" } { 1 1 "major" } }
        { { "tonic" "minor" } { 0 0 "minor" } }
        { { "mediant" "minor" } { 2 3 "major" } }
        { { "subdominant" "minor" } { 3 5 "minor" } }
        { { "dominant" "minor" } { 4 7 "major" } }
        { { "submediant" "minor" } { 5 8 "major" } }
        { { "subtonic" "minor" } { 6 10 "major" } }
    }

:: (relation-spec) ( relation home-mode -- spec )
    relation home-mode 2array relation-specs at
    dup [ "unknown key relation" throw ] unless ;

:: (check-mode) ( mode -- mode )
    mode { "major" "minor" } member?
    [ "mode must be major or minor" throw ] unless mode ;

:: (check-bars) ( bars -- bars )
    bars dup integer? [ 0 > ] [ drop f ] if
    [ "section bars must be a positive integer" throw ]
    unless bars ;

:: (canonical-relation) ( relation home-mode -- relation' )
    {
        { [ relation "tonic" = ]
          [ home-mode "major" = "I" "i" ? ] }
        { [ relation "dominant" = ] [ "V" ] }
        { [ relation "subdominant" = ]
          [ home-mode "major" = "IV" "iv" ? ] }
        { [ relation "supertonic" = ] [ "ii" ] }
        { [ relation "mediant" = ]
          [ home-mode "major" = "iii" "III" ? ] }
        { [ relation "submediant" = ]
          [ home-mode "major" = "vi" "VI" ? ] }
        { [ relation "subtonic" = ] [ "VII" ] }
        { [ relation "relative" = ]
          [ home-mode "major" = "vi" "III" ? ] }
        { [ relation "parallel" = ]
          [ home-mode "major" = "parallel-minor"
            "parallel-major" ? ] }
        [ relation ]
    } cond ;

:: (spec>section) ( spec home-mode -- section )
    spec first4 :> cadence :> relation :> bars :> role
    spec 4 swap nth :> phrase
    cadence cadence-types member?
    [ "unknown cadence type" throw ] unless
    role bars (check-bars)
    relation home-mode (canonical-relation)
    relation home-mode (relation-spec) third
    cadence phrase form-section boa ;

:: (make-plan) ( form tonic mode specs -- plan )
    mode (check-mode) drop
    specs empty?
    [ "form plan needs at least one section" throw ] when
    form tonic mode { 4 4 } f "triadic"
    specs [ mode (spec>section) ] map form-plan boa ;

:: (check-count) ( bars n form -- bars )
    bars length n =
    [ form " plan needs " append n number>string append
      " section bar counts" append throw ] unless bars ;

:: (tonic-relation) ( mode -- relation )
    mode "major" = "I" "i" ? ;

:: (contrast-relation) ( mode -- relation )
    mode "major" = "V" "III" ? ;

:: (second-contrast) ( mode -- relation )
    mode "major" = "vi" "VI" ? ;

! Distribute total bars over n sections as evenly as
! possible; the remainder goes one each to the last
! sections, so a rondo's final refrain is never short.
:: (distribute) ( total n -- bars )
    total n <
    [ "total bars fewer than sections" throw ] when
    total n /i :> base
    total base n * - :> remainder
    n <iota> [| i |
        base i n remainder - >= [ 1 ] [ 0 ] if +
    ] map ;

PRIVATE>

! form-plan-of: the general constructor. specs are
! { role bars relation cadence phrase } arrays, so a
! custom form (or a standard form with a neapolitan
! episode) is stated directly. Meter, tempo and tuning
! default to 4/4, none and triadic; adjust with
! plan-meter, plan-tempo and plan-tuning.
:: form-plan-of ( tonic mode form specs -- plan )
    form tonic mode specs (make-plan) ;

:: plan-meter ( plan meter -- plan' )
    plan clone meter check-time-signature >>meter ;

:: plan-tempo ( plan tempo -- plan' )
    tempo dup [ dup number? [ 0 > ] [ drop f ] if ]
    [ drop t ] if
    [ "plan tempo must be positive or f" throw ] unless
    plan clone tempo >>tempo ;

:: plan-tuning ( plan tuning -- plan' )
    tuning tuning-by-name drop
    plan clone tuning >>tuning ;

! --- standard forms ---
! Each takes the home tonic, mode and the section bar
! counts; the /total forms take a total bar count and
! distribute it evenly (remainder to the last sections).

:: binary-plan ( tonic mode bars -- plan )
    bars 2 "binary" (check-count) drop
    "binary" tonic mode
    "A" bars first "tonic" "half" "antecedent" 5 narray
    "B" bars second mode (contrast-relation)
    "perfect" "consequent" 5 narray 2array (make-plan) ;

:: binary-plan/total ( tonic mode total -- plan )
    tonic mode total 2 (distribute) binary-plan ;

:: rounded-binary-plan ( tonic mode bars -- plan )
    bars 3 "rounded-binary" (check-count) drop
    "rounded-binary" tonic mode
    "A" bars first "tonic" "half" "antecedent" 5 narray
    "B" bars second mode (contrast-relation)
    "half" "episode" 5 narray
    "A'" bars third "tonic" "perfect" "consequent" 5 narray
    3array (make-plan) ;

:: rounded-binary-plan/total ( tonic mode total -- plan )
    tonic mode total 3 (distribute) rounded-binary-plan ;

:: ternary-plan ( tonic mode bars -- plan )
    bars 3 "ternary" (check-count) drop
    "ternary" tonic mode
    "A" bars first "tonic" "perfect" "theme" 5 narray
    "B" bars second mode (second-contrast)
    "half" "episode" 5 narray
    "A'" bars third "tonic" "perfect" "theme" 5 narray
    3array (make-plan) ;

:: ternary-plan/total ( tonic mode total -- plan )
    tonic mode total 3 (distribute) ternary-plan ;

! Rondo ABACA (5 sections) or ABACABA (7): the refrain
! stays home with a perfect cadence; episodes contrast,
! the first on the dominant side, later ones on the
! submediant side.
:: rondo-plan ( tonic mode bars -- plan )
    bars length dup 5 = swap 7 = or
    [ "rondo plan needs 5 or 7 section bar counts" throw ]
    unless
    "rondo" tonic mode bars [| count i |
        i even? [
            "refrain" count "tonic" "perfect" "refrain"
        ] [
            "episode" count
            i 1 = [ mode (contrast-relation) ]
            [ mode (second-contrast) ] if
            "half" "episode"
        ] if 5 narray
    ] map-index (make-plan) ;

:: rondo-plan/total ( tonic mode total -- plan )
    tonic mode total 5 (distribute) rondo-plan ;

! Sonata: exposition primary (home, half cadence into
! the transition space) and secondary (dominant side,
! perfect there), development (submediant side, half
! cadence retransition), recapitulation primary and
! secondary both home; an optional sixth section is a
! home coda.
:: sonata-plan ( tonic mode bars -- plan )
    bars length dup 5 = swap 6 = or
    [ "sonata plan needs 5 or 6 section bar counts" throw ]
    unless
    "sonata" tonic mode {
        { "exposition-primary" "tonic" "half"
          "exposition" }
        { "exposition-secondary" "contrast" "perfect"
          "exposition" }
        { "development" "second-contrast" "half"
          "development" }
        { "recapitulation-primary" "tonic" "half"
          "recapitulation" }
        { "recapitulation-secondary" "tonic" "perfect"
          "recapitulation" }
        { "coda" "tonic" "perfect" "coda" }
    } bars length head [| spec i |
        spec first i bars nth spec second
        spec second "contrast" = [
            drop mode (contrast-relation)
        ] when
        spec second "second-contrast" = [
            drop mode (second-contrast)
        ] when
        spec third spec fourth 5 narray
    ] map-index (make-plan) ;

:: sonata-plan/total ( tonic mode total -- plan )
    tonic mode total 5 (distribute) sonata-plan ;

! Minuet and trio (or scherzo and trio): minuet A home
! with a half cadence, minuet B contrasting and closing
! perfect, trio on the subdominant side (parallel major
! in minor), trio B, and the minuet return home. The
! da capo is written out as the final section so bar
! totals and realization need no jump signs.
:: (minuet-trio-plan) ( form tonic mode bars -- plan )
    bars 5 form (check-count) drop
    form tonic mode {
        { "minuet-a" "tonic" "half" "antecedent" }
        { "minuet-b" "contrast" "perfect" "consequent" }
        { "trio-a" "trio" "half" "antecedent" }
        { "trio-b" "trio" "perfect" "consequent" }
        { "minuet-return" "tonic" "perfect" "theme" }
    } [| spec i |
        spec first i bars nth spec second
        spec second "contrast" = [
            drop mode (contrast-relation)
        ] when
        spec second "trio" = [
            drop mode "major" = "IV" "parallel-major" ?
        ] when
        spec third spec fourth 5 narray
    ] map-index (make-plan) ;

:: minuet-trio-plan ( tonic mode bars -- plan )
    "minuet-trio" tonic mode bars (minuet-trio-plan) ;

:: scherzo-plan ( tonic mode bars -- plan )
    "scherzo" tonic mode bars (minuet-trio-plan) ;

:: minuet-trio-plan/total ( tonic mode total -- plan )
    tonic mode total 5 (distribute) minuet-trio-plan ;

! Theme and variations: every section home, perfect
! cadence; the variation itself is the fill's business
! (plan-fill-variations), the plan only allocates bars.
:: variations-plan ( tonic mode bars -- plan )
    bars length 2 >=
    [ "variations plan needs a theme and a variation"
      throw ] unless
    "variations" tonic mode bars [| count i |
        i zero? [ "theme" ]
        [ "variation-" i number>string append ] if
        count "tonic" "perfect" "theme" 5 narray
    ] map-index (make-plan) ;

:: variations-plan/total ( tonic mode total n -- plan )
    tonic mode total n (distribute) variations-plan ;

! Sentence: basic idea, its repeat, continuation and
! cadential phrase, all home; the first two close half,
! the continuation drives to the perfect cadence.
:: sentence-plan ( tonic mode bars -- plan )
    bars 4 "sentence" (check-count) drop
    "sentence" tonic mode
    "basic-idea" bars first "tonic" "half"
    "presentation" 5 narray
    "basic-idea-repeat" bars second "tonic" "half"
    "presentation" 5 narray
    "continuation" bars third "tonic" "perfect"
    "continuation" 5 narray
    "cadential" bars fourth "tonic" "perfect"
    "cadential" 5 narray 4array (make-plan) ;

:: sentence-plan/total ( tonic mode total -- plan )
    tonic mode total 4 (distribute) sentence-plan ;

! Period: antecedent half cadence, consequent perfect,
! both home.
:: period-plan ( tonic mode bars -- plan )
    bars 2 "period" (check-count) drop
    "period" tonic mode
    "antecedent" bars first "tonic" "half"
    "antecedent" 5 narray
    "consequent" bars second "tonic" "perfect"
    "consequent" 5 narray 2array (make-plan) ;

:: period-plan/total ( tonic mode total -- plan )
    tonic mode total 2 (distribute) period-plan ;

! --- reading a plan ---

:: plan-total-bars ( plan -- n )
    plan sections>> [ bars>> ] map sum ;

! Section start bars, 1-based, in section order.
:: plan-section-starts ( plan -- starts )
    plan sections>> { } 1 2array [| acc section |
        acc first2 :> start :> done
        done start suffix start section bars>> + 2array
    ] reduce first ;

<PRIVATE

:: (pitch-name) ( pitch -- string )
    pitch pitch-letter
    pitch pitch-alter {
        { -2 "bb" } { -1 "b" } { 0 "" } { 1 "#" } { 2 "x" }
    } at "" or append
    pitch pitch-octave number>string append ;

:: (in-plan-context) ( plan quot: ( -- result ) -- result )
    plan tonic>>
    [ plan tuning>> tuning-by-name quot with-tuning ]
    with-tonic ; inline

PRIVATE>

! section-tonic: the section key's tonic pitch, spelled
! and resolved under the home anchor in the plan tuning.
:: section-tonic ( plan section -- pitch )
    plan [
        section relation>> plan mode>> (relation-spec)
        first2 :> dsemi :> dstep
        plan tonic>> step>> dstep +
        plan tonic>> semi>> dsemi + spelled
    ] (in-plan-context) ;

! section-key: tonic pitch and mode of the section key.
:: section-key ( plan section -- tonic mode )
    plan section section-tonic section mode>> ;

! plan>sections: the listing form -- one
! { role bars relation key cadence phrase start-bar }
! array per section, key as "f major" style text.
:: plan>sections ( plan -- listing )
    plan sections>> plan plan-section-starts
    [| section start |
        section role>> section bars>> section relation>>
        plan section section-tonic (pitch-name)
        " " append section mode>> append
        section cadence>> section phrase>> start
        7 narray
    ] 2map ;

:: plan-summary ( plan -- string )
    plan form>> " in " append
    plan tonic>> (pitch-name) append " " append
    plan mode>> append ", " append
    plan plan-total-bars number>string append
    " bars" append
    plan plan>sections [| row |
        "\n  bar " row 6 swap nth number>string append
        ": " append row first append
        " (" append row second number>string append
        " bars, " append row third append " = " append
        row fourth append ", " append row 4 swap nth append
        " cadence, " append row 5 swap nth append
        ")" append
    ] map concat append ;

! form-plan-issues: sanity findings as strings; empty is
! a sound plan. Constructors already throw on unknown
! relations, cadences and non-positive bars, so these
! are the musical checks: a final section that does not
! close perfect or plagal, a refrain that leaves home,
! a sonata recapitulation secondary not home.
:: form-plan-issues ( plan -- issues )
    { } :> issues!
    plan sections>> last cadence>>
    { "perfect" "plagal" } member? not [
        issues "final section does not close with a perfect or plagal cadence"
        suffix issues!
    ] when
    plan form>> "rondo" = [
        plan sections>> [ role>> "refrain" = ] filter
        [ relation>> { "tonic" "I" "i" } member? ] all? not [
            issues "a rondo refrain leaves the home key"
            suffix issues!
        ] when
    ] when
    plan form>> "sonata" = [
        plan sections>> 4 swap nth relation>>
        { "tonic" "I" "i" } member? not [
            issues "sonata recapitulation secondary is not in the home key"
            suffix issues!
        ] when
    ] when
    issues ;

:: valid-form-plan? ( plan -- ? )
    plan form-plan-issues empty? ;

! --- harmonic skeleton per section ---

<PRIVATE

! Degree chord specs within a key mode:
! name -> { dstep dsemi quality } from the key tonic.
:: (degree-specs) ( mode -- assoc )
    mode "major" = [
        H{
            { "I" { 0 0 "major" } }
            { "ii" { 1 2 "minor" } }
            { "iii" { 2 4 "minor" } }
            { "IV" { 3 5 "major" } }
            { "V" { 4 7 "major" } }
            { "vi" { 5 9 "minor" } }
        }
    ] [
        H{
            { "i" { 0 0 "minor" } }
            { "III" { 2 3 "major" } }
            { "iv" { 3 5 "minor" } }
            { "V" { 4 7 "major" } }
            { "VI" { 5 8 "major" } }
            { "VII" { 6 10 "major" } }
        }
    ] if ;

! The cadence's last two degree names in the section
! mode; "none" prolongs the tonic.
:: (cadence-pair) ( cadence mode -- pair )
    mode "major" = :> major?
    {
        { [ cadence "perfect" = ]
          [ major? { "V" "I" } { "V" "i" } ? ] }
        { [ cadence "half" = ]
          [ major? { "I" "V" } { "i" "V" } ? ] }
        { [ cadence "deceptive" = ]
          [ major? { "V" "vi" } { "V" "VI" } ? ] }
        { [ cadence "plagal" = ]
          [ major? { "IV" "I" } { "iv" "i" } ? ] }
        [ major? { "I" "I" } { "i" "i" } ? ]
    } cond ;

! Middle-bar cycle before the cadence pair.
:: (middle-cycle) ( mode -- names )
    mode "major" = { "I" "vi" "IV" "ii" }
    { "i" "VI" "iv" "III" } ? ;

! Degree names filling the section: one per bar, the
! cadence pair last (a one-bar section is the cadence's
! final chord alone).
:: (section-degrees) ( section -- names )
    section bars>> :> n
    section cadence>> section mode>> (cadence-pair)
    :> pair
    n 1 = [ pair second 1array ] [
        n 2 = [ pair ] [
            section mode>> (middle-cycle) :> cycle
            n 2 - <iota>
            [ cycle length mod cycle nth ] map
            pair append
        ] if
    ] if ;

:: (bar-beats) ( plan -- beats )
    plan meter>> first2 4 swap / * ;

! One skeleton chord: root two octaves below the section
! tonic plus the degree offset, spelled under the home
! anchor; length one bar.
:: (degree-chord) ( plan section name -- chord )
    plan section section-tonic :> tonic
    name section mode>> (degree-specs) at first3
    :> quality :> dsemi :> dstep
    plan [
        tonic step>> 14 - dstep +
        tonic semi>> 24 - dsemi + spelled
    ] (in-plan-context)
    quality <harmony-chord>
    plan (bar-beats) chord-beats ;

PRIVATE>

! section-skeleton: the section's harmonic skeleton for
! music.notation.accompaniment, one chord per bar,
! closing with the section's cadence.
:: section-skeleton ( plan section -- skeleton )
    section (section-degrees)
    [| name | plan section name (degree-chord) ] map ;

! plan-skeleton: every section's skeleton concatenated,
! ready for accompaniment-voice over the whole form.
:: plan-skeleton ( plan -- skeleton )
    plan sections>>
    [ plan swap section-skeleton ] map concat ;

! --- filling sections with a motive ---

<PRIVATE

:: (repeat-to-bars) ( voice bars -- voice' )
    voice bars>> length :> motive-bars
    motive-bars zero?
    [ "motive voice has no bars" throw ] when
    bars motive-bars mod zero? not [
        "section bars are not a multiple of the motive bars"
        throw
    ] when
    bars motive-bars /i [ voice ] replicate seq-voices ;

:: (section-interval) ( plan section -- interval )
    section relation>> plan mode>> (relation-spec)
    first2 :> dsemi :> dstep
    plan section section-tonic ratio>>
    plan tonic>> ratio>> / :> ratio
    dstep dsemi ratio interval boa ;

PRIVATE>

! fill-section-motive: the motive (written in the home
! key) transposed strictly by the section key interval
! -- spelling and ratio move together, so a refrain
! returning home is the motive itself -- and repeated to
! fill the section. Section bars must be a multiple of
! the motive's bar count.
:: fill-section-motive ( plan section motive -- voice )
    motive plan section (section-interval) transpose-voice
    section bars>> (repeat-to-bars) ;

! fill-section-motive/diatonic: tonal transposition by
! the section key's step distance instead; accidentals
! travel with the motive and ratios re-resolve under the
! home anchor, staying in the home collection.
:: fill-section-motive/diatonic ( plan section motive
                                   -- voice )
    section relation>> plan mode>> (relation-spec) first
    :> dstep
    plan [ motive dstep diatonic-transpose-voice ]
    (in-plan-context)
    section bars>> (repeat-to-bars) ;

! plan-fill-motive: the whole form's melody voice, each
! section filled with the motive, key changes at section
! heads where the key differs from the previous section
! (the first section against the home key), a rehearsal
! mark with the section role at each head, and the plan
! tempo as a metronome mark on the first event.
<PRIVATE

:: (mark-first) ( voice mark -- voice' )
    voice bars>> dup empty? [ drop voice ] [
        unclip :> bar :> rest
        bar events>> dup empty? [ drop voice ] [
            unclip :> event :> events
            event dup note-event? swap dup chord-event?
            swap rest-event? or or [
                event clone
                event marks>> mark suffix >>marks
                events swap prefix
                bar clone swap >>events
                rest swap prefix voice stem>> voice-part boa
            ] [ voice ] if
        ] if
    ] if ;

:: (key-identity) ( tonic mode -- identity )
    tonic step>> tonic semi>> mode 3array ;

:: (with-section-keys) ( plan voice -- voice' )
    voice :> result!
    plan tonic>> plan mode>> (key-identity) :> previous!
    plan sections>> plan plan-section-starts
    [| section start |
        plan section section-tonic section mode>>
        (key-identity) :> identity
        identity previous = not [
            result start 1 -
            plan section section-tonic section mode>>
            key-change-at result!
        ] when
        identity previous!
    ] 2each
    result ;

:: (with-rehearsal-marks) ( plan voice -- voice' )
    voice :> result!
    plan sections>> reverse
    plan plan-section-starts reverse
    [| section start |
        result bars>> start 1 - tail :> tail-bars
        tail-bars first events>> first :> event
        event dup note-event? swap dup chord-event?
        swap rest-event? or or [
            event section role>> rehearsal-mark :> marked
            result clone
            result bars>> start 1 - head
            tail-bars first clone
            tail-bars first events>> rest marked prefix
            >>events 1array append
            tail-bars rest append >>bars result!
        ] when
    ] 2each
    result ;

PRIVATE>

:: plan-fill-motive ( plan motive -- voice )
    plan sections>>
    [ plan swap motive fill-section-motive ] map
    seq-voices
    plan swap (with-section-keys)
    plan swap (with-rehearsal-marks)
    plan tempo>> [
        drop "metronome" { 1/4 } plan tempo>> suffix
        <mark-value> (mark-first)
    ] when* ;

:: plan-fill-motive/diatonic ( plan motive -- voice )
    plan sections>>
    [ plan swap motive fill-section-motive/diatonic ] map
    seq-voices
    plan swap (with-section-keys)
    plan swap (with-rehearsal-marks)
    plan tempo>> [
        drop "metronome" { 1/4 } plan tempo>> suffix
        <mark-value> (mark-first)
    ] when* ;

! plan-fill-variations: melody voice for a variations
! plan; quots transform the motive voice for each
! variation section (theme first, untransformed), each
! result repeated to its section's bars. This is the
! plan-level counterpart of variations-notation.
:: plan-fill-variations ( plan motive quots -- voice )
    quots length plan sections>> length 1 - =
    [ "variations fill needs one quot per variation"
      throw ] unless
    motive plan sections>> first bars>>
    (repeat-to-bars) 1array
    quots plan sections>> rest
    [| quot section |
        motive quot call( voice -- voice' )
        section bars>> (repeat-to-bars)
    ] 2map append seq-voices
    plan swap (with-section-keys)
    plan swap (with-rehearsal-marks) ;

! plan-accompaniment-voice: accompaniment over the whole
! plan skeleton in the named texture; options meter is
! overridden by the plan meter, generation runs under
! the home anchor in the plan tuning, and key changes
! mark section heads as in the melody.
:: plan-accompaniment-voice ( plan texture options
                              -- voice )
    plan [
        plan plan-skeleton texture
        options plan meter>> accompaniment-meter
        accompaniment-voice
    ] (in-plan-context)
    plan swap (with-section-keys) ;

! section-accompaniment-voice: one section's
! accompaniment alone (voicing starts fresh).
:: section-accompaniment-voice ( plan section texture
                                 options -- voice )
    plan [
        plan section section-skeleton texture
        options plan meter>> accompaniment-meter
        accompaniment-voice
    ] (in-plan-context) ;

! --- filling sections with galant schemata ---

<PRIVATE

! Head schemata cycled before the cadential schema.
! Prinner leads, not Romanesca: a section closing on a
! tonic octave into Romanesca's opening octave parallels
! it, while Prinner's opening sixth does not.
: (schema-cycle) ( -- names )
    { "prinner" "monte" "fonte" "romanesca"
      "prinner-modulating" } ;

! The closing schema for a section cadence; a one-bar
! section closes with the two-stage Comma (perfect or
! plagal) or Passo Indietro (the rest).
:: (final-schema) ( section -- name )
    section bars>> 1 = [
        section cadence>>
        { "perfect" "plagal" } member?
        "comma" "passo-indietro" ?
    ] [
        section cadence>> {
            { "perfect" "cadenza-semplice" }
            { "deceptive" "deceptive-cadence" }
            { "plagal" "prinner" }
            { "half" "prinner-modulating" }
            { "none" "prinner-modulating" }
        } at
    ] if ;

! Head stage count and the head schema names covering
! it (the last may be truncated to the stage grid).
:: (head-schemata) ( section -- names stage-count )
    section bars>> 2 * 4 - 0 max :> count
    count 4 / ceiling >integer :> units
    units zero? [ { } ] [
        units (schema-cycle) length / ceiling >integer
        [ (schema-cycle) ] replicate concat units head
    ] if count ;

! Stage pitches for the section: head schemata stages
! truncated to the head count, then the final schema
! (a three-stage final schema's last stage doubled),
! spelled in the section key and respelled under the
! home anchor in the plan tuning.
:: (section-schema-stages) ( plan section -- stages )
    plan section section-tonic :> tonic
    section mode>> :> mode
    section (head-schemata) :> head-count :> head-names
    head-names
    [ schema-by-name tonic mode schema-stage-pitches ]
    map concat head-count head
    section (final-schema) schema-by-name
    tonic mode schema-stage-pitches :> final
    final length 3 = section bars>> 1 > and
    [ final final last suffix ] [ final ] if append
    [| stage |
        stage first [| pitch |
            plan [ pitch step>> pitch semi>> spelled ]
            (in-plan-context)
        ] map
        plan [ stage second step>> stage second semi>>
               spelled ] (in-plan-context) 2array
    ] map ;

! Events from stages at the plan meter: one stage is
! half a bar, a two-note melody stage splits it.
:: (schema-voices) ( plan stages -- voices )
    plan meter>> time-signature-duration 2 / :> stage-dur
    stages [| stage |
        stage first [| pitch |
            pitch stage-dur stage first length /
            { } note-event boa
        ] map
        stage second stage-dur { } note-event boa
        1array 2array
    ] map
    dup [ first ] map concat
    swap [ second ] map concat
    [ plan meter>> dup time-signature-duration
      rebar-events/time f voice-part boa ] bi@ 2array ;

PRIVATE>

! section-schema-names: the schema chain filling the
! section, head schemata plus the cadential schema the
! section cadence selects (perfect Cadenza Semplice,
! deceptive Deceptive Cadence, plagal Prinner, half or
! none Modulating Prinner (closing on V6); one-bar sections Comma or Passo
! Indietro). The last head schema may be truncated to
! the section's stage grid.
:: section-schema-names ( plan section -- names )
    section (head-schemata) drop
    section (final-schema) suffix ;

! fill-section-schema: melody and bass voices filling
! the section with its schema chain in the section
! key, half a bar per stage at the plan meter. This
! is the motive-repetition alternative: the material
! is the prototype chain, undecorated -- develop
! ornaments it, accompaniment can fill its skeleton
! (schema>skeleton per name in section-schema-names).
:: fill-section-schema ( plan section -- voices )
    plan plan section (section-schema-stages)
    (schema-voices) ;

! plan-fill-schema: the whole form's { melody bass },
! key changes and rehearsal marks at section heads and
! the plan tempo on the melody, as plan-fill-motive.
:: plan-fill-schema ( plan -- voices )
    plan sections>>
    [ plan swap fill-section-schema ] map :> filled
    filled [ first ] map seq-voices
    plan swap (with-section-keys)
    plan swap (with-rehearsal-marks)
    plan tempo>> [
        drop "metronome" { 1/4 } plan tempo>> suffix
        <mark-value> (mark-first)
    ] when*
    filled [ second ] map seq-voices 2array ;

! --- realizing a score ---

<PRIVATE

:: (plan-score) ( plan staves -- score )
    staves <score>
    plan tonic>> >>tonic
    plan mode>> >>mode
    plan tuning>> >>tuning-name
    plan meter>> >>time ;

PRIVATE>

! plan-realize/options: grand-staff score, motive melody
! on the treble staff, accompaniment in the named
! texture on the bass staff.
:: plan-realize/options ( plan motive texture options
                          -- score )
    plan motive plan-fill-motive 1array treble-staff
    plan texture options plan-accompaniment-voice
    1array bass-staff 2array piano-staff 1array
    plan swap (plan-score) ;

:: plan-realize ( plan motive texture -- score )
    plan motive texture <accompaniment-options>
    plan-realize/options ;

! plan-realize/single: both voices on one treble staff,
! the accompaniment raised an octave from its bass
! register.
:: plan-realize/single ( plan motive texture -- score )
    plan motive plan-fill-motive
    plan texture
    <accompaniment-options> 1 accompaniment-register
    plan-accompaniment-voice 2array treble-staff 1array
    plan swap (plan-score) ;

! plan-realize/schema: grand-staff score from the
! schema fill alone -- schema melody on the treble
! staff, schema bass on the bass staff, no accompaniment
! texture. The bass is the prototype's bass line, so
! the harmony is stated by two voices; fill the
! section skeletons with accompaniment instead when a
! fuller texture is wanted.
:: plan-realize/schema ( plan -- score )
    plan plan-fill-schema :> voices
    voices first 1array treble-staff
    voices second 1array bass-staff 2array piano-staff
    1array plan swap (plan-score) ;
