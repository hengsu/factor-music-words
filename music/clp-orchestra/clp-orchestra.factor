! Factor Music Words -- orchestration assignment
! by CLP.
!
! The ensemble counterpart of music.clp-voice:
! given a chord progression (same chord format:
! { pcs root-pc [bass] }, pcs ordered root third
! fifth [seventh], a spelled pitch class
! { step semi } reduced, generated pitches
! { step semi } absolute with c4 = { 28 0 }) and
! an ensemble ordered high to low, assign every
! instrument a chord tone at every chord,
! minimizing total melodic movement plus soft
! penalties, using factor.clp.  An instrument is
! either a name from music.notation.orchestrate's
! range table ("flute", "clarinet", "horn",
! "violin", ...; practical sounding ranges, with
! the usual transposition for clarinet/trumpet in
! Bb, horn in F and double-bass) or a spec
! { name lo hi [transpose [comfortable]] } with
! sounding range lo..hi in semi (c4 = 0),
! transpose { dstep dsemi } the written pitch
! minus the sounding pitch (f or absent: none),
! and comfortable { lo hi } a preferred sounding
! range (f or absent: no preference).  Duplicate
! names are allowed (violin 1 and 2 as custom
! specs); ranges and transpositions are sounding
! based, so a transposing part's written pitches
! are reported separately in the result.
!
! Hard rules: every pitch is a chord tone inside
! the instrument's sounding range; the lowest
! instrument sounds the bass tone (root unless
! the chord specifies a bass, figured bass as in
! music.clp-voice; f lets the solver choose);
! coverage -- root, third and seventh (when
! present) sound somewhere (the fifth may be
! omitted, as in four-voice writing); no
! doubling of the given pitch classes;
! an optional per-pitch-class cap (balance);
! no crossing between adjacent instruments in
! ensemble order (unison doubling allowed),
! unless switched off; tendency resolutions as
! in music.clp-voice, per instrument.  Soft
! preferences, priced by reification into the
! objective: doubling the root is rewarded,
! doubling the third penalized, playing outside
! the comfortable range penalized, and an
! adjacent gap over an octave penalized
! (spacing/balance).  Weights come from the
! options assoc (see orch-problem) and are in
! semitones of movement; hard rules stay hard.
! The result is verified by building a score of
! the sounding parts and running harmony-check;
! findings are reported, not hidden -- in a
! doubled orchestral texture some findings
! (parallels between doublings, doubled thirds)
! are the checker's four-voice conventions
! speaking, and are left for the reader to judge.
!
! When no assignment exists, orchestrate/explain
! answers a clp-explanation: every constraint is
! named with its rule, chord and instruments, so
! the deletion core says what conflicts.  Domains
! (ranges, bass tone, chord tones) are given, so
! an impossible range shows as an empty core
! with the wiped domain.
USING: accessors arrays assocs combinators factor.clp
       formatting io kernel locals make math
       math.order math.parser music.notation
       music.notation.harmony music.notation.model
       music.notation.orchestrate
       music.notation.pitches music.notation.tuning
       sequences sequences.generalizations sets sorting
       strings vectors ;
IN: music.clp-orchestra

! parts: sounding pitches per instrument (ensemble
! order); written: the same transposed to written
! pitch; cost is the objective (movement plus
! signed soft penalty), broken down in movement
! and penalty; findings from harmony-check on the
! sounding score.
TUPLE: orch-result parts written cost movement
       penalty nodes findings ensemble ;

<PRIVATE

: (pc-of) ( pitch -- pc )
    [ first 7 floored-mod ] [ second 12 floored-mod ] bi
    2array ;

:: (pitches-for) ( pc range -- pitches )
    { -36 -24 -12 0 12 24 36 } [ pc second + ] map
    [ range first range second between? ] filter
    [| semi |
        pc first semi pc second - 12 /i 4 + 7 * +
        semi 2array
    ] map ;

:: (pc-name) ( pc -- string )
    pc first { "C" "D" "E" "F" "G" "A" "B" } nth
    pc second pc first { 0 2 4 5 7 9 11 } nth -
    dup 0 > [ drop "#" ] [ 0 < "b" "" ? ] if append ;

: (pitch-name) ( pitch -- string )
    [ first 7 floored-mod
      { "C" "D" "E" "F" "G" "A" "B" } nth ]
    [ dup first 7 /i number>string
      swap dup second
      swap first dup 7 /i 12 * swap 7 floored-mod
      { 0 2 4 5 7 9 11 } nth + 48 - -
      dup 0 > [ drop "#" ] [ 0 < "b" "" ? ] if
      swap append ]
    bi append ;

! Written minus sounding for the named table:
! clarinet/trumpet in Bb sound a major second
! below written, horn in F a perfect fifth,
! double-bass an octave.
: (table-transpose) ( name -- transpose )
    H{
        { "clarinet" { 1 2 } }
        { "trumpet" { 1 2 } }
        { "horn" { 4 7 } }
        { "double-bass" { 7 12 } }
    } at* [ ] [ drop { 0 0 } ] if ;

! Resolve one instrument to a uniform spec
! { name lo hi transpose comfortable }.
:: (resolve) ( instrument -- spec )
    instrument string? [
        instrument instrument-range :> range
        instrument range low-semi>> range high-semi>>
        instrument (table-transpose) f 5 narray
    ] [
        instrument length 3 <
        [ "instrument spec is { name lo hi [transpose [comfortable]] }"
          throw ] when
        instrument first instrument second instrument third
        instrument length 4 >=
        [ instrument fourth dup [ ] [ drop { 0 0 } ] if ]
        [ { 0 0 } ] if
        instrument length 5 >=
        [ 4 instrument nth ] [ f ] if
        5 narray
    ] if
    dup [ second ] [ third ] bi > [
        drop "instrument range lo above hi" throw
    ] when ;

:: (resolve-ensemble) ( ensemble -- specs )
    ensemble empty?
    [ "ensemble is empty" throw ] when
    ensemble length 99 >
    [ "ensemble over 99 instruments" throw ] when
    ensemble [ (resolve) ] map ;

: (spec-name) ( spec -- name ) first ;
: (spec-range) ( spec -- range )
    [ second ] [ third ] bi 2array ;
: (spec-transpose) ( spec -- transpose ) fourth ;
: (spec-comfortable) ( spec -- comfortable/f )
    4 swap nth ;

:: (option) ( options key default -- value )
    key options at* [ ] [ drop default ] if ;

:: (weight) ( options key default -- weight )
    options "weights" H{ } (option) :> weights
    weights key default (option)
    dup integer? not over 0 < or
    [ "soft weight is a nonnegative integer" throw ]
    when ;

! Bass tone index, as in music.clp-voice.
:: (figured-bass) ( string -- index )
    string {
        { "" [ 0 ] } { "53" [ 0 ] } { "6" [ 1 ] }
        { "64" [ 2 ] } { "7" [ 0 ] } { "65" [ 1 ] }
        { "43" [ 2 ] } { "42" [ 3 ] } { "2" [ 3 ] }
        [ "unknown figured bass: " string append throw ]
    } case ;

:: (bass-pc) ( chord -- pc/f )
    chord length 3 < [ chord second ] [
        chord third dup integer? [
            dup chord first length >=
            [ "bass index out of range" throw ] when
            dup 0 = [ drop chord second ]
            [ chord first nth ] if
        ] [
            dup string? [
                (figured-bass) dup 0 =
                [ drop chord second ]
                [ chord first nth ] if
            ] when
        ] if
    ] if ;

:: (domain) ( chord spec lowest? -- pitches )
    chord first [| pc |
        pc spec (spec-range) (pitches-for)
    ] map concat
    lowest? chord (bass-pc) and [
        [ (pc-of) chord (bass-pc) = ] filter
    ] when
    [ second ] sort-by ;

:: (var) ( t i -- name ) t 100 * i + ;

! Pitch-class booleans for one chord: an assoc
! pc -> { bool per instrument }, each reified to
! "instrument i sounds pc".  Coverage, doubling
! caps and the doubling soft preferences all
! count over these, which keeps every constraint
! small (a direct n-ary pitch constraint would
! make support search enumerate pitch tuples).
:: (pc-bools) ( problem chord t specs options -- assoc )
    H{ } clone :> table
    chord first [| pc index |
        index 2 = options "max-per-pc" f (option) not and
        pc options "no-double" { } (option) member? not and
        [ ] [
        specs [| spec i |
            t pc (pc-name) i "pc-%d-%s-%d" sprintf :> bool
            problem bool { 0 1 } clp-var drop
            problem bool t i (var) 1array
            [| vals | vals first (pc-of) pc = ]
            bool t 1 + pc (pc-name) spec (spec-name)
            "和音%dで%sが%sを鳴らす" sprintf
            reify/named drop
            bool
        ] map-index pc table set-at
        ] if
    ] each-index
    table ;

:: (count-constraint)
    ( problem bools quot name description -- )
    problem bools quot name description
    constrain/named drop ;

! Hard rules for one chord over its pc booleans:
! coverage, no-double, per-pc cap.
:: (add-chord-rules)
    ( problem chord t specs options table -- )
    specs length :> n
    chord first [| pc index |
        pc table at :> bools
        index 2 = not [
            problem bools
            [| vals | vals sum 1 >= ]
            t pc (pc-name) "coverage-%d-%s" sprintf
            t 1 + pc (pc-name)
            "和音%dで%sがどこかで鳴る（構成音の充足）"
            sprintf (count-constraint)
        ] when
        pc options "no-double" { } (option) member? [
            problem bools
            [| vals | vals sum 1 <= ]
            t pc (pc-name) "no-double-%d-%s" sprintf
            t 1 + pc (pc-name)
            "和音%dで%sを重複しない" sprintf
            (count-constraint)
        ] when
        options "max-per-pc" f (option) [
            options "max-per-pc" f (option) :> cap
            problem bools
            [| vals | vals sum cap <= ]
            t pc (pc-name) "max-per-pc-%d-%s" sprintf
            t 1 + pc (pc-name) cap
            "和音%dで%sは%d人まで（バランス）" sprintf
            (count-constraint)
        ] when
    ] each-index ;

! Soft doubling preferences for one chord: root
! doubled rewarded, third doubled penalized.
! Answers { bool signed-weight } pairs.
:: (add-doubling-soft)
    ( problem chord t options table -- pairs )
    V{ } clone :> pairs
    options "double-root" 3 (weight) 0 > [
    chord first first table at :> root-bools
    t "soft-double-root-%d" sprintf :> rbool
    problem rbool { 0 1 } clp-var drop
    problem rbool root-bools
    [| vals | vals sum 2 >= ] rbool
    t 1 + options "double-root" 3 (weight)
    "軟制約: 和音%dで根音を重複する（報酬%d）" sprintf
    reify/named drop
    rbool options "double-root" 3 (weight) neg
    2array pairs push
    ] when
    chord first length 2 >=
    options "double-third" 5 (weight) 0 > and [
        chord first second table at :> third-bools
        t "soft-double-third-%d" sprintf :> tbool
        problem tbool { 0 1 } clp-var drop
        problem tbool third-bools
        [| vals | vals sum 2 >= ] tbool
        t 1 + options "double-third" 5 (weight)
        "軟制約: 和音%dで三度を重複する（罰則%d）"
        sprintf reify/named drop
        tbool options "double-third" 5 (weight)
        2array pairs push
    ] when
    pairs >array ;

! Soft per-instrument preferences: outside the
! comfortable range, and adjacent spacing over
! an octave.  Answers pairs.
:: (add-placement-soft)
    ( problem t specs options -- pairs )
    V{ } clone :> pairs
    specs [| spec i |
        spec (spec-comfortable)
        options "comfortable" 2 (weight) 0 > and [
            spec (spec-comfortable) :> comfort
            t i "soft-comfort-%d-%d" sprintf :> bool
            problem bool { 0 1 } clp-var drop
            problem bool t i (var) 1array
            [| vals |
                vals first second
                comfort first comfort second
                between? not
            ] bool
            t 1 + spec (spec-name)
            options "comfortable" 2 (weight)
            "軟制約: 和音%dで%sが快適音域の外（罰則%d）"
            sprintf reify/named drop
            bool options "comfortable" 2 (weight)
            2array pairs push
        ] when
    ] each-index
    options "spacing" 2 (weight) 0 > [
    specs length 1 - <iota> [| i |
        t i "soft-spacing-%d-%d" sprintf :> bool
        problem bool { 0 1 } clp-var drop
        problem bool t i (var) t i 1 + (var) 2array
        [| vals |
            vals first second vals second second - 12 >
        ] bool
        t 1 + i specs nth (spec-name)
        i 1 + specs nth (spec-name)
        options "spacing" 2 (weight)
        "軟制約: 和音%dで%sと%sの間隔が八度超（罰則%d）"
        sprintf reify/named drop
        bool options "spacing" 2 (weight)
        2array pairs push
    ] each
    ] when
    pairs >array ;

! Adjacent no-crossing (unison allowed).
:: (add-crossing) ( problem t specs -- )
    specs length 1 - <iota> [| i |
        problem t i (var) t i 1 + (var) 2array
        [| vals |
            vals first second vals second second >=
        ]
        t i "no-crossing-%d-%d" sprintf
        t 1 + i specs nth (spec-name)
        i 1 + specs nth (spec-name)
        "和音%dで%sが%sより下へ交差しない" sprintf
        constrain/named drop
    ] each ;

! Tendency resolutions, per instrument: sounding
! pc at transition t forces the exact delta.
:: (add-tendencies) ( problem specs options -- )
    options "tendencies" { } (option) [| tendency |
        tendency first :> t
        tendency second :> pc
        tendency third :> dstep
        tendency fourth :> dsemi
        specs [| spec i |
            problem t i (var) t 1 + i (var) 2array
            [| vals |
                vals first (pc-of) pc = [
                    vals second first vals first first -
                    dstep =
                    vals second second
                    vals first second - dsemi = and
                ] [ t ] if
            ]
            t pc (pc-name) i "tendency-%d-%s-%d" sprintf
            t 1 + pc (pc-name) spec (spec-name)
            "和音%dの%s（%s）は次で解決する" sprintf
            constrain/named drop
        ] each-index
    ] each ;

! Cheapest melodic line for one instrument
! through the current domains (dynamic
! programming over semitones): admissible, exact
! on singletons, as in music.clp-voice.
:: (chain-bound) ( semis-by-chord -- bound )
    semis-by-chord rest
    semis-by-chord first [ 0 ] H{ } map>assoc
    [| costs semis |
        semis [| semi |
            semi costs f [| best prev cost |
                cost semi prev - abs +
                best [ min ] when*
            ] assoc-reduce
        ] H{ } map>assoc
    ] reduce values infimum ;

:: (movement-bound) ( chords specs domains -- bound )
    specs [| spec i |
        chords <iota> [| t |
            t i (var) domains at [ second ] map members
        ] map (chain-bound)
    ] map-index sum ;

:: (soft-bound) ( pairs domains -- bound )
    pairs [| pair |
        pair first domains at :> domain
        domain { 1 } = [ pair second ] [
            domain { 0 } = [ 0 ]
            [ pair second 0 min ] if
        ] if
    ] map sum ;

:: (soft-penalty) ( pairs solution -- penalty )
    pairs [| pair |
        pair second pair first solution at *
    ] map sum ;

:: (parts-of) ( chords specs solution -- parts )
    specs [| spec i |
        chords <iota> [| t |
            t i (var) solution at
        ] map
    ] map-index ;

:: (written-of) ( parts specs -- written )
    parts specs [| line spec |
        spec (spec-transpose) :> transpose
        line [| pitch |
            pitch first transpose first +
            pitch second transpose second + 2array
        ] map
    ] 2map ;

:: (movement-of) ( parts -- movement )
    parts [| line |
        line length 1 - <iota> [| t |
            t 1 + line nth second t line nth second -
            abs
        ] map sum
    ] map sum ;

! Sounding score for harmony-check: one staff per
! instrument, treble or bass by first pitch,
! named, under one choir group.
:: (orch-score) ( parts specs -- score )
    parts specs [| line spec |
        [ line [| pitch |
              pitch first pitch second spelled h ,
          ] each ] voice 1array
        line first second -5 >=
        [ treble-staff ] [ bass-staff ] if
        spec (spec-name) named
    ] 2map
    dup length 1 > [ choir-group 1array ] when
    <score> c4 >>tonic ;

PRIVATE>

! orch-instrument: resolve one instrument (name
! or spec) to the uniform spec
! { name lo hi transpose comfortable }.
: orch-instrument ( instrument -- spec )
    (resolve) ;

! orch-problem: the CLP problem for assigning
! progression to ensemble, the soft
! { boolean signed-weight } pairs, and the
! resolved instrument specs.  Options is an
! assoc, all keys optional: "no-double" pitch
! classes never doubled, "tendencies" as in
! music.clp-voice, "no-crossing" (default t),
! "max-per-pc" cap on instruments per pitch
! class (default f, no cap), "weights" assoc
! with "double-root" reward (3), "double-third"
! penalty (5), "comfortable" penalty (2) and
! "spacing" penalty (2); weights are nonnegative
! integers in semitones of movement, and 0
! removes that preference entirely.
:: orch-problem ( progression ensemble options
                  -- problem pairs specs )
    ensemble (resolve-ensemble) :> specs
    <clp> :> problem
    V{ } clone :> pairs
    progression [| chord t |
        specs [| spec i |
            problem t i (var)
            chord spec i specs length 1 - = (domain)
            clp-var drop
        ] each-index
        problem chord t specs options (pc-bools) :> table
        problem chord t specs options table
        (add-chord-rules)
        problem chord t options table
        (add-doubling-soft) pairs push-all
        problem t specs options (add-placement-soft)
        pairs push-all
        options "no-crossing" t (option) [
            problem t specs (add-crossing)
        ] when
    ] each-index
    problem specs options (add-tendencies)
    problem pairs >array specs ;

! orchestrate: assign progression to ensemble
! (high to low) minimizing movement plus soft
! penalties, verified with harmony-check on the
! sounding score.  Answers an orch-result, or f
! when no assignment satisfies the hard rules.
:: orchestrate ( progression ensemble options
                 -- result/f )
    progression ensemble options orch-problem
    :> specs :> pairs :> problem
    problem [| domains |
        progression length specs domains
        (movement-bound)
        pairs domains (soft-bound) +
    ] clp-optimize/domains :> nodes :> cost :> solution
    solution [
        progression length specs solution (parts-of)
        :> parts
        parts parts specs (written-of) cost
        parts (movement-of)
        pairs solution (soft-penalty) nodes
        parts specs (orch-score) harmony-check
        specs orch-result boa
    ] [ f ] if ;

! orchestrate/explain: why no assignment exists,
! as a clp-explanation, or f when one does.
: orchestrate/explain
    ( progression ensemble options
      -- explanation/f )
    orch-problem 2drop clp-explain ;

<PRIVATE

:: (var-label) ( var -- string )
    var string? [ var ] [
        var 100 /i 1 + var 100 mod
        "和音%d・楽器%d" sprintf
    ] if ;

:: (constraint-label) ( constraint -- string )
    constraint description>>
    [ ] [ constraint name>> ] if* ;

PRIVATE>

! orch-explanation-lines: the explanation in
! Japanese; the core is subset-minimal (removing
! any one listed rule makes it satisfiable,
! domains as given), not guaranteed smallest.
:: orch-explanation-lines ( explanation -- lines )
    V{ } clone :> lines
    "解がありません" lines push
    explanation core>> empty? [
        "制約以前に領域が矛盾しています（音域・バス音・構成音の範囲で解なし）"
        lines push
    ] [
        explanation core>> length explanation total>>
        "矛盾する制約（部分集合最小の核、%d件／全%d件）:"
        sprintf lines push
        explanation core>> [| constraint |
            "- " constraint (constraint-label) append
            " [" append constraint name>> append "]"
            append lines push
        ] each
        "※ どれか1件を外せば解けます（領域は所与。最小件数の保証はありません）"
        lines push
    ] if
    explanation wiped>> [
        explanation wiped>> :> wiped
        wiped var>> (var-label)
        wiped domain>>
        [ dup array? [ (pitch-name) ]
          [ number>string ] if ] map " " join
        dup empty? [ drop "（空）" ] when
        "伝播で %s の領域が空になりました（直前: %s）"
        sprintf
        wiped constraint>> [
            "／原因の制約: " append
            wiped constraint>> (constraint-label) append
        ] when
        lines push
    ] when
    explanation checks>>
    "充足可能性の確認: %d回（削除法）" sprintf
    lines push
    lines >array ;

! orch-explanation.: print the explanation lines.
: orch-explanation. ( explanation -- )
    orch-explanation-lines [ print ] each ;

! The demonstration: I V7 I IV in C for flute,
! Bb clarinet and string quartet (violin 1,
! violin 2, viola, cello), leading tone and
! chordal seventh resolving, leading tone never
! doubled.  Ranges are the practical band each
! part is asked to stay in, narrower than the
! table extremes; wider ranges and longer
! progressions search much harder (the bound
! does not see coverage coupling), which is the
! stated limit of this prototype.
: orch-demo-progression
    ( -- progression ensemble options )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } { 3 5 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 3 5 } { 5 9 } { 0 0 } } { 3 5 } } }
    { { "flute" 12 26 { 0 0 } { 12 24 } }
      { "violin-1" 7 21 { 0 0 } { 7 19 } }
      { "clarinet" 0 14 { 1 2 } { 0 12 } }
      { "violin-2" -2 12 { 0 0 } { -2 9 } }
      { "viola" -9 5 { 0 0 } { -9 2 } }
      { "cello" -19 -5 { 0 0 } { -17 -7 } } }
    H{
        { "no-double" { { 6 11 } } }
        { "tendencies"
          { { 1 { 6 11 } 1 1 } { 1 { 3 5 } -1 -1 } } }
    } ;

<PRIVATE

:: (orch-print) ( result -- )
    result [
        result ensemble>> result parts>>
        result written>> [| spec line written |
            spec (spec-name) ": " append
            line [ (pitch-name) ] map " " join append
            line written = not [
                "  (written: " append
                written [ (pitch-name) ] map " " join
                append ")" append
            ] when print
        ] 3each
        result movement>>
        "movement %d semitones\n" printf
        result penalty>> "soft penalty %d\n" printf
        result cost>> "objective %d\n" printf
        result nodes>> "search nodes %d\n" printf
        result findings>> dup empty?
        [ drop "harmony-check: no findings" print ]
        [ [ kind>> ] map members sort
          [| kind |
              kind result findings>>
              [ kind>> kind = ] count
              "harmony-check: %s x%d\n" printf
          ] each
        ] if
    ] [ "no assignment found" print ] if ;

PRIVATE>

! orch-demo.: generate, print and verify the demo.
: orch-demo. ( -- )
    orch-demo-progression orchestrate (orch-print) ;

! orch-unsat-demo.: two unsatisfiable requests:
! one cello that cannot cover bass and third at
! once, and two instruments both pinned to the
! root under a no-double rule with the third
! uncovered.
: orch-unsat-demo. ( -- )
    "== 例1: バス音が音域にない ==" print
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { "cello" 2 12 } } H{ }
    orchestrate/explain orch-explanation.
    "== 例2: 根音に固定された2人と重複禁止 ==" print
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { "a" 0 0 } { "b" -12 -12 } }
    H{ { "no-double" { { 0 0 } } } }
    orchestrate/explain orch-explanation. ;
