! Factor Music Words -- voice-leading generation by CLP.
!
! The inverse of music.notation.harmony: harmony-check
! inspects a written score; this vocabulary generates
! four-voice voice leading from a chord progression,
! minimizing total melodic movement subject to the
! same conventions, using factor.clp.  A chord is
! { pcs root-pc } or { pcs root-pc bass }, pcs ordered
! root third fifth [seventh]; bass picks the bass
! chord tone: an index into pcs (0 root, 1 third,
! 2 fifth, 3 seventh), a figured-bass string ("53"
! or "" root, "6" first inversion, "64" second,
! "7" root seventh, "65" / "43" / "42" or "2" the
! seventh inversions), or f to let the solver choose
! any chord tone (movement minimization guides the
! choice; the doubling rules below then apply to
! whichever tone lands in the bass).  No bass element
! means root position, as before.  A spelled pitch
! class pc is { step semi } reduced (step mod 7,
! semi mod 12, C based), a generated pitch is
! { step semi } absolute (c4 = { 28 0 }).  Constraints:
! voice ranges, the specified tone in the bass,
! root/third/seventh present (fifth may be omitted
! in root position only; inverted chords are
! complete), first inversion does not double the
! bass (third), a second-inversion triad doubles
! the bass (fifth, the cadential-64 convention),
! no doubling of
! the given tendency pitch classes, no voice crossing,
! spacing at most an octave between upper adjacent
! voices, no overlap, no parallel fifths/octaves
! (spelling-aware, as in harmony), no direct perfect
! interval in the outer voices by leap, and tendency
! resolutions supplied per transition as
! { transition pc dstep dsemi }: a voice sounding pc
! at that chord must move by exactly that step/semi
! delta into the next chord.  The result is verified
! by building a score and running harmony-check on it;
! findings are reported, not hidden.
!
! voice-leading/nct adds non-chord tones, specified
! per embellishment as { kind transition voice }
! (any element may be f, letting the solver choose
! by enumeration over the candidates, cheapest total
! movement winning; at most one embellishment per
! transition, so the embellished slice is unambiguous).
! Kinds follow music.notation.nonchord: "PT" passing,
! "NT" neighbour and "ESC" escape sound in the second
! half of chord transition, against that chord;
! "SUS" suspension, "RET" retardation and "APP"
! appoggiatura sound on the onset of chord
! transition+1 and resolve inside it (upper voices
! only).  PT steps through, NT steps away and back,
! ESC steps in and leaps out against the step, SUS
! is prepared (the same pitch as the previous chord
! tone) and resolves down by step from a 4-3, 7-6
! or 9-8 figure above the bass, RET resolves up
! from 7-8 or 4-5, APP leaps in to a dissonant figure
! (2nd, 4th, 7th or 9th above the bass) and resolves
! by step against the leap.  The embellishment pitch
! is never a chord tone of the chord it sounds
! against, its melodic intervals are never augmented
! or diminished (tritone included), and the motion
! into and out of the embellished slice is checked
! against every other voice with the same parallel /
! direct-perfect rules, plus crossing, spacing and
! overlap at the slice.  Cost is total melodic
! movement including the embellishment (its two
! legs replace the direct chord-to-chord move), and
! the domain lower bound inserts the embellishment
! variable into its voice's chain, so it stays
! admissible and exact on singletons.  The result's
! embellishments slot lists { kind transition voice
! pitch } for each non-chord tone placed.
!
! voice-leading/soft makes some conventions soft
! instead of hard, through factor.clp reification:
! each soft spec { kind weight [threshold] } adds a
! boolean variable per transition (and voice) tied
! by reify to the condition, and the objective
! becomes total movement plus signed penalties --
! { "leap" weight threshold } penalizes each upper
! voice moving more than threshold semitones,
! { "common-tone" weight } rewards each upper voice
! keeping its exact pitch, { "contrary" weight }
! rewards outer voices moving in contrary motion.
! Weights are nonnegative; a reward is a negative
! penalty.  The result's cost is the objective, its
! movement slot the plain movement and its penalty
! slot the signed soft total (both zero / the cost
! itself for the hard generators).  The domain bound
! adds, per boolean, its penalty when fixed to 1,
! 0 when fixed to 0, and min(0, penalty) while
! undecided, which lower-bounds every completion
! and is exact on singletons, so the soft optimum
! is exact too.  Hard rules stay hard: a soft spec
! can trade movement against leaps or rewards, but
! never against parallels or tendency resolutions.
! Soft constraints are named (soft-leap-... and so
! on), so explanation naming covers them; being
! satisfiable by construction they never appear in
! an unsatisfiable core, which deletion drops them
! from, correctly.
!
! When no voice leading exists, voice-leading/explain
! (and voice-leading/nct/explain for complete specs)
! answers a clp-explanation instead of f: every
! constraint here is named with its rule, chords and
! voices, and factor.clp's deletion-based core picks
! a subset-minimal conflicting set, rendered in
! Japanese by vl-explanation. (vl-unsat-demo. shows
! three).  Domains (ranges, specified bass, chord
! tones) are given, so an impossible bass shows as
! an empty core with the wiped domain.
USING: accessors arrays assocs combinators factor.clp
       formatting io kernel locals make math math.order
       math.parser music.notation music.notation.harmony
       music.notation.model music.notation.pitches
       music.notation.tuning sequences sets sorting
       strings ;
IN: music.clp-voice

! cost is the objective minimized (movement for the
! hard generators, movement plus signed soft
! penalties for voice-leading/soft); movement and
! penalty break it down (penalty 0 when hard).
TUPLE: vl-result voices cost nodes findings
       embellishments penalty movement ;

! Voice ranges in semi (c4 = 0): soprano, alto, tenor,
! bass.
CONSTANT: voice-ranges
    { { 0 19 } { -3 14 } { -10 9 } { -17 2 } }

<PRIVATE

! Names for constraint explanations: every constraint
! is added with constrain/named, an English slug and
! a Japanese description naming the rule, the chord
! or transition (1-based in descriptions) and the
! voices, so clp-explain can say what conflicts.
CONSTANT: (voice-slugs)
    { "soprano" "alto" "tenor" "bass" }
CONSTANT: (voice-names)
    { "ソプラノ" "アルト" "テノール" "バス" }

: (voice-slug) ( voice -- string )
    (voice-slugs) nth ;

: (voice-name) ( voice -- string )
    (voice-names) nth ;

:: (pc-name) ( pc -- string )
    pc first { "C" "D" "E" "F" "G" "A" "B" } nth
    pc second pc first { 0 2 4 5 7 9 11 } nth -
    dup 0 > [ drop "#" ] [ 0 < "b" "" ? ] if append ;

: (pc-of) ( pitch -- pc )
    [ first 7 floored-mod ] [ second 12 floored-mod ] bi
    2array ;

! Absolute pitches with spelled pitch class pc inside
! a semi range.
:: (pitches-for) ( pc range -- pitches )
    { -24 -12 0 12 24 } [ pc second + ] map
    [ range first range second between? ] filter
    [| semi |
        pc first semi pc second - 12 /i 4 + 7 * +
        semi 2array
    ] map ;

! Bass tone index of a chord: 0 root, 1 third,
! 2 fifth, 3 seventh, or f for solver-chosen.
:: (figured-bass) ( string -- index )
    string {
        { "" [ 0 ] } { "53" [ 0 ] } { "6" [ 1 ] }
        { "64" [ 2 ] } { "7" [ 0 ] } { "65" [ 1 ] }
        { "43" [ 2 ] } { "42" [ 3 ] } { "2" [ 3 ] }
        [ "unknown figured bass: " string append throw ]
    } case ;

:: (bass-index) ( chord -- index/f )
    chord length 3 < [ 0 ] [
        chord third dup integer? [ ] [
            dup string? [ (figured-bass) ] when
        ] if
        dup [ dup chord first length >=
              [ "bass index out of range" throw ] when
            ] when
    ] if ;

! The pc the bass must sound, or f when free.  Index
! 0 is the stated root-pc (kept from the original
! two-element chord form), other indices read pcs.
:: (bass-pc) ( chord -- pc/f )
    chord (bass-index) dup [
        dup 0 = [ drop chord second ]
        [ chord first nth ] if
    ] when ;

:: (domain) ( chord voice -- pitches )
    chord first [| pc |
        pc voice voice-ranges nth (pitches-for)
    ] map concat
    voice 3 = chord (bass-pc) and [
        [ (pc-of) chord (bass-pc) = ] filter
    ] when
    [ second ] sort-by ;

:: (var) ( chord voice -- name )
    chord 4 * voice + ;

:: (doubled?) ( pc vals -- ? )
    vals [ (pc-of) pc = ] count 1 > ;

! Completeness and inversion doubling for one chord.
! Root position: root and third (and seventh, when
! present) must sound, the fifth may be omitted, the
! standard incomplete chord.  Inverted chords are
! complete (every pc sounds); a first inversion does
! not double its bass (the third -- doubling the
! root or fifth instead, and never a tendency tone,
! which no-double already bars), and a
! second-inversion triad doubles its bass (the
! fifth, as in the cadential 64).  A seventh chord
! complete in four voices doubles nothing.  The
! rules read the tone actually in the bass, so a
! solver-chosen bass (f) is judged the same way.
:: (chord-ok?) ( chord vals -- ? )
    vals fourth (pc-of) chord first index :> bass
    bass 0 = [
        chord first dup length 3 >=
        [ 2 swap remove-nth ] when
    ] [ chord first ] if [| pc |
        vals [ (pc-of) pc = ] any?
    ] all?
    bass 1 = [
        vals fourth (pc-of) vals (doubled?) not and
    ] when
    bass 2 = chord first length 3 = and [
        vals fourth (pc-of) vals (doubled?) and
    ] when ;

! Perfect class of a spelled interval, as in harmony:
! "fifth", "octave" (unison included) or f.
:: (perfect-class) ( p q -- class/f )
    q second p second - abs :> dsemi
    q first p first - abs :> dstep
    {
        { [ dsemi 12 mod 7 = dstep 7 mod 4 = and ]
          [ "fifth" ] }
        { [ dsemi 12 mod 0 = dstep 7 mod 0 = and ]
          [ "octave" ] }
        [ f ]
    } cond ;

: (sign) ( n -- -1/0/1 )
    dup 0 > [ drop 1 ] [ 0 < -1 0 ? ] if ;

! vals = { p q p' q' }: no parallel perfect interval,
! and for the outer pair no direct perfect by leap.
:: (motion-ok?) ( outer? vals -- ? )
    vals first vals second (perfect-class) :> before
    vals third vals fourth (perfect-class) :> after
    vals third second vals first second - (sign) :> mp
    vals fourth second vals second second - (sign) :> mq
    before before after = and mp 0 = not and
    mq 0 = not and mp mq = and not
    outer? [
        after before after = not and
        mp 0 = not and mq 0 = not and mp mq = and
        vals third second vals first second - abs 2 >
        and not and
    ] when ;

:: (add-chord-constraints) ( problem progression
                             no-double t -- )
    t progression nth :> chord
    4 <iota> [ t swap (var) ] map :> vars
    problem vars [| vals | chord vals (chord-ok?) ]
    t 1 + "chord-%d-completeness-doubling" sprintf
    t 1 + "和音%dの完全性・重複規則（転回形は完全形、第1転回はバス重複禁止、第2転回はバス重複）"
    sprintf constrain/named drop
    no-double [| pc |
        problem vars [| vals | pc vals (doubled?) not ]
        t 1 + pc (pc-name)
        "chord-%d-no-double-%s" sprintf
        t 1 + pc (pc-name)
        "和音%dで %s を重複しない" sprintf
        constrain/named drop
    ] each
    3 <iota> [| voice |
        problem
        t voice (var) t voice 1 + (var) 2array
        [| vals |
            vals first second vals second second >=
            voice 2 < [
                vals first second vals second second -
                12 <= and
            ] when
        ]
        t 1 + voice (voice-slug) voice 1 + (voice-slug)
        "chord-%d-crossing-spacing-%s-%s" sprintf
        t 1 + voice (voice-name) voice 1 + (voice-name)
        "和音%dで %s と %s が交差しない（上声部間は八度以内）"
        sprintf constrain/named drop
    ] each ;

:: (add-motion-constraints) ( problem chords -- )
    chords 1 - <iota> [| t |
        4 <iota> [| i |
            4 <iota> [ i > ] filter [| j |
                problem
                t i (var) t j (var)
                t 1 + i (var) t 1 + j (var) 4array
                [| vals |
                    i 0 = j 3 = and vals (motion-ok?)
                ]
                t 1 + i (voice-slug) j (voice-slug)
                "transition-%d-parallel-%s-%s" sprintf
                i 0 = j 3 = and [
                    t 1 + t 2 + i (voice-name) j (voice-name)
                    "和音%d→%dで %s と %s の並行五度・八度と直接完全音程（跳躍）を禁止"
                    sprintf
                ] [
                    t 1 + t 2 + i (voice-name) j (voice-name)
                    "和音%d→%dで %s と %s の並行五度・八度を禁止"
                    sprintf
                ] if constrain/named drop
            ] each
            i 3 < [
                ! no overlap with the voice below
                problem
                t i 1 + (var) t 1 + i (var) 2array
                [| vals |
                    vals second second vals first second >=
                ]
                t 1 + i (voice-slug) i 1 + (voice-slug)
                "transition-%d-overlap-%s-%s-up" sprintf
                t 1 + t 2 + i (voice-name)
                i 1 + (voice-name)
                "和音%d→%dで %s が前和音の %s より下へ重ならない"
                sprintf constrain/named drop
                problem
                t i (var) t 1 + i 1 + (var) 2array
                [| vals |
                    vals second second vals first second <=
                ]
                t 1 + i (voice-slug) i 1 + (voice-slug)
                "transition-%d-overlap-%s-%s-down" sprintf
                t 1 + t 2 + i 1 + (voice-name)
                i (voice-name)
                "和音%d→%dで %s が前和音の %s より上へ重ならない"
                sprintf constrain/named drop
            ] when
        ] each
    ] each ;

:: (add-tendencies) ( problem tendencies -- )
    tendencies [| tendency |
        tendency first :> t
        4 <iota> [| voice |
            problem
            t voice (var) t 1 + voice (var) 2array
            [| vals |
                vals first (pc-of) tendency second = [
                    vals second first vals first first -
                    tendency third =
                    vals second second vals first second -
                    tendency fourth = and
                ] [ t ] if
            ]
            t 1 + tendency second (pc-name)
            voice (voice-slug)
            "transition-%d-tendency-%s-%s" sprintf
            t 1 + t 2 + tendency second (pc-name)
            voice (voice-name)
            "和音%d→%dで傾向音 %s を解決する（%s）"
            sprintf constrain/named drop
        ] each
    ] each ;

! Lower bound, per voice: the cheapest melodic line
! through the current domains, by dynamic programming
! over the chord sequence (costs are { semi cost }
! pairs for the pitches still open at each chord).
! Summed over the four voices this is admissible: it
! drops every cross-voice constraint, so each voice's
! chain minimum lower-bounds that voice's movement in
! any completion, and the sum lower-bounds the total.
! It also dominates counting only transitions whose
! both ends are fixed: fixed pitches pin their chain
! segment, and the triangle inequality makes the
! cheapest route between them cost at least the direct
! movement.  On singleton domains it is the movement
! itself.
:: (chain-step) ( costs semis -- costs' )
    semis [| semi |
        semi
        costs [| pair |
            pair second semi pair first - abs +
        ] map minimum
        2array
    ] map ;

:: (chain-bound) ( semis-by-chord -- bound )
    semis-by-chord empty? [ 0 ] [
        semis-by-chord rest
        semis-by-chord first [ 0 2array ] map
        [ (chain-step) ] reduce
        [ second ] map minimum
    ] if ;

:: (movement-bound) ( chords domains -- bound )
    4 <iota> [| voice |
        chords <iota> [| t |
            t voice (var) domains at [ second ] map
        ] map (chain-bound)
    ] map sum ;

! --- non-chord tones ---

CONSTANT: (nct-kinds)
    { "PT" "NT" "ESC" "SUS" "RET" "APP" }

: (onset-kind?) ( kind -- ? )
    { "SUS" "RET" "APP" } member? ;

: (nct-var) ( index -- name ) 1000 + ;

:: (validate-ncts) ( progression ncts -- )
    ncts [| spec |
        spec length 3 = not
        [ "nct spec is { kind transition voice }" throw ]
        when
        spec first :> kind
        kind [
            kind (nct-kinds) member? not
            [ "unknown nct kind" throw ] when
        ] when
        spec second :> transition
        transition [
            transition integer? not
            transition 0 < or
            transition progression length 1 - >= or
            [ "nct transition out of range" throw ] when
        ] when
        spec third :> voice
        voice [
            voice integer? not voice 0 < or voice 3 > or
            [ "nct voice out of range" throw ] when
            kind [ kind (onset-kind?) ] [ f ] if
            voice 3 = and
            [ "onset nct needs an upper voice" throw ]
            when
        ] when
    ] each
    ncts [ second ] map sift dup length
    swap members length = not
    [ "at most one nct per transition" throw ] when ;

: (natural-semi) ( step -- semi )
    dup 7 floored-mod { 0 2 4 5 7 9 11 } nth
    swap 28 - dup 7 floored-mod - 7 /i 12 * + ;

! Every spelled pitch in a voice's range, alter
! -1..1: the embellishment variable's universe
! before the chord/figure filters below.
:: (pitch-universe) ( voice -- pitches )
    36 <iota> [ 14 + ] map [| step |
        { -1 0 1 } [| alter |
            step step (natural-semi) alter + 2array
        ] map
    ] map concat
    [ second voice voice-ranges nth
      first2 between? ] filter ;

! Figure { dstep dsemi } of a pitch class above a
! bass pitch class, reduced by octave.
:: (figure-pc) ( pc bass-pc -- figure )
    pc first bass-pc first - 7 floored-mod
    pc second bass-pc second - 12 floored-mod
    2array ;

: (nct-figures) ( kind -- figures )
    {
        { "SUS" [ { { 3 5 } { 6 10 } { 1 2 } } ] }
        { "RET" [ { { 6 10 } { 3 5 } } ] }
        { "APP" [ { { 1 1 } { 1 2 } { 3 5 } { 6 10 } } ] }
        [ drop { } ]
    } case ;

! The chord an embellishment sounds against: the
! transition's first chord for PT/NT/ESC (second
! half of it), the second chord for SUS/RET/APP
! (its onset).
:: (sounding-chord) ( progression spec -- chord )
    spec first (onset-kind?)
    [ spec second 1 + ] [ spec second ] if
    progression nth ;

:: (nct-domain) ( progression spec -- pitches )
    progression spec (sounding-chord) :> chord
    spec third (pitch-universe)
    [ (pc-of) chord first member? not ] filter
    spec first (onset-kind?) [
        chord (bass-pc) :> specified-bass
        specified-bass [ specified-bass 1array ]
        [ chord first ] if :> bass-pcs
        [| pitch |
            bass-pcs [| bass-pc |
                pitch (pc-of) bass-pc (figure-pc)
                spec first (nct-figures) member?
            ] any?
        ] filter
    ] when ;

:: (step-move?) ( p q -- ? )
    q first p first - :> dstep
    q second p second - :> dsemi
    dstep abs 1 = dsemi abs 1 2 between? and
    dstep dsemi * 0 > and ;

:: (leap-move?) ( p q -- ? )
    q first p first - abs 2 >= ;

! No augmented or diminished melodic interval
! (the tritone is augmented fourth / diminished
! fifth, so it is out on both spellings), and the
! spelling and the sounding direction agree.
:: (melodic-ok?) ( p q -- ? )
    q first p first - :> dstep
    q second p second - :> dsemi
    dstep 0 = dsemi 0 = or
    [ dstep 0 = dsemi 0 = and ]
    [ dstep dsemi * 0 > ] if
    dstep abs 7 mod :> class
    dstep abs class - 7 /i 12 *
    class { 0 2 4 5 7 9 11 } nth + :> expected
    dsemi abs expected -
    class { { 0 } { -1 0 } { -1 0 } { 0 }
            { 0 } { -1 0 } { -1 0 } } nth
    member? and ;

:: (nct-ok?) ( progression spec vals -- ? )
    vals first :> a
    vals second :> x
    vals third :> b
    a x (melodic-ok?) x b (melodic-ok?) and
    x (pc-of)
    progression spec (sounding-chord) first
    member? not and
    spec first {
        { "PT" [
            a x (step-move?) x b (step-move?) and
            x first a first - (sign)
            b first x first - (sign) = and ] }
        { "NT" [ a x (step-move?) a b = and ] }
        { "ESC" [
            a x (step-move?) x b (leap-move?) and
            x first a first - (sign)
            b first x first - (sign) * -1 = and ] }
        { "SUS" [
            x a = x b (step-move?) and
            b first x first - -1 = and
            x (pc-of) vals fourth (pc-of) (figure-pc)
            "SUS" (nct-figures) member? and ] }
        { "RET" [
            x a = x b (step-move?) and
            b first x first - 1 = and
            x (pc-of) vals fourth (pc-of) (figure-pc)
            "RET" (nct-figures) member? and ] }
        { "APP" [
            a x (leap-move?) x b (step-move?) and
            x first a first - (sign)
            b first x first - (sign) * -1 = and
            x (pc-of) vals fourth (pc-of) (figure-pc)
            "APP" (nct-figures) member? and ] }
    } case and ;

:: (add-nct-constraints) ( problem progression
                           spec index -- )
    spec first :> kind
    spec second :> t
    spec third :> voice
    index (nct-var) :> xvar
    problem xvar progression spec (nct-domain)
    clp-var drop
    kind (onset-kind?) :> onset?
    problem
    t voice (var) xvar t 1 + voice (var)
    onset? [ t 1 + 3 (var) 4array ]
    [ 3array ] if
    [| vals | progression spec vals (nct-ok?) ]
    index 1 + kind t 1 + voice (voice-slug)
    "nct-%d-%s-transition-%d-%s" sprintf
    kind t 1 + t 2 + voice (voice-name)
    "非和声音 %s（和音%d→%d、%s）の型・予備・解決"
    sprintf constrain/named drop
    ! crossing, spacing and overlap at the slice:
    ! neighbours sustained from the sounding chord,
    ! and the neighbours of the other chord for
    ! overlap against the embellishment pitch.
    { -1 1 } [ voice + ] map
    [ 0 3 between? ] filter [| other |
        onset? [ t 1 + ] [ t ] if :> sustained
        onset? [ t ] [ t 1 + ] if :> across
        { sustained across } [| chord-index |
            problem xvar chord-index other (var) 2array
            [| vals |
                other voice < [
                    vals second second vals first second >=
                    other 2 < [
                        vals second second
                        vals first second - 12 <= and
                    ] when
                ] [
                    vals first second vals second second >=
                    voice 2 < [
                        vals first second
                        vals second second - 12 <= and
                    ] when
                ] if
            ]
            index 1 + voice (voice-slug)
            other (voice-slug) chord-index 1 +
            "nct-%d-slice-crossing-%s-%s-chord-%d" sprintf
            voice (voice-name) other (voice-name)
            chord-index 1 +
            "非和声音の断面で %s と %s が交差・重なりしない（和音%d基準）"
            sprintf constrain/named drop
        ] each
    ] each
    ! parallels / direct perfects on the motion into
    ! or out of the embellished slice, against every
    ! other voice (the other leg has the other voice
    ! stationary, so it cannot make parallels).
    4 <iota> [ voice = not ] filter [| other |
        voice 0 = other 3 = and
        voice 3 = other 0 = and or :> outer?
        problem
        onset? [
            t voice (var) t other (var)
            xvar t 1 + other (var) 4array
        ] [
            xvar t other (var)
            t 1 + voice (var) t 1 + other (var) 4array
        ] if
        [| vals | outer? vals (motion-ok?) ]
        index 1 + voice (voice-slug) other (voice-slug)
        "nct-%d-parallel-%s-%s" sprintf
        voice (voice-name) other (voice-name)
        "非和声音の出入りで %s と %s の並行五度・八度を作らない"
        sprintf constrain/named drop
    ] each ;

! Index of the embellishment at a transition in a
! voice, of the given timing, or f.
:: (nct-at) ( ncts transition voice onset? -- index/f )
    ncts [| spec index |
        spec second transition =
        spec third voice = and
        spec first (onset-kind?) onset? = and
    ] find-index drop ;

! The domain lower bound with embellishments: each
! voice's chain gains the embellishment variable's
! semis at its place in the sequence (before the
! resolution chord for onset kinds, after the first
! chord for the others), so the bound prices the
! embellishment legs and stays exact on singletons.
:: (movement-bound/nct) ( chords domains ncts -- bound )
    4 <iota> [| voice |
        V{ } clone :> positions
        chords <iota> [| chord-index |
            ncts chord-index 1 - voice t (nct-at) [
                (nct-var) domains at [ second ] map
                positions push
            ] when*
            chord-index voice (var) domains at
            [ second ] map positions push
            ncts chord-index voice f (nct-at) [
                (nct-var) domains at [ second ] map
                positions push
            ] when*
        ] each
        positions >array (chain-bound)
    ] map sum ;

:: (embellishments-of) ( ncts solution -- embellishments )
    ncts [| spec index |
        spec first spec second spec third
        index (nct-var) solution at 4array
    ] map-index ;

:: (embellishment-at)
    ( embellishments transition voice onset? -- emb/f )
    embellishments [| emb |
        emb second transition =
        emb third voice = and
        emb first (onset-kind?) onset? = and
    ] find nip ;

:: (voices-of) ( chords solution -- voices )
    4 <iota> [| voice |
        chords <iota> [| t |
            t voice (var) solution at
        ] map
    ] map ;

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

PRIVATE>

<PRIVATE

:: (score-of-parts) ( parts -- score )
    0 parts nth 1array treble-staff
    1 parts nth 1array treble-staff
    2 parts nth 1array bass-staff
    3 parts nth 1array bass-staff
    4array choir-group 1array <score> c4 >>tonic ;

PRIVATE>

! vl-score: the generated voices as a four-voice score
! (half notes, C major tonic) for harmony-check.
:: vl-score ( voices -- score )
    voices [| line |
        [ line [| pitch |
              pitch first pitch second spelled h ,
          ] each ] voice
    ] map (score-of-parts) ;

! vl-score/nct: the same with embellishments written
! in: each chord is a half note, split into quarters
! in the embellished voice (chord tone then PT/NT/ESC,
! or SUS/RET/APP then its resolution).
:: vl-score/nct ( voices embellishments -- score )
    voices [| line voice-index |
        [ line [| pitch chord-index |
              embellishments chord-index 1 - voice-index t
              (embellishment-at) [
                  fourth dup first swap second
                  spelled q ,
              ] when*
              pitch first pitch second spelled
              embellishments chord-index voice-index f
              (embellishment-at)
              embellishments chord-index 1 - voice-index t
              (embellishment-at) or
              [ q ] [ h ] if ,
              embellishments chord-index voice-index f
              (embellishment-at) [
                  fourth dup first swap second
                  spelled q ,
              ] when*
          ] each-index ] voice
    ] map-index (score-of-parts) ;

! vl-problem: the CLP problem for a progression (see
! the header for the chord and tendency formats).
:: vl-problem ( progression tendencies no-double
                -- problem )
    <clp> :> problem
    progression [| chord t |
        4 <iota> [| voice |
            problem t voice (var) chord voice (domain)
            clp-var drop
        ] each
        problem progression no-double t
        (add-chord-constraints)
    ] each-index
    problem progression length (add-motion-constraints)
    problem tendencies (add-tendencies)
    problem ;

! voice-leading: generate movement-minimal four-voice
! voice leading for progression, verified with
! harmony-check.  Answers an vl-result, or f when no
! voice leading satisfies the constraints.
:: voice-leading ( progression tendencies no-double
                   -- result/f )
    progression tendencies no-double vl-problem
    [| domains |
        progression length domains (movement-bound)
    ] clp-optimize/domains :> nodes :> cost :> solution
    solution [
        progression length solution (voices-of) :> voices
        voices cost nodes
        voices vl-score harmony-check { } 0 cost
        vl-result boa
    ] [ f ] if ;

! vl-problem/nct: the CLP problem with embellishment
! variables and constraints added.  Specs must be
! complete ({ kind transition voice }, no f).
:: vl-problem/nct ( progression tendencies no-double
                    ncts -- problem )
    progression ncts (validate-ncts)
    progression tendencies no-double vl-problem
    :> problem
    ncts [| spec index |
        problem progression spec index
        (add-nct-constraints)
    ] each-index
    problem ;

<PRIVATE

:: (voice-leading/nct/specified)
    ( progression tendencies no-double ncts
      -- result/f )
    progression tendencies no-double ncts vl-problem/nct
    [| domains |
        progression length domains ncts
        (movement-bound/nct)
    ] clp-optimize/domains :> nodes :> cost :> solution
    solution [
        progression length solution (voices-of) :> voices
        ncts solution (embellishments-of)
        :> embellishments
        voices cost nodes
        voices embellishments vl-score/nct harmony-check
        embellishments 0 cost vl-result boa
    ] [ f ] if ;

! Candidate completions of one spec: f kind, f
! transition and f voice range over everything legal
! (onset kinds in upper voices only).
:: (nct-candidates) ( progression spec -- specs )
    spec first :> kind
    kind [ kind 1array ] [ (nct-kinds) ] if :> kinds
    spec second :> transition
    transition [ transition 1array ]
    [ progression length 1 - <iota> ] if
    :> transitions
    spec third :> voice
    voice [ voice 1array ] [ 4 <iota> ] if :> voices
    kinds [| kind |
        transitions [| transition |
            voices [| voice |
                kind (onset-kind?) voice 3 = and not
                [ kind transition voice 3array ]
                [ f ] if
            ] map sift
        ] map concat
    ] map concat ;

:: (nct-candidate-lists) ( progression ncts -- lists )
    ncts { { } } [| lists spec |
        lists [| prefix |
            progression spec (nct-candidates)
            [ prefix swap suffix ] map
        ] map concat
    ] reduce
    [ [ second ] map dup length
      swap members length = ] filter
    dup length 2000 >
    [ "too many nct candidates to enumerate" throw ]
    when ;

PRIVATE>

! voice-leading/nct: voice-leading with non-chord
! tones (see the header for kinds and rules).  A
! spec element may be f -- kind, transition or voice
! left to the solver, chosen by enumerating the
! candidate completions and keeping the cheapest
! total movement (nodes then counts every candidate
! searched).  At most one embellishment per
! transition.  Answers an vl-result whose
! embellishments slot lists { kind transition voice
! pitch }, or f when nothing satisfies everything.
:: voice-leading/nct ( progression tendencies
                       no-double ncts -- result/f )
    progression ncts (validate-ncts)
    ncts [ [ ] all? ] all? [
        progression tendencies no-double ncts
        (voice-leading/nct/specified)
    ] [
        progression ncts (nct-candidate-lists)
        [| candidate |
            progression tendencies no-double candidate
            (voice-leading/nct/specified)
        ] map sift :> results
        results empty? [ f ] [
            results [ cost>> ] sort-by first :> best
            best results [ nodes>> ] map sum >>nodes
        ] if
    ] if ;

! voice-leading/explain: why no voice leading
! exists, as a clp-explanation (see factor.clp), or
! f when one does.  The core names the conflicting
! rules (parallel, tendency, doubling, ... with
! chords and voices); domains -- voice ranges, the
! specified bass tone, chord-tone membership -- are
! taken as given, so an impossible bass or range
! shows as an empty core with a wiped domain.
: voice-leading/explain
    ( progression tendencies no-double
      -- explanation/f )
    vl-problem clp-explain ;

! voice-leading/nct/explain: the same with
! non-chord tones.  Specs must be complete (no f):
! a solver-chosen spec that fails is a choice among
! candidates, not one problem to explain.
:: voice-leading/nct/explain
    ( progression tendencies no-double ncts
      -- explanation/f )
    ncts [ [ ] all? ] all? not
    [ "explain needs complete nct specs" throw ] when
    progression tendencies no-double ncts
    vl-problem/nct clp-explain ;

<PRIVATE

! A variable decoded for display: chord/voice, or
! an embellishment variable.
:: (var-label) ( var -- string )
    var string? [ var ] [
    var 1000 >= [
        var 999 - "非和声音%d" sprintf
    ] [
        var 4 /i 1 + var 4 mod (voice-name)
        "和音%d・%s" sprintf
    ] if ] if ;

:: (constraint-label) ( constraint -- string )
    constraint description>>
    [ ] [ constraint name>> ] if* ;

:: (vl-constraint-line) ( constraint -- line )
    "- " constraint (constraint-label) append
    " [" append constraint name>> append "]" append ;

PRIVATE>

! vl-explanation-lines: the explanation in Japanese,
! for display.  The core is subset-minimal: removing
! any one listed rule makes the request satisfiable
! (domains as given); it is not guaranteed smallest.
:: vl-explanation-lines ( explanation -- lines )
    V{ } clone :> lines
    "解がありません" lines push
    explanation core>> empty? [
        "制約以前に領域が矛盾しています（音域・指定バス音・和音構成音の範囲で解なし）"
        lines push
    ] [
        explanation core>> length explanation total>>
        "矛盾する制約（部分集合最小の核、%d件／全%d件）:"
        sprintf lines push
        explanation core>>
        [ (vl-constraint-line) lines push ] each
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

! vl-explanation.: print the explanation lines.
: vl-explanation. ( explanation -- )
    vl-explanation-lines [ print ] each ;

! Three unsatisfiable requests, for vl-unsat-demo.:
! (1) a root pitch class outside the chord pcs, so
! the bass domain is empty before any rule applies;
! (2) a first-inversion tonic that must be complete
! and may not double its bass, with both remaining
! tones forbidden to double; (3) a suspension over
! an unchanged chord, where the held pitch is a
! chord tone of the chord it sounds against.
: vl-unsat-demo. ( -- )
    "== 例1: バス音が和音構成音にない ==" print
    { { { { 0 0 } { 2 4 } } { 4 7 } } } { } { }
    voice-leading/explain vl-explanation.
    "== 例2: 第1転回の重複規則と重複禁止の衝突 ==" print
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } "6" } }
    { } { { 0 0 } { 4 7 } }
    voice-leading/explain vl-explanation.
    "== 例3: 同じ和音の上への掛留音 ==" print
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { } { } { { "SUS" 0 0 } }
    voice-leading/nct/explain vl-explanation. ;

! The demonstration progression I V7 I IV V I in C,
! with leading-tone and chordal-seventh resolutions
! and no doubled leading tone.
: vl-demo-progression ( -- progression tendencies no-double )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } { 3 5 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 3 5 } { 5 9 } { 0 0 } } { 3 5 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 1 { 6 11 } 1 1 }
      { 1 { 3 5 } -1 -1 }
      { 4 { 6 11 } 1 1 } }
    { { 6 11 } } ;

! The inversion demonstration I V6 I IV I64 V I in
! C: first-inversion dominant with the leading tone
! resolving in the bass, then the cadential 64 (bass
! doubled, 6-5 and 4-3 resolutions forced as
! tendencies E to D and C to B over the dominant
! pedal) into V I.
: vl-inversion-progression
    ( -- progression tendencies no-double )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } "6" }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 3 5 } { 5 9 } { 0 0 } } { 3 5 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } "64" }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 1 { 6 11 } 1 1 }
      { 4 { 2 4 } -1 -2 }
      { 4 { 0 0 } -1 -1 }
      { 5 { 6 11 } 1 1 } }
    { { 6 11 } } ;

! The non-chord-tone demonstration I V I IV V I in
! C: a 4-3 suspension in the soprano over the first
! dominant (prepared C held over V, resolving to B,
! which then resolves as leading tone), and a
! passing tone in the alto into the final tonic.
: vl-nct-progression
    ( -- progression tendencies no-double ncts )
    { { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } }
      { { { 3 5 } { 5 9 } { 0 0 } } { 3 5 } }
      { { { 4 7 } { 6 11 } { 1 2 } } { 4 7 } }
      { { { 0 0 } { 2 4 } { 4 7 } } { 0 0 } } }
    { { 1 { 6 11 } 1 1 }
      { 4 { 6 11 } 1 1 } }
    { { 6 11 } }
    { { "SUS" 0 0 } { "PT" 4 1 } } ;

<PRIVATE

! Chord-to-chord movement of the voices alone, for
! the cost breakdown: total movement (the result
! cost) minus this is what the embellishments add
! over the direct moves they replace.
:: (chord-movement) ( voices -- movement )
    voices [| line |
        line [ second ] map dup rest swap
        [ - abs ] 2map sum
    ] map sum ;

:: (nct-token) ( emb -- string )
    "(" emb fourth (pitch-name) append
    " " append emb first append ")" append ;

:: (vl-print/nct) ( result -- )
    result [
        result voices>> [| line voice-index |
            line [| pitch chord-index |
                pitch (pitch-name) :> token!
                result embellishments>> chord-index 1 -
                voice-index t (embellishment-at) [
                    (nct-token) " " append token append
                    token!
                ] when*
                result embellishments>> chord-index
                voice-index f (embellishment-at) [
                    (nct-token) " " swap append
                    token swap append token!
                ] when*
                token
            ] map-index " " join print
        ] each-index
        result cost>> "total movement %d semitones\n"
        printf
        result voices>> (chord-movement) :> chord-cost
        chord-cost
        "chord-to-chord movement %d semitones\n" printf
        result cost>> chord-cost -
        "embellishment extra %d semitones\n" printf
        result nodes>> "search nodes %d\n" printf
        result findings>> dup empty?
        [ drop "harmony-check: no findings" print ]
        [ [ message>> print ] each ] if
    ] [ "no voice leading found" print ] if ;

:: (vl-print) ( result -- )
    result [
        result voices>> [ [ (pitch-name) ] map " " join
                          print ] each
        result cost>> "total movement %d semitones\n" printf
        result nodes>> "search nodes %d\n" printf
        result findings>> dup empty?
        [ drop "harmony-check: no findings" print ]
        [ [ message>> print ] each ] if
    ] [ "no voice leading found" print ] if ;

PRIVATE>

<PRIVATE

:: (validate-softs) ( softs -- )
    softs [| spec |
        spec first { "leap" "common-tone" "contrary" }
        member? not
        [ "unknown soft kind" throw ] when
        spec second integer? not spec second 0 < or
        [ "soft weight is a nonnegative integer" throw ]
        when
        spec first "leap" = [
            spec length 3 < spec third integer? not or
            spec third 0 < or
            [ "leap soft spec is { \"leap\" weight threshold }"
              throw ] when
        ] when
    ] each ;

! Add one soft spec's reified booleans; answers the
! { boolean signed-weight } pairs (penalty positive,
! reward negative) the objective sums over.
:: (add-soft) ( problem chords spec -- pairs )
    spec first :> kind
    spec second :> weight
    V{ } clone :> pairs
    chords 1 - <iota> [| t |
        kind "contrary" = [
            t 1 + "soft-contrary-%d" sprintf :> bool
            problem bool { 0 1 } clp-var drop
            problem bool
            t 0 (var) t 3 (var)
            t 1 + 0 (var) t 1 + 3 (var) 4array
            [| vals |
                vals third second vals first second -
                (sign)
                vals fourth second vals second second -
                (sign) * -1 =
            ] bool
            t 1 + t 2 + weight
            "軟制約: 和音%d→%dで外声部が反行する（報酬%d）"
            sprintf reify/named drop
            bool weight neg 2array pairs push
        ] [
            3 <iota> [| voice |
                kind t 1 + voice (voice-slug)
                "soft-%s-%d-%s" sprintf :> bool
                problem bool { 0 1 } clp-var drop
                problem bool
                t voice (var) t 1 + voice (var) 2array
                kind "leap" = [
                    [| vals |
                        vals second second
                        vals first second - abs
                        spec third >
                    ]
                ] [
                    [| vals | vals first vals second = ]
                ] if bool
                kind "leap" = [
                    t 1 + t 2 + voice (voice-name)
                    spec third weight
                    "軟制約: 和音%d→%dで%sが%d半音を超えて跳躍する（罰則%d）"
                    sprintf
                ] [
                    t 1 + t 2 + voice (voice-name) weight
                    "軟制約: 和音%d→%dで%sが共通音を保つ（報酬%d）"
                    sprintf
                ] if reify/named drop
                bool kind "leap" = [ weight ]
                [ weight neg ] if 2array pairs push
            ] each
        ] if
    ] each
    pairs >array ;

! Lower bound of the soft total over current
! domains: a boolean fixed to 1 contributes its
! signed weight, fixed to 0 contributes 0, and
! undecided contributes min(0, weight) -- a penalty
! might still be avoided, a reward might still be
! earned.  Admissible, and exact on singletons.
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

PRIVATE>

! vl-problem/soft: the CLP problem with soft
! constraints added by reification, plus the
! { boolean signed-weight } pairs.  A soft spec is
! { "leap" weight threshold } (penalize each upper
! voice moving more than threshold semitones),
! { "common-tone" weight } (reward each upper voice
! keeping its exact pitch) or { "contrary" weight }
! (reward outer-voice contrary motion); weights are
! nonnegative integers.
:: vl-problem/soft ( progression tendencies no-double
                     softs -- problem pairs )
    softs (validate-softs)
    progression tendencies no-double vl-problem
    :> problem
    softs [| spec |
        problem progression length spec (add-soft)
    ]
    map concat :> pairs
    problem pairs ;

! voice-leading/soft: voice-leading with soft
! constraints priced into the objective: cost is
! movement plus signed soft penalties, broken down
! in the movement and penalty slots.  Hard rules
! stay hard; only the soft tradeoffs move.  The
! domain bound (movement chain bound plus the soft
! bound above) is admissible and exact on
! singletons, so the soft optimum is exact.
:: voice-leading/soft ( progression tendencies
                        no-double softs -- result/f )
    progression tendencies no-double softs
    vl-problem/soft :> pairs :> problem
    problem [| domains |
        progression length domains (movement-bound)
        pairs domains (soft-bound) +
    ] clp-optimize/domains :> nodes :> cost :> solution
    solution [
        progression length solution (voices-of) :> voices
        voices cost nodes
        voices vl-score harmony-check { }
        pairs solution (soft-penalty)
        voices (chord-movement) vl-result boa
    ] [ f ] if ;

! voice-leading/soft/explain: why no voice leading
! exists under the hard rules, soft specs present.
! Soft constraints are named like the rest, but
! satisfiable by construction, so deletion drops
! them from any core: the core names hard rules.
:: voice-leading/soft/explain
    ( progression tendencies no-double softs
      -- explanation/f )
    progression tendencies no-double softs
    vl-problem/soft drop clp-explain ;

! vl-demo.: generate, print and verify the demo.
: vl-demo. ( -- )
    vl-demo-progression voice-leading (vl-print) ;

! vl-inversion-demo.: the same for inversions.
: vl-inversion-demo. ( -- )
    vl-inversion-progression voice-leading (vl-print) ;

! vl-nct-demo.: generate, print (non-chord tones in
! parentheses) and verify the embellished demo.
: vl-nct-demo. ( -- )
    vl-nct-progression voice-leading/nct (vl-print/nct) ;

<PRIVATE

:: (vl-print/soft) ( result -- )
    result [
        result voices>> [ [ (pitch-name) ] map " " join
                          print ] each
        result movement>>
        "movement %d semitones\n" printf
        result penalty>>
        "soft penalty %d\n" printf
        result cost>> "objective %d\n" printf
        result nodes>> "search nodes %d\n" printf
        result findings>> dup empty?
        [ drop "harmony-check: no findings" print ]
        [ [ message>> print ] each ] if
    ] [ "no voice leading found" print ] if ;

PRIVATE>

! vl-soft-demo.: the demo progression under hard
! rules alone, then with two soft tradeoffs.  A
! contrary-motion reward of 5 buys contrary outer
! voices at every transition for 4 extra semitones
! of movement (objective 17 against 23 for the
! hard optimum under the same reward); a leap
! penalty of 10 per upper-voice move over 2
! semitones removes the one such leap (soprano
! F5-D5) at 8 extra semitones (objective 46
! against 48).  Findings stay comma-placement
! info in all three: soft specs never trade
! against the hard rules.
: vl-soft-demo. ( -- )
    "== hard rules only ==" print
    vl-demo-progression voice-leading (vl-print/soft)
    "== contrary reward 5 ==" print
    vl-demo-progression { { "contrary" 5 } }
    voice-leading/soft (vl-print/soft)
    "== leap penalty 10 over 2 semitones ==" print
    vl-demo-progression { { "leap" 10 2 } }
    voice-leading/soft (vl-print/soft) ;
