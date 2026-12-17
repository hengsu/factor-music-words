! Factor Music Words -- Roman-numeral analysis.
!
! The question this vocabulary answers: what is each
! harmony's role in its key? roman-analysis slices a
! written score at every onset boundary (the harmony
! vocabulary's written order: repeat sections contribute
! body plus last alternative once, jumps are not expanded,
! grace and cue notes do not sound), merges consecutive
! slices with the same spelled pitch-class set and bass
! within a bar, and labels each sonority with a Roman
! numeral relative to the key in force: the score tonic
! and mode, replaced from any bar carrying a key change,
! or an explicit key / key segments when the caller knows
! a modulation the key signature does not state (the
! night piece's D-minor middle section under one flat).
!
! Labelling is candidate matching, not a lookup. Every
! root degree, root chromatic offset (diatonic +- 1) and
! quality template is scored against the spelled
! pitch-class set: an unexplained non-chord tone costs
! most, a missing fifth least, a missing third or
! seventh in between. A non-chord pitch whose motion
! classifies as a decoration of the candidate
! (music.notation.nonchord: passing, neighbour,
! appoggiatura, escape, suspension, retardation,
! anticipation, pedal, accented or not) costs less --
! 1 unaccented, 2 accented, against 4 unexplained -- so
! a melody's passing tones do not pull the label to a
! chord that merely contains them. The winning
! candidate's classified residue rides in the tuple's
! decorations slot and is named in the message with its
! resolution ratio; an unresolved suspension or
! appoggiatura is named but earns no discount.
! and a prior prefers diatonic chords, then borrowed
! chords from the parallel mode (iv, flat-VI, flat-III,
! the Neapolitan), then applied-dominant shapes, then
! other chromatic chords. The best candidate wins; the
! roman-chord tuple keeps the non-chord and missing
! pitches, a confidence (matched over matched + extra +
! missing) and a Japanese message, so an ambiguous
! sonority reads as a best match with its residue named,
! not as a verdict. Spelling counts: F-sharp and G-flat
! are different degrees. A sonority no candidate covers
! with at least two chord tones and its root present is
! labelled "?" with confidence 0.
!
! Secondary dominants are a context pass, never a
! single-chord guess: a chromatic major, dominant-seventh
! or diminished chord is relabelled V/x or vii/x only
! when the next distinct chord's root is the target a
! fifth below (a semitone above, for diminished) and the
! target is not the tonic. Without that resolution the
! chord keeps its chromatic numeral (II in C major) and
! the message says so.
!
! Rootless special chords are the same kind of context
! pass, after Open Music Theory v2: an exact spelled
! degree-set pattern (italian It+6 flat-6/1/sharp-4,
! french Fr+6 adding 2, german Ger+6 adding flat-3) is
! an augmented-sixth chord only when the next distinct
! chord is dominant-function (V, V7, vii) or a cadential
! 6/4 (I64 moving to V), because its identity is the
! outward resolution of flat-6 and sharp-4 to 5, not the
! pitch set alone. Spelling separates Ger+6 from the
! enharmonic dominant seventh (sharp-4 against flat-7
! above flat-6), and just intonation separates them
! further: augmented-sixth-ratio is 225/128 (977 cents)
! in the triadic table against the seventh reading's
! 16/9 (996 cents), 7/4 (969) against 25/14 (1004) in
! the septimal table, where equal temperament makes
! both 1000 cents. The message reports the ratio and
! cents under the tuning in force (the score's
! tuning-name, else the current context). The same
! german pitch set between two statements of the tonic
! chord is instead a common-tone augmented sixth CT+6,
! and a diminished-seventh-shaped set retaining the
! root of the tonic or dominant chord it stands between
! (root, flat-3, flat-5, 6 above that root) is a
! common-tone diminished seventh CT°7: same shapes,
! decorative function, decided by the neighbours. A
! special shape without its context keeps its ordinary
! numeral and the message says why it was not read as
! special. Cadences are read at phrase
! boundaries only: a transition into a bar-initial chord
! or the final chord. A half cadence additionally needs
! the dominant to be final or fermata-marked, because
! I-V inside a phrase is not a cadence; the Phrygian
! half (iv6-V in minor) is named separately.
!
! The input side parses a progression string ("I V vi
! IV", "ii7 V7 I", "N6 V i", "V/V V I", "N6 Ger+6 I64
! V I", "I CT°7 I", beats as "I:2 V:2") into an
! accompaniment harmonic skeleton,
! and skeleton>roman-labels reads a skeleton back, so
! analyze(parse(x)) = x for diatonic, borrowed and
! secondary progressions. Inversions parse to explicit
! chords with the bass tone first; the accompaniment
! voicing may still re-voice them by movement, as it
! does every skeleton.
USING: accessors arrays ascii assocs combinators
       formatting hashtables kernel locals make math
       math.functions math.order math.parser
       music.notation.accompaniment
       music.notation.harmony music.notation.model
       music.notation.nonchord
       music.notation.tuning namespaces sequences
       sequences.generalizations sorting splitting
       strings ;
IN: music.notation.roman

! One analysed sonority. bar is 1-based, beat the offset
! in quarter-note beats inside the bar, onset/duration
! in beats from the score start. degree is 0..6 from the
! tonic letter (f for "?"), root the spelled root pitch
! (register near the bass), quality an accompaniment
! quality name, inversion 0..3 or f when the bass is not
! a chord tone, figured the figured-bass string ("",
! "6", "64", "65", "43", "42"), bass/soprano the outer
! written pitches, pitches every distinct pitch class
! sounding, non-chord/missing the residue pitch classes,
! confidence matched/(matched+extra+missing), borrowed?
! parallel-mode borrowing, secondary f or the target
! numeral ("V" in V/V), key the key-signature read
! against, decorations the classified non-chord tones
! of the residue (nonchord-tone tuples), message a
! Japanese explanation.
TUPLE: roman-chord bar beat onset duration label degree
       root quality inversion figured bass soprano pitches
       non-chord missing confidence borrowed? secondary
       key fermata? decorations message ;

! One detected cadence: kind "perfect", "imperfect",
! "half", "phrygian-half", "deceptive" or "plagal"
! (the first, third, fifth and sixth share form-plan's
! cadence names), bar/beat of the target chord,
! from-label/to-label the two numerals, message Japanese.
TUPLE: roman-cadence kind bar beat from-label to-label
       message ;

<PRIVATE

! --- scales, templates, priors ---

: (major-mode?) ( mode -- ? )
    { "major" "ionian" "lydian" "mixolydian" } member? ;

: (scale-semis) ( mode -- semis )
    (major-mode?) { 0 2 4 5 7 9 11 } { 0 2 3 5 7 8 10 } ? ;

! Quality templates: offsets { dstep dsemi } from the
! root, the numeral case the quality prints in, and its
! Japanese name. The quality names are accompaniment's.
CONSTANT: (templates)
    H{
      { "major" { { { 0 0 } { 2 4 } { 4 7 } }
                  "upper" "長三和音" } }
      { "minor" { { { 0 0 } { 2 3 } { 4 7 } }
                  "lower" "短三和音" } }
      { "diminished" { { { 0 0 } { 2 3 } { 4 6 } }
                       "lower" "減三和音" } }
      { "augmented" { { { 0 0 } { 2 4 } { 4 8 } }
                      "upper" "増三和音" } }
      { "sus4" { { { 0 0 } { 3 5 } { 4 7 } }
                 "upper" "四度保留" } }
      { "sus2" { { { 0 0 } { 1 2 } { 4 7 } }
                 "upper" "二度保留" } }
      { "dominant7" { { { 0 0 } { 2 4 } { 4 7 } { 6 10 } }
                      "upper" "属七" } }
      { "major7" { { { 0 0 } { 2 4 } { 4 7 } { 6 11 } }
                   "upper" "長七" } }
      { "minor7" { { { 0 0 } { 2 3 } { 4 7 } { 6 10 } }
                   "lower" "短七" } }
      { "half-diminished"
        { { { 0 0 } { 2 3 } { 4 6 } { 6 10 } }
          "lower" "半減七" } }
      { "diminished7"
        { { { 0 0 } { 2 3 } { 4 6 } { 6 9 } }
          "lower" "減七" } }
      { "minor-major7"
        { { { 0 0 } { 2 3 } { 4 7 } { 6 11 } }
          "lower" "短長七" } }
      { "augmented7"
        { { { 0 0 } { 2 4 } { 4 8 } { 6 10 } }
          "upper" "増七" } }
      ! Special rootless qualities: offsets from the
      ! bass tone (flat-6, or the decorated root for
      ! CTdim7), as in accompaniment. They are in the
      ! table for spelling and naming, but excluded
      ! from generic candidate generation below: only
      ! the context pass may award these labels, at the
      ! one degree each pattern belongs to.
      { "italian-sixth"
        { { { 0 0 } { 2 4 } { 5 10 } }
          "upper" "イタリア増六和音" } }
      { "french-sixth"
        { { { 0 0 } { 2 4 } { 3 6 } { 5 10 } }
          "upper" "フランス増六和音" } }
      { "german-sixth"
        { { { 0 0 } { 2 4 } { 4 7 } { 5 10 } }
          "upper" "ドイツ増六和音" } }
      { "common-tone-augmented-sixth"
        { { { 0 0 } { 2 4 } { 4 7 } { 5 10 } }
          "upper" "共通音増六和音" } }
      { "common-tone-diminished7"
        { { { 0 0 } { 2 3 } { 4 6 } { 5 9 } }
          "lower" "共通音減七和音" } }
    }

CONSTANT: (special-qualities)
    { "italian-sixth" "french-sixth" "german-sixth"
      "common-tone-augmented-sixth"
      "common-tone-diminished7" }

: (special-quality?) ( quality -- ? )
    (special-qualities) member? ;

: (quality-offsets) ( quality -- offsets )
    (templates) at first ;

: (seventh-quality?) ( quality -- ? )
    (quality-offsets) length 4 = ;

CONSTANT: (numerals)
    { { "I" "i" } { "II" "ii" } { "III" "iii" }
      { "IV" "iv" } { "V" "v" } { "VI" "vi" }
      { "VII" "vii" } }

:: (numeral) ( degree quality -- string )
    degree (numerals) nth
    quality (templates) at second "upper" = 0 1 ? swap nth ;

! Diatonic qualities by degree, major then minor. Minor
! follows the harmonic/melodic convention (V major,
! vii diminished) with the natural-minor VII and v and
! the melodic III+ admitted as variants in (prior).
CONSTANT: (diatonic-major)
    { { "major" "major7" "sus4" "sus2" }
      { "minor" "minor7" }
      { "minor" "minor7" }
      { "major" "major7" "sus2" }
      { "major" "dominant7" "sus4" "augmented" }
      { "minor" "minor7" }
      { "diminished" "half-diminished" } }
CONSTANT: (diatonic-minor)
    { { "minor" "minor7" "minor-major7" "sus4" "sus2" }
      { "diminished" "half-diminished" }
      { "major" "major7" "augmented" }
      { "minor" "minor7" "sus4" }
      { "major" "dominant7" "sus4" "augmented" }
      { "major" "major7" }
      { "diminished" "diminished7" } }

! The root dsemi a degree carries in the mode's scale,
! with minor's leading-tone degree read harmonically
! when the quality is diminished (vii in A minor is
! G-sharp, no sharp sign in the numeral), and naturally
! for VII.
:: (reference-semi) ( mode degree quality -- dsemi )
    degree mode (scale-semis) nth :> natural
    mode (major-mode?) not degree 6 = and
    quality { "diminished" "diminished7" } member? and
    [ 11 ] [ natural ] if ;

! Is { degree root-dsemi quality } diatonic in mode?
:: (diatonic?) ( mode degree root-dsemi quality -- ? )
    root-dsemi mode degree quality (reference-semi) =
    quality mode (major-mode?)
    (diatonic-major) (diatonic-minor) ?
    degree swap nth member? and
    ! Natural-minor variants: VII, v, and i with a
    ! raised sixth in the chord is melodic colour, not
    ! a separate root; III+ is in the table already.
    mode (major-mode?) not degree 6 = and
    root-dsemi 10 = and
    quality { "major" "dominant7" } member? and or
    mode (major-mode?) not degree 4 = and
    root-dsemi 7 = and
    quality { "minor" "minor7" } member? and or ;

: (parallel-mode) ( mode -- mode' )
    (major-mode?) "minor" "major" ? ;

! Borrowed: diatonic in the parallel mode, not at home.
! The Neapolitan (flat-II major in either mode) is
! borrowed by convention although parallel minor's ii
! is diminished.
:: (borrowed?) ( mode degree root-dsemi quality -- ? )
    mode degree root-dsemi quality (diatonic?) not
    mode (parallel-mode) degree root-dsemi quality
    (diatonic?) and
    degree 1 = root-dsemi
    1 mode (scale-semis) nth 1 - = and
    quality "major" = and or ;

! Applied-dominant shape: a major/dominant root a fifth
! above some diatonic degree, or a diminished root a
! semitone below one. Such chords earn a lower prior
! than other chromatic chords; the label still needs
! the resolution (see the context pass).
:: (applied-shape?) ( mode degree root-dsemi quality -- ? )
    quality { "major" "dominant7" "augmented"
              "augmented7" } member? [
        7 <iota> [| target |
            degree target 4 + 7 mod =
            root-dsemi 12 floored-mod
            target mode (scale-semis) nth 7 + 12 mod =
            and target 0 = not and
        ] any?
    ] [
        quality { "diminished" "diminished7"
                  "half-diminished" } member? [
            7 <iota> [| target |
                degree target 6 + 7 mod =
                root-dsemi 12 floored-mod
                target mode (scale-semis) nth 1 - 12 mod =
                and target 0 = not and
            ] any?
        ] [ f ] if
    ] if ;

! Prior penalty: diatonic 0, borrowed 1, applied shape
! 2, other chromatic 3. Sus/augmented diatonic entries
! already sit in the tables, so Vsus4 is diatonic.
:: (prior) ( mode degree root-dsemi quality -- penalty )
    {
        { [ mode degree root-dsemi quality (diatonic?) ]
          [ 0 ] }
        { [ mode degree root-dsemi quality (borrowed?) ]
          [ 1 ] }
        { [ mode degree root-dsemi quality
            (applied-shape?) ] [ 2 ] }
        [ 3 ]
    } cond ;

PRIVATE>

<PRIVATE

! --- pitch classes relative to a key ---

! A spelled pitch class relative to the tonic:
! { dstep dsemi }, dstep mod 7, dsemi mod 12.
:: (pitch-pc) ( pitch tonic -- pc )
    pitch step>> tonic step>> - 7 floored-mod
    pitch semi>> tonic semi>> - 12 floored-mod 2array ;

! Representative pitch for a relative pitch class, in
! the tonic's octave band (ratio 1: spelling only).
:: (pc-pitch) ( pc tonic -- pitch )
    tonic step>> pc first +
    tonic semi>> pc second +
    1 pitch boa ;

CONSTANT: (letter-names) { "C" "D" "E" "F" "G" "A" "B" }
CONSTANT: (letter-semis) { 0 2 4 5 7 9 11 }

:: (pitch-name) ( pitch -- string )
    pitch step>> 7 floored-mod :> letter
    pitch step>> 7 /i :> octave
    pitch semi>> letter (letter-semis) nth -
    octave 4 - 12 * - :> alter
    [ letter (letter-names) nth %
      alter 0 > [ alter <iota> [ drop "#" % ] each ] when
      alter 0 < [ alter neg <iota> [ drop "b" % ] each ] when
      octave number>string % ] "" make ;

: (pitch-names) ( pitches -- string )
    [ (pitch-name) ] map " " join ;

: (dedupe) ( seq -- seq' )
    { } [| kept elt |
        elt kept member? [ kept ] [ kept elt suffix ] if
    ] reduce ;

! --- candidate matching ---

TUPLE: candidate degree root-dsemi quality penalty
       matched extra missing inversion ;

! Template pitch classes of a candidate root.
:: (template-pcs) ( degree root-dsemi quality -- pcs )
    quality (quality-offsets) [| offset |
        degree offset first + 7 mod
        root-dsemi offset second + 12 floored-mod 2array
    ] map ;

:: (missing-cost) ( quality missing-pcs degree root-dsemi
                    -- cost )
    quality (quality-offsets) [| offset index |
        degree offset first + 7 mod
        root-dsemi offset second + 12 floored-mod 2array
        missing-pcs member? [
            { { [ index 0 = ] [ 100 ] }
              { [ index 1 = ] [ 2 ] }
              { [ index 2 = ] [ 1 ] }
              [ 2 ] } cond
        ] [ 0 ] if
    ] map-index sum ;

! Cost of one non-chord pitch class against a
! candidate: 1 or 2 when a sounding pitch of that class
! is a classified decoration of the candidate template
! (unaccented or accented), 4 when unexplained.
:: (extra-cost) ( pc tones tonic template -- cost )
    template [ tonic (pc-pitch) ] map :> chord-pitches
    tones [| tone |
        tone pitch>> tonic (pitch-pc) pc =
        tone chord-pitches nonchord-decorates? and
    ] filter :> decorating
    decorating empty? [ 4 ] [
        decorating [ accented?>> 2 1 ? ] map infimum
    ] if ;

! Score one candidate against the sonority pitch
! classes; f when the root is absent or fewer than two
! chord tones sound (a rootless seventh is the
! diminished chord on its third, and matches there).
:: (score-candidate) ( mode pcs bass-pc tones tonic degree
                       root-dsemi quality
                       -- candidate/f )
    degree root-dsemi quality (template-pcs) :> template
    template [ pcs member? ] filter :> matched
    pcs [ template member? not ] filter :> extra
    template [ pcs member? not ] filter :> missing
    degree root-dsemi 12 floored-mod 2array pcs member?
    matched length 2 >= and [
        template [ bass-pc = ] find drop :> inversion
        extra [ tones tonic template (extra-cost) ]
        map sum
        quality missing degree root-dsemi (missing-cost) +
        mode degree root-dsemi quality (prior) +
        inversion f = [ 3/2 ] [ inversion ] if +
        :> penalty
        degree root-dsemi quality penalty matched extra
        missing inversion candidate boa
    ] [ f ] if ;

:: (candidates) ( mode pcs bass-pc tones tonic -- seq )
    7 <iota> [| degree |
        { -1 0 1 } [| shift |
            degree mode (scale-semis) nth shift +
            :> root-dsemi
            (templates) keys
            [ (special-quality?) not ] filter [| quality |
                mode pcs bass-pc tones tonic degree
                root-dsemi quality (score-candidate)
            ] map
        ] map concat
    ] map concat sift ;

! Deterministic order: penalty, then fewer non-chord
! tones, fewer missing, plainer quality, lower degree.
:: (quality-rank) ( quality -- n )
    {
        { [ quality { "major" "minor" "diminished" }
            member? ] [ 0 ] }
        { [ quality (seventh-quality?) ] [ 1 ] }
        [ 2 ]
    } cond ;

: (candidate-key) ( candidate -- key )
    dup penalty>> swap dup extra>> length
    swap dup missing>> length
    swap dup quality>> (quality-rank)
    swap degree>> 5 narray ;

:: (best-candidate) ( mode pcs bass-pc tones tonic
                       -- candidate/f )
    mode pcs bass-pc tones tonic (candidates)
    dup empty? [ drop f ]
    [ [ (candidate-key) ] sort-by first ] if ;

! --- labels ---

:: (figured) ( quality inversion -- string )
    inversion [
        quality (seventh-quality?)
        { "" "65" "43" "42" } { "" "6" "64" } ?
        inversion swap nth
    ] [ "" ] if ;

! Quality suffix before figured bass. For seventh
! qualities the figured bass of an inversion replaces
! the trailing 7 (V65, iiø43); major-seventh keeps its
! M7 and takes the figured bass in parentheses.
:: (quality-suffix) ( quality inversion -- string )
    {
        { [ quality "diminished" = ] [ "°" ] }
        { [ quality "augmented" = ] [ "+" ] }
        { [ quality "sus4" = ] [ "sus4" ] }
        { [ quality "sus2" = ] [ "sus2" ] }
        { [ quality "dominant7" = ]
          [ inversion [ inversion 0 > ] [ f ] if
            "" "7" ? ] }
        { [ quality "minor7" = ]
          [ inversion [ inversion 0 > ] [ f ] if
            "" "7" ? ] }
        { [ quality "half-diminished" = ]
          [ inversion [ inversion 0 > ] [ f ] if
            "ø" "ø7" ? ] }
        { [ quality "diminished7" = ]
          [ inversion [ inversion 0 > ] [ f ] if
            "°" "°7" ? ] }
        { [ quality "major7" = quality "minor-major7" = or ]
          [ "M7" ] }
        { [ quality "augmented7" = ]
          [ inversion [ inversion 0 > ] [ f ] if
            "+" "+7" ? ] }
        [ "" ]
    } cond ;

:: (label-figured) ( quality inversion -- string )
    quality inversion (figured) :> figured
    figured empty? [ "" ] [
        quality { "major7" "minor-major7" "sus4" "sus2" }
        member? [ "(" figured append ")" append ]
        [ figured ] if
    ] if ;

:: (accidental-prefix) ( mode degree root-dsemi quality
                         -- string )
    root-dsemi mode degree quality (reference-semi) -
    :> diff
    {
        { [ diff -1 = ] [ "♭" ] }
        { [ diff 1 = ] [ "♯" ] }
        { [ diff -2 = ] [ "♭♭" ] }
        { [ diff 2 = ] [ "♯♯" ] }
        [ "" ]
    } cond ;

:: (candidate-label) ( mode candidate -- string )
    candidate degree>> 1 = candidate quality>> "major" = and
    candidate root-dsemi>>
    1 mode (scale-semis) nth 1 - = and [
        "N" candidate quality>> candidate inversion>>
        (label-figured) append
    ] [
        mode candidate degree>> candidate root-dsemi>>
        candidate quality>> (accidental-prefix)
        candidate degree>> candidate quality>> (numeral)
        append
        candidate quality>> candidate inversion>>
        (quality-suffix) append
        candidate quality>> candidate inversion>>
        (label-figured) append
    ] if ;

! Japanese explanation of a match: quality, borrowing,
! residue (classified decorations named by kind and
! resolution ratio, the rest plain). final? marks the
! score's last sonority for the Picardy reading.
:: (candidate-message) ( mode candidate tonic decorations
                         final? -- string )
    candidate quality>> (templates) at third :> quality-ja
    mode candidate degree>> candidate root-dsemi>>
    candidate quality>> (borrowed?) :> borrowed?
    candidate degree>> 1 = candidate quality>> "major" = and
    candidate root-dsemi>>
    1 mode (scale-semis) nth 1 - = and :> neapolitan?
    mode (major-mode?) not candidate degree>> 0 = and
    candidate quality>> "major" = and :> picardy?
    candidate extra>> [| pc |
        decorations
        [ pitch>> tonic (pitch-pc) pc = ] any? not
    ] filter :> unexplained
    [ quality-ja %
      neapolitan? [ "（ナポリの六）" % ] when
      borrowed? neapolitan? not and picardy? not and
      [ "（平行調からの借用）" % ] when
      picardy? final? and
      [ "（ピカルディ終止の長三和音）" % ] when
      picardy? final? not and
      [ "（平行長調からの借用）" % ] when
      decorations empty? not [
          "、非和声音 " %
          decorations [ nonchord-tone-summary ] map
          "、" join %
      ] when
      unexplained empty? not [
          decorations empty? "、非和声音 " "、" ? %
          unexplained [ tonic (pc-pitch) ] map
          (pitch-names) %
      ] when
      candidate missing>> empty? not [
          "、欠落 " %
          candidate missing>> [ tonic (pc-pitch) ] map
          (pitch-names) %
      ] when
      candidate inversion>> not
      [ "、バスは非和声音（ペダル等）" % ] when
    ] "" make ;

PRIVATE>

<PRIVATE

! --- score walking (written order, as harmony) ---
! Segments come from music.notation.nonchord: ties
! merged, grace and cue notes silent, repeat sections
! body plus last alternative once. The same segments
! carry each voice's neighbours for decoration
! classification.

:: (boundaries) ( segments -- seq )
    segments [ onset>> ] map
    segments [ end>> ] map append
    sort (dedupe) ;

:: (active) ( segments onset -- seq )
    segments [| segment |
        segment onset>> onset <=
        onset segment end>> < and
    ] filter ;

! Key changes declared in any voice, bar (1-based) to
! key-signature; the first declaration at a bar wins
! (validate-score reports conflicts).
:: (declared-keys) ( score -- assoc )
    H{ } clone :> keys
    score score-voices [| voice |
        voice bars>> [| bar index |
            bar bar-key [
                index 1 + keys key? [
                    drop
                ] [ index 1 + keys set-at ] if
            ] when*
        ] each-index
    ] each keys ;

! The key in force at a bar: explicit segments and
! declared key changes both apply from their bar on,
! explicit winning at the same bar; before any of them,
! the initial key.
:: (key-at) ( initial declared explicit bar -- key )
    initial :> current!
    declared keys sort [| from-bar |
        from-bar bar <=
        [ from-bar declared at current! ] when
    ] each
    explicit keys sort [| from-bar |
        from-bar bar <=
        [ from-bar explicit at current! ] when
    ] each
    current ;

! One merged sonority before labelling; segments are
! the sounding nonchord-segments (empty for skeleton
! slices, which have no voices to decorate).
TUPLE: slice bar beat onset duration pitches fermata?
       segments ;

! Bar and beat of an onset read from a segment that
! may be held over a barline (ties merge segments).
:: (bar-beat-at) ( segment onset -- bar beat )
    segment time>> [ { 4 4 } ] unless* first2
    4 swap / * :> bar-beats
    segment beat>> onset segment onset>> - + :> offset
    segment bar>> offset bar-beats / floor >integer +
    offset bar-beats mod ;

:: (slice-at) ( segments boundaries onset -- slice/f )
    segments onset (active) :> active
    active empty? [ f ] [
        active [ pitch>> ] map :> pitches
        pitches [ dup step>> 7 floored-mod
                  swap semi>> 12 floored-mod 2array ]
        map (dedupe) length 2 < [ f ] [
            boundaries [ onset > ] filter infimum
            onset - :> duration
            active [ onset>> ] sort-by last :> reference
            reference onset (bar-beat-at)
            onset duration pitches
            active [ fermata?>> ] any? active slice boa
        ] if
    ] if ;

:: (slices) ( segments -- slices )
    segments (boundaries) :> boundaries
    boundaries but-last
    [| onset | segments boundaries onset (slice-at) ]
    map sift ;

! Merge consecutive slices in one bar with the same
! pitch-class set and bass pitch class.
:: (slice-signature) ( slice tonic -- signature )
    slice pitches>> [ tonic (pitch-pc) ] map (dedupe) sort
    slice pitches>> [ semi>> ] sort-by first
    tonic (pitch-pc) 2array ;

DEFER: (merge-slices)

:: (merge-slices) ( slices tonic -- merged )
    slices empty? [ { } ] [
        slices first :> head
        slices rest tonic (merge-slices) :> tail-slices
        tail-slices empty? [ head 1array ] [
            tail-slices first :> next
            head bar>> next bar>> =
            head tonic (slice-signature)
            next tonic (slice-signature) = and
            head onset>> head duration>> + next onset>> =
            and [
                head clone
                head duration>> next duration>> + >>duration
                head fermata?>> next fermata?>> or
                >>fermata?
                head segments>> next segments>> append
                (dedupe) >>segments
                tail-slices rest swap prefix
            ] [ tail-slices head prefix ] if
        ] if
    ] if ;

! Classified motions of a slice's sounding segments.
! A segment held over the slice onset is located at the
! slice (where it is heard as non-chord); one starting
! inside a merged slice keeps its own location.
:: (slice-tones) ( segments slice -- tones )
    slice segments>> [| segment |
        segment onset>> slice onset>> < [
            segments segment slice bar>> slice beat>>
            slice onset>>
            slice beat>> segment time>> accented-beat?
            segment-tone/at
        ] [ segments segment segment-tone ] if
    ] map sift ;

! The winner's classified residue: one tone per
! non-chord pitch class.
:: (decorations-of) ( candidate tones tonic -- tones' )
    candidate extra>> [| pc |
        tones [ pitch>> tonic (pitch-pc) pc = ] filter
        dup empty? [ drop f ] [ first ] if
    ] map sift ;

! Label one merged slice against a key.
:: (label-slice) ( segments slice key final? -- chord )
    key tonic>> :> tonic
    key mode>> :> mode
    slice pitches>> [ tonic (pitch-pc) ] map (dedupe)
    :> pcs
    slice pitches>> [ semi>> ] sort-by :> sorted
    sorted first :> bass
    sorted last :> soprano
    segments slice (slice-tones) :> tones
    mode pcs bass tonic (pitch-pc) tones tonic
    (best-candidate) :> candidate
    candidate [
        candidate matched>> length :> matched
        matched matched candidate extra>> length +
        candidate missing>> length + /
        :> confidence
        tonic step>> candidate degree>> +
        tonic semi>> candidate root-dsemi>> +
        1 pitch boa :> root
        slice bar>> slice beat>> slice onset>>
        slice duration>>
        mode candidate (candidate-label)
        candidate degree>> root candidate quality>>
        candidate inversion>>
        candidate quality>> candidate inversion>>
        (figured)
        bass soprano sorted
        candidate extra>> [ tonic (pc-pitch) ] map
        candidate missing>> [ tonic (pc-pitch) ] map
        confidence
        mode candidate degree>> candidate root-dsemi>>
        candidate quality>> (borrowed?)
        f key slice fermata?>>
        candidate tones tonic (decorations-of) :> decorations
        decorations
        mode candidate tonic decorations final?
        (candidate-message)
        roman-chord boa
    ] [
        slice bar>> slice beat>> slice onset>>
        slice duration>> "?" f f "unknown" f ""
        bass soprano sorted sorted { } 0 f f key
        slice fermata?>> { }
        "候補和音なし（判定保留）" roman-chord boa
    ] if ;

! --- secondary-dominant context pass ---

! The target numeral a secondary chord points at, from
! the next chord's degree and quality case.
:: (target-label) ( chord -- string )
    chord degree>> chord quality>> (numeral) ;

:: (applied-relation?) ( chord next -- ? )
    chord quality>>
    { "major" "dominant7" "augmented" "augmented7" }
    member? [
        chord degree>> next degree>> 4 + 7 mod =
        chord root>> semi>> next root>> semi>> -
        12 floored-mod 7 = and
    ] [
        chord quality>>
        { "diminished" "diminished7" "half-diminished" }
        member? [
            chord degree>> next degree>> 6 + 7 mod =
            chord root>> semi>> next root>> semi>> -
            12 floored-mod 11 = and
        ] [ f ] if
    ] if ;

! Chromatic in its key: not diatonic, not borrowed.
:: (chromatic?) ( chord -- ? )
    chord key>> mode>> :> mode
    chord root>> semi>> chord key>> tonic>> semi>> -
    :> root-dsemi
    mode chord degree>> root-dsemi chord quality>>
    (diatonic?) not
    mode chord degree>> root-dsemi chord quality>>
    (borrowed?) not and ;

:: (secondary-label) ( chord next -- label )
    chord quality>>
    { "diminished" "diminished7" "half-diminished" }
    member? [
        "vii" chord quality>> chord inversion>>
        (quality-suffix) append
        chord quality>> chord inversion>>
        (label-figured) append
    ] [
        "V" chord quality>> chord inversion>>
        (quality-suffix) append
        chord quality>> chord inversion>>
        (label-figured) append
    ] if
    "/" append next (target-label) append ;

:: (relabel-secondary) ( chord next -- chord' )
    next degree>> 0 = not
    chord degree>> next degree>> = not and
    chord (chromatic?) and
    chord next (applied-relation?) and [
        chord clone
        chord next (secondary-label) >>label
        next (target-label) >>secondary
        chord message>> "、二次属和音として次和音へ解決"
        append >>message
    ] [
        chord (chromatic?)
        chord quality>>
        { "major" "dominant7" "diminished"
          "diminished7" "half-diminished" } member? and
        chord degree>> 0 = not and [
            chord clone
            chord message>>
            "、半音的和音（解決先なし、二次属とは読まない）"
            append >>message
        ] [ chord ] if
    ] if ;

! Context smoothing: an incomplete slice whose pitch
! classes are a subset of a neighbouring chord's
! template (a rootless tonic slice A-C between F-major
! slices, read alone as iii) takes the neighbour's
! numeral, with the missing tones still named. Only
! slices with confidence below 1 move, and only to a
! neighbour at least as confident. Passes repeat to a
! fixpoint, each chord smoothing at most once: in the
! night piece three rootless A-C slices stand in a row,
! the outer two smooth to I against the tonic slices
! beside them, and only a second pass lets the middle
! one follow -- one pass left it labelled iii, and
! unmarked repetition oscillates, each smoothed slice
! being claimed back by its other neighbour.
:: (chord-pcs) ( chord -- pcs )
    chord pitches>>
    [ chord key>> tonic>> (pitch-pc) ] map (dedupe) ;

:: (chord-template-pcs) ( chord -- pcs )
    chord degree>>
    chord root>> semi>> chord key>> tonic>> semi>> -
    chord quality>> (template-pcs) ;

:: (subset-of-neighbour?) ( chord neighbour -- ? )
    neighbour degree>> chord degree>> = not
    neighbour quality>> chord quality>> = not or
    chord (chord-pcs)
    [ neighbour (chord-template-pcs) member? ] all? and
    neighbour confidence>> chord confidence>> >= and ;

:: (smooth-to) ( chord neighbour -- chord' )
    neighbour (chord-template-pcs) :> template
    template
    [ chord bass>> chord key>> tonic>> (pitch-pc) = ]
    find drop :> inversion
    template [ chord (chord-pcs) member? not ] filter
    :> missing-pcs
    neighbour degree>>
    neighbour root>> semi>> chord key>> tonic>> semi>> -
    neighbour quality>> 0 { } { } missing-pcs inversion
    candidate boa :> candidate
    chord (chord-pcs) length :> matched
    chord clone
    chord key>> mode>> candidate (candidate-label) >>label
    neighbour degree>> >>degree
    neighbour root>> >>root
    neighbour quality>> >>quality
    inversion >>inversion
    neighbour quality>> inversion (figured) >>figured
    { } >>non-chord
    missing-pcs [ chord key>> tonic>> (pc-pitch) ] map
    >>missing
    matched matched missing-pcs length + / >>confidence
    neighbour borrowed?>> >>borrowed?
    { } >>decorations
    neighbour quality>> (templates) at third
    "、文脈により前後和音の一部として読む" append
    missing-pcs empty? not [
        "、欠落 " append
        missing-pcs [ chord key>> tonic>> (pc-pitch) ]
        map (pitch-names) append
    ] when
    >>message ;

! One smoothing pass. marked holds the indices already
! smoothed in an earlier pass: a smoothed chord keeps
! its reading, because its confidence is still below 1
! and the other neighbour would happily claim it back
! next pass (the night piece oscillates I64/iii6
! without the mark). Newly smoothed indices are added.
:: (smooth-pass) ( chords marked -- chords' )
    chords [| chord index |
        chord confidence>> 1 < chord degree>> and
        index marked key? not and [
            index 0 > [ index 1 - chords nth ] [ f ] if
            :> prev
            index 1 + chords length <
            [ index 1 + chords nth ] [ f ] if :> next
            prev [ chord prev (subset-of-neighbour?) ]
            [ f ] if [
                t index marked set-at
                chord prev (smooth-to)
            ] [
                next [ chord next (subset-of-neighbour?) ]
                [ f ] if [
                    t index marked set-at
                    chord next (smooth-to)
                ] [ chord ] if
            ] if
        ] [ chord ] if
    ] map-index ;

! Smooth to a fixpoint: passes repeat while the marked
! set grows, at most one pass per chord.
DEFER: (smooth-chords/bounded)

:: (smooth-chords/bounded) ( chords marked passes
                             -- chords' )
    passes 0 <= [ chords ] [
        marked assoc-size :> before
        chords marked (smooth-pass) :> smoothed
        marked assoc-size before =
        [ smoothed ]
        [ smoothed marked passes 1 -
          (smooth-chords/bounded) ] if
    ] if ;

:: (smooth-chords) ( chords -- chords' )
    chords H{ } clone chords length
    (smooth-chords/bounded) ;

! --- special chords: augmented sixth, common tone ---

! Exact spelled degree-set patterns relative to the
! tonic, bass tone first: flat-6 { 5 8 }, tonic
! { 0 0 }, sharp-4 { 3 6 }, with 2 { 1 2 } (french)
! or flat-3 { 2 3 } (german; the common-tone
! augmented sixth is the german set decorating the
! tonic). The same relative pattern serves major and
! minor, flat-6 and flat-3 being diatonic in minor.
CONSTANT: (aug6-patterns)
    H{ { "italian-sixth" { { 5 8 } { 0 0 } { 3 6 } } }
       { "french-sixth"
         { { 5 8 } { 0 0 } { 1 2 } { 3 6 } } }
       { "german-sixth"
         { { 5 8 } { 0 0 } { 2 3 } { 3 6 } } }
       { "common-tone-augmented-sixth"
         { { 5 8 } { 0 0 } { 2 3 } { 3 6 } } } }

CONSTANT: (special-labels)
    H{ { "italian-sixth" "It+6" }
       { "french-sixth" "Fr+6" }
       { "german-sixth" "Ger+6" }
       { "common-tone-augmented-sixth" "CT+6" }
       { "common-tone-diminished7" "CT°7" } }

! Absolute spelled pitch classes of a chord, for
! finding its distinct neighbours across key changes.
:: (absolute-pcs) ( chord -- pcs )
    chord pitches>> [| pitch |
        pitch step>> 7 floored-mod
        pitch semi>> 12 floored-mod 2array
    ] map (dedupe) sort ;

! Index of the nearest chord in direction step whose
! pitch-class set differs from the reference chord's,
! or f: repeated statements of one harmony (slices
! across a barline, a held skeleton chord) are one
! neighbour, not a context change.
DEFER: (scan-neighbour)

:: (scan-neighbour) ( chords index step reference
                      -- index/f )
    index step + :> candidate
    candidate 0 >= candidate chords length < and [
        candidate chords nth (absolute-pcs)
        reference (absolute-pcs) = [
            chords candidate step reference
            (scan-neighbour)
        ] [ candidate ] if
    ] [ f ] if ;

:: (chord-at) ( chords index/f -- chord/f )
    index/f [ index/f chords nth ] [ f ] if ;

:: (same-chord?) ( a b -- ? )
    a degree>> b degree>> = a degree>> and
    a quality>> b quality>> = and
    a root>> step>> 7 floored-mod
    b root>> step>> 7 floored-mod = and
    a root>> semi>> 12 floored-mod
    b root>> semi>> 12 floored-mod = and ;

! A resolution target for an augmented sixth: dominant
! function in the key (V in any quality that states it,
! or vii diminished), whatever its inversion.
:: (dominant-target?) ( chord -- ? )
    chord degree>> 4 =
    chord quality>>
    { "major" "dominant7" "augmented" "augmented7"
      "sus4" } member? and
    chord degree>> 6 =
    chord quality>>
    { "diminished" "diminished7" "half-diminished" }
    member? and or ;

! Augmented-sixth context: the next distinct chord is
! dominant-function, or a cadential 6/4 (tonic second
! inversion) itself moving to a dominant. A plain I64
! that goes elsewhere is not cadential and does not
! license the reading.
:: (aug6-context?) ( next after -- ? )
    next [
        next (dominant-target?)
        next degree>> 0 = next inversion>> 2 = and
        next quality>> { "major" "minor" } member? and
        after [ after (dominant-target?) ] [ f ] if and
        or
    ] [ f ] if ;

:: (pattern-match?) ( chord pattern -- ? )
    chord (chord-pcs) sort pattern sort = ;

! The common-tone diminished pattern over a decorated
! chord: its root retained, flat-3, flat-5 and 6 above
! it (neighbour tones of its third and fifth).
:: (ct7-pattern) ( neighbour -- pcs )
    neighbour degree>>
    neighbour root>> semi>>
    neighbour key>> tonic>> semi>> -
    "common-tone-diminished7" (template-pcs) ;

! The augmented sixth flat-6 -> sharp-4 and the
! enharmonic minor seventh flat-6 -> flat-7 (the
! dominant-seventh reading of the same bass), as exact
! ratios under a tonic and tuning table. Equal
! temperament makes both 1000 cents; the tables
! separate them, which is the point of reporting both.
:: (aug6-ratio) ( tonic tuning -- ratio )
    tonic [ tuning [
        tonic step>> 2 - tonic semi>> 4 - spelled
        ratio>> :> bass
        tonic step>> 3 + tonic semi>> 6 + spelled
        ratio>> bass /
    ] with-tuning ] with-tonic ;

:: (enharmonic-seventh-ratio*) ( tonic tuning -- ratio )
    tonic [ tuning [
        tonic step>> 2 - tonic semi>> 4 - spelled
        ratio>> :> bass
        tonic step>> 4 + tonic semi>> 6 + spelled
        ratio>> bass /
    ] with-tuning ] with-tonic ;

:: (ratio-string) ( ratio -- string )
    ratio denominator 1 =
    [ ratio numerator number>string ]
    [ ratio numerator number>string "/" append
      ratio denominator number>string append ] if ;

:: (cents-string) ( ratio -- string )
    ratio ratio-cents round >integer number>string
    "セント" append ;

:: (aug6-cents-note) ( tonic -- string )
    current-tuning get :> tuning
    tonic tuning (aug6-ratio) :> aug6
    tonic tuning (enharmonic-seventh-ratio*) :> seventh
    [ "現在の調律表で増六度は比" % aug6 (ratio-string) %
      "・" % aug6 (cents-string) %
      "、異名同音の属七の短七度は比" %
      seventh (ratio-string) % "・" %
      seventh (cents-string) %
      "（平均律ではどちらも1000セント）" % ] "" make ;

:: (special-message) ( chord quality -- string )
    quality (templates) at third :> name
    chord key>> tonic>> :> tonic
    {
        { [ quality "common-tone-diminished7" = ]
          [ name
            "（前後同一和音の根音を共通音に残し、他声部が刺繍音的に往復する装飾）"
            append ] }
        { [ quality "common-tone-augmented-sixth" = ]
          [ name
            "（ドイツ増六と同じ音集合だが、前後同一の主和音を装飾する。"
            append tonic (aug6-cents-note) append "）"
            append ] }
        { [ quality "german-sixth" = ]
          [ name
            "（↓6と↑4が次和音の属和音へ外向きに解決する前属和音。Vへ直接つなぐと↓6–↓3の五度が平行しやすく、終止的6/4を挟むのが定石。"
            append tonic (aug6-cents-note) append "）"
            append ] }
        [ name
          "（↓6と↑4が次和音の属和音へ外向きに解決する前属和音。"
          append tonic (aug6-cents-note) append "）"
          append ]
    } cond ;

:: (relabel-special) ( chord quality degree root pattern
                       -- chord' )
    pattern [ chord bass>> chord key>> tonic>>
              (pitch-pc) = ] find drop :> inversion
    chord clone
    quality (special-labels) at >>label
    degree >>degree root >>root quality >>quality
    inversion >>inversion "" >>figured
    { } >>non-chord { } >>missing 1 >>confidence
    f >>borrowed? f >>secondary { } >>decorations
    chord quality (special-message) >>message ;

! Award a special label when pattern and context both
! hold, else f. Common-tone readings come first: the
! german set between two tonic chords decorates, it
! does not progress, and the diminished set between
! two statements of I or V is neighbour motion, not a
! vii of somewhere else.
:: (special-relabel) ( chord prev next after -- chord'/f )
    { 5 8 } chord key>> tonic>> (pc-pitch) :> flat-six
    prev next and [ prev next (same-chord?) ] [ f ] if
    :> same-neighbours?
    prev [ prev degree>> ] [ f ] if :> prev-degree
    next after (aug6-context?) :> resolves?
    chord "german-sixth" (aug6-patterns) at
    (pattern-match?) :> german?
    chord "french-sixth" (aug6-patterns) at
    (pattern-match?) :> french?
    chord "italian-sixth" (aug6-patterns) at
    (pattern-match?) :> italian?
    prev [ chord prev (ct7-pattern) (pattern-match?) ]
    [ f ] if :> ct7?
    {
        { [ same-neighbours? prev-degree 0 = and
            german? and ]
          [ chord "common-tone-augmented-sixth" 5 flat-six
            "common-tone-augmented-sixth" (aug6-patterns)
            at (relabel-special) ] }
        { [ same-neighbours?
            prev-degree { 0 4 } member? and ct7? and ]
          [ chord "common-tone-diminished7" prev-degree
            prev root>> prev (ct7-pattern)
            (relabel-special) ] }
        { [ resolves? german? and ]
          [ chord "german-sixth" 5 flat-six
            "german-sixth" (aug6-patterns) at
            (relabel-special) ] }
        { [ resolves? french? and ]
          [ chord "french-sixth" 5 flat-six
            "french-sixth" (aug6-patterns) at
            (relabel-special) ] }
        { [ resolves? italian? and ]
          [ chord "italian-sixth" 5 flat-six
            "italian-sixth" (aug6-patterns) at
            (relabel-special) ] }
        [ f ]
    } cond ;

! A special shape without its context keeps the
! ordinary numeral the candidate matching gave it, and
! the message says why: identity here is resolution
! and neighbours, not the pitch set alone. The CTdim7
! shape is checked over the tonic and dominant roots,
! the two chords it conventionally decorates.
:: (special-shape-note) ( chord -- chord'/f )
    chord "german-sixth" (aug6-patterns) at
    (pattern-match?)
    chord "french-sixth" (aug6-patterns) at
    (pattern-match?) or
    chord "italian-sixth" (aug6-patterns) at
    (pattern-match?) or :> aug6-shape?
    chord 0 0 "common-tone-diminished7" (template-pcs)
    (pattern-match?)
    chord 4 7 "common-tone-diminished7" (template-pcs)
    (pattern-match?) or :> ct7-shape?
    {
        { [ aug6-shape? ]
          [ chord clone chord message>>
            "、増六和音の形だが次が属和音（終止的6/4経由を含む）でなく前後同一の主和音の装飾でもないため、増六和音とは読まない"
            append >>message ] }
        { [ ct7-shape? ]
          [ chord clone chord message>>
            "、共通音減七の形だが前後が同一和音でないため、共通音和音とは読まない"
            append >>message ] }
        [ f ]
    } cond ;

! Context pass over the whole sequence, neighbours
! read from the original labelling: special chords
! first (pattern plus resolution or same neighbours),
! then the shape-without-context note, then secondary
! dominants against the next distinct chord.
:: (apply-context) ( chords -- chords' )
    chords [| chord index |
        chords index -1 chord (scan-neighbour)
        :> prev-index
        chords index 1 chord (scan-neighbour)
        :> next-index
        chords prev-index (chord-at) :> prev
        chords next-index (chord-at) :> next
        next-index [
            chords chords next-index 1 next
            (scan-neighbour) (chord-at)
        ] [ f ] if :> after
        chord prev next after (special-relabel) [
        ] [
            chord (special-shape-note) [
            ] [
                next [
                    chord label>> next label>> =
                    chord degree>> next degree>> = and
                    [ chord ]
                    [ chord next (relabel-secondary) ] if
                ] [ chord ] if
            ] if*
        ] if*
    ] map-index ;

! Distinct-label sequence: consecutive repeats of one
! label collapse (cadence and progression reading).
:: (distinct-chords) ( chords -- seq )
    chords { } [| kept chord |
        kept empty? [ t ]
        [ kept last label>> chord label>> = not ] if
        [ kept chord suffix ] [ kept ] if
    ] reduce ;

PRIVATE>

! roman-analysis/in-key: analyse against one explicit
! key throughout, ignoring score tonic and key changes.
:: roman-analysis/in-key ( score tonic mode -- chords )
    tonic mode key-signature boa :> key
    score score-nonchord-segments :> segments
    segments (slices) tonic (merge-slices) :> slices
    slices [| slice index |
        segments slice key index slices length 1 - =
        (label-slice)
    ] map-index (smooth-chords) (apply-context) ;

! roman-analysis/keys: analyse with explicit key
! segments, an assoc of 1-based bar to key-signature,
! over the score's declared key changes and initial key.
! The score's tuning-name, when it names a registered
! table, is the tuning the special-chord messages
! report their augmented-sixth ratio and cents under;
! otherwise the caller's current tuning context stands.
:: roman-analysis/keys ( score explicit -- chords )
    score tonic>> pitch?
    [ "roman-analysis needs a score tonic" throw ] unless
    score score-key :> initial
    score (declared-keys) :> declared
    score score-nonchord-segments :> segments
    segments (slices) score tonic>> (merge-slices) :> slices
    [ slices [| slice index |
          segments slice
          initial declared explicit slice bar>> (key-at)
          index slices length 1 - = (label-slice)
      ] map-index (smooth-chords) (apply-context) ]
    :> analyse
    score tuning-name>> tuning-names member? [
        score tuning-name>> tuning-by-name analyse
        with-tuning
    ] [ analyse call( -- chords ) ] if ;

! roman-analysis: the score tonic/mode, following
! declared key changes bar by bar.
: roman-analysis ( score -- chords )
    H{ } clone roman-analysis/keys ;

<PRIVATE

! --- bar-level harmonic rhythm ---

! Representative chords of one bar: groups by degree
! and quality totalling at least a beat (or the largest
! group when none does), each represented by its
! longest slice. This is the level progression strings
! and cadence detection read; passing slices below a
! beat do not state a harmony.
:: (bar-groups) ( chords bar -- groups )
    chords [ bar>> bar = ] filter :> in-bar
    in-bar empty? [ { } ] [
        in-bar [ dup degree>> swap quality>> 2array ]
        map (dedupe) [| group |
            in-bar [ dup degree>> group first =
                     swap quality>> group second = and ]
            filter :> members
            members [ duration>> ] map sum :> total
            members [ onset>> ] sort-by first clone
            members [ duration>> ] sort-by last label>>
            >>label total >>duration
            members [ fermata?>> ] any? >>fermata?
            total 2array
        ] map :> groups
        groups [ second 1 >= ] filter :> kept
        kept empty?
        [ groups [ second ] sort-by last 1array ]
        [ kept ] if
    ] if ;

:: (bar-chords) ( chords -- seq )
    chords empty? [ { } ] [
        chords [ bar>> ] map supremum <iota> [| index |
            chords index 1 + (bar-groups) [ first ] map
        ] map concat (distinct-chords)
    ] if ;

! --- cadences ---

:: (dominant-function?) ( chord -- ? )
    chord degree>> 4 =
    chord quality>>
    { "major" "dominant7" "augmented" "augmented7"
      "sus4" } member? and
    chord degree>> 6 =
    chord quality>>
    { "diminished" "diminished7" "half-diminished" }
    member? and or
    chord secondary>> not and ;

:: (tonic-function?) ( chord -- ? )
    chord degree>> 0 =
    chord quality>>
    { "major" "minor" "major7" "minor7" "minor-major7" }
    member? and ;

:: (cadence-kind) ( from to final? -- kind/f )
    from (dominant-function?) to (tonic-function?) and [
        from degree>> 4 = from inversion>> 0 = and
        to inversion>> 0 = and
        to soprano>> step>> 7 floored-mod
        to key>> tonic>> step>> 7 floored-mod = and
        to soprano>> semi>> 12 floored-mod
        to key>> tonic>> semi>> 12 floored-mod = and
        "perfect" "imperfect" ?
    ] [
        from (dominant-function?)
        to degree>> { 5 3 } member? and
        to quality>> { "minor" "major" } member? and
        to degree>> 5 = and
        from duration>> 2 >= from confidence>> 1 = or
        and [ "deceptive" ] [
            from degree>> 3 =
            from quality>> { "major" "minor" } member? and
            to (tonic-function?) and [ "plagal" ] [
                to degree>> 4 =
                to quality>>
                { "major" "dominant7" } member? and
                from degree>> 3 = and
                from quality>> "minor" = and
                from inversion>> 1 = and
                to key>> mode>> (major-mode?) not and
                final? and
                [ "phrygian-half" ] [
                    to degree>> 4 =
                    to quality>>
                    { "major" "dominant7" } member? and
                    from degree>> { 0 1 3 5 } member? and
                    final? and [ "half" ] [ f ] if
                ] if
            ] if
        ] if
    ] if ;

CONSTANT: (cadence-ja)
    H{ { "perfect" "完全終止" }
       { "imperfect" "不完全終止" }
       { "half" "半終止" }
       { "phrygian-half" "フリギア半終止" }
       { "deceptive" "偽終止" }
       { "plagal" "変格終止" } }

PRIVATE>

! roman-cadences: cadences in an analysis, at phrase
! boundaries only (target bar-initial or the final
! chord; half cadences need a final or fermata dominant,
! phrygian-half the iv6-V shape in minor). Kinds share
! form-plan's names where they overlap: perfect, half,
! deceptive, plagal, plus imperfect and phrygian-half.
:: roman-cadences ( chords -- cadences )
    chords (bar-chords) :> distinct
    distinct length 2 < [ { } ] [
        distinct but-last distinct rest zip
        [| pair index |
            pair first2 :> to :> from
            index distinct length 2 - = :> last?
            to beat>> 0 = last? or to fermata?>> or
            from fermata?>> not and [
                from to
                last? to fermata?>> or
                (cadence-kind) :> kind
                kind [
                    kind to bar>> to beat>>
                    from label>> to label>>
                    kind (cadence-ja) at
                    "：" append from label>> append
                    " → " append to label>> append
                    roman-cadence boa
                ] [ f ] if
            ] [ f ] if
        ] map-index sift
    ] if ;

! roman-labels: just the numerals, in order.
: roman-labels ( chords -- labels ) [ label>> ] map ;

<PRIVATE

:: (bar-labels) ( chords bar -- labels )
    chords bar (bar-groups) [ first label>> ] map ;

PRIVATE>

! roman>progression: one label group per bar, bars
! separated by " | ", consecutive repeats collapsed and
! sub-half-beat passing sonorities omitted unless they
! are the bar's only harmony. A bar with no analysed
! sonority (all rests, a single melodic line) is "—".
:: roman>progression ( chords -- string )
    chords empty? [ "" ] [
        chords [ bar>> ] map supremum <iota> [| index |
            chords index 1 + (bar-labels)
            dup empty? [ drop "—" ] [ " " join ] if
        ] map " | " join
    ] if ;

! roman-summary: Japanese lines, one per distinct chord
! with bar, beat, numeral, explanation and confidence,
! then the cadences.
:: roman-summary ( chords -- string )
    [ chords (distinct-chords) [| chord |
          "第" % chord bar>> number>string % "小節 拍" %
          chord beat>> >float number>string % ": " %
          chord label>> % "（" % chord message>> %
          "、確信度" %
          chord confidence>> >float 100 * round >integer
          number>string % "%）\n" %
      ] each
      chords roman-cadences [| cadence |
          "終止 第" % cadence bar>> number>string %
          "小節: " % cadence message>> % "\n" %
      ] each
    ] "" make ;

! harmony-roman-summary: the harmony-check verdict with
! the Roman reading beside it, for notebook prose.
:: harmony-roman-summary ( score -- string )
    score harmony-check harmony-verdict "\n" append
    score roman-analysis :> chords
    chords roman>progression append "\n" append
    chords roman-cadences
    [ message>> ] map "、" join append ;

! roman-key-name: Japanese key label, e.g. "F長調".
:: roman-key-name ( key -- string )
    key tonic>> (pitch-name) dup length 1 - head
    key mode>> (major-mode?) "長調" "短調" ? append ;

<PRIVATE

! --- progression parsing ---

TUPLE: spec degree root-dsemi quality inversion ;

:: (parse-number) ( string -- n )
    string "/" split dup length 2 = [
        first2 [ string>number ] bi@ /
    ] [ drop string string>number ] if
    dup [ "bad number in progression" throw ] unless ;

:: (flat-prefix?) ( token -- ? )
    token "b" head? [
        token length 1 > [
            token second { CHAR: I CHAR: V CHAR: i
                           CHAR: v CHAR: N } member?
        ] [ f ] if
    ] [ f ] if ;

:: (strip-accidental) ( token -- token' shift )
    {
        { [ token "♭♭" head? ] [ token 2 tail -2 ] }
        { [ token "♯♯" head? ] [ token 2 tail 2 ] }
        { [ token "♭" head? ] [ token 1 tail -1 ] }
        { [ token "♯" head? ] [ token 1 tail 1 ] }
        { [ token "#" head? ] [ token 1 tail 1 ] }
        { [ token (flat-prefix?) ]
          [ token 1 tail -1 ] }
        [ token 0 ]
    } cond ;

CONSTANT: (degree-of)
    H{ { "i" 0 } { "ii" 1 } { "iii" 2 } { "iv" 3 }
       { "v" 4 } { "vi" 5 } { "vii" 6 } }

! Split a token into its Roman numeral head and suffix.
:: (split-numeral) ( token -- numeral suffix )
    token [| ch |
        ch { CHAR: I CHAR: V CHAR: i CHAR: v } member? not
    ] find drop :> cut
    cut [ token cut head token cut tail ]
    [ token "" ] if ;

:: (suffix-quality) ( suffix upper? -- quality inversion )
    {
        { [ suffix "" = ]
          [ upper? "major" "minor" ? 0 ] }
        { [ suffix "6" = ]
          [ upper? "major" "minor" ? 1 ] }
        { [ suffix "64" = ]
          [ upper? "major" "minor" ? 2 ] }
        { [ suffix "°" = ] [ "diminished" 0 ] }
        { [ suffix "°6" = ] [ "diminished" 1 ] }
        { [ suffix "°64" = ] [ "diminished" 2 ] }
        { [ suffix "°7" = ] [ "diminished7" 0 ] }
        { [ suffix "°65" = ] [ "diminished7" 1 ] }
        { [ suffix "°43" = ] [ "diminished7" 2 ] }
        { [ suffix "°42" = ] [ "diminished7" 3 ] }
        { [ suffix "ø7" = suffix "ø" = or ]
          [ "half-diminished" 0 ] }
        { [ suffix "ø65" = ] [ "half-diminished" 1 ] }
        { [ suffix "ø43" = ] [ "half-diminished" 2 ] }
        { [ suffix "ø42" = ] [ "half-diminished" 3 ] }
        { [ suffix "+" = ] [ "augmented" 0 ] }
        { [ suffix "+6" = ] [ "augmented" 1 ] }
        { [ suffix "+64" = ] [ "augmented" 2 ] }
        { [ suffix "+7" = ] [ "augmented7" 0 ] }
        { [ suffix "+65" = ] [ "augmented7" 1 ] }
        { [ suffix "+43" = ] [ "augmented7" 2 ] }
        { [ suffix "+42" = ] [ "augmented7" 3 ] }
        { [ suffix { "M7" "maj7" "Δ7" } member? ]
          [ upper? "major7" "minor-major7" ? 0 ] }
        { [ suffix "M7(65)" = suffix "maj7(65)" = or ]
          [ upper? "major7" "minor-major7" ? 1 ] }
        { [ suffix "M7(43)" = ]
          [ upper? "major7" "minor-major7" ? 2 ] }
        { [ suffix "M7(42)" = ]
          [ upper? "major7" "minor-major7" ? 3 ] }
        { [ suffix "7" = ]
          [ upper? "dominant7" "minor7" ? 0 ] }
        { [ suffix "65" = ]
          [ upper? "dominant7" "minor7" ? 1 ] }
        { [ suffix "43" = ]
          [ upper? "dominant7" "minor7" ? 2 ] }
        { [ suffix "42" = suffix "2" = or ]
          [ upper? "dominant7" "minor7" ? 3 ] }
        { [ suffix "sus4" = ] [ "sus4" 0 ] }
        { [ suffix "sus4(6)" = ] [ "sus4" 1 ] }
        { [ suffix "sus2" = ] [ "sus2" 0 ] }
        { [ suffix "sus2(6)" = ] [ "sus2" 1 ] }
        [ suffix "unknown roman suffix: " prepend throw ]
    } cond ;

! Special-chord tokens: { degree root-dsemi quality }.
! The augmented sixths and CT+6 sit on flat-6 (degree
! 5, root-dsemi 8 in either mode); CTdim7 retains the
! tonic root, or the dominant root as CT°7/V in
! (parse-token). Reading them back needs their context
! (resolution, or same neighbours), as in analysis.
CONSTANT: (special-tokens)
    H{ { "It+6" { 5 8 "italian-sixth" } }
       { "Fr+6" { 5 8 "french-sixth" } }
       { "Ger+6" { 5 8 "german-sixth" } }
       { "CT+6" { 5 8 "common-tone-augmented-sixth" } }
       { "CT°7" { 0 0 "common-tone-diminished7" } }
       { "CTdim7" { 0 0 "common-tone-diminished7" } } }

:: (parse-base) ( token mode -- spec )
    token (special-tokens) at [
        first3 0 spec boa
    ] [
    token (strip-accidental) :> shift :> rest
    rest "N" head? [
        rest 1 tail :> suffix
        {
            { [ suffix "" = ] [ 0 ] }
            { [ suffix "6" = ] [ 1 ] }
            { [ suffix "64" = ] [ 2 ] }
            [ suffix "unknown Neapolitan suffix: "
              prepend throw ]
        } cond :> inversion
        1 1 mode (scale-semis) nth 1 - shift +
        "major" inversion spec boa
    ] [
        rest (split-numeral) :> suffix :> numeral
        numeral >lower (degree-of) at :> degree
        degree
        [ token "unknown roman numeral: " prepend throw ]
        unless
        numeral first CHAR: I = numeral first CHAR: V = or
        :> upper?
        suffix upper? (suffix-quality)
        :> inversion :> quality
        degree mode (scale-semis) nth shift + :> root-dsemi!
        mode (major-mode?) not degree 6 = and
        quality { "diminished" "diminished7" } member?
        and shift 0 = and [ 11 root-dsemi! ] when
        degree root-dsemi quality inversion spec boa
    ] if
    ] if* ;

:: (parse-token) ( token mode -- spec )
    { "CT°7/" "CTdim7/" } [ token swap head? ] any? [
        token "/" split second mode (parse-base) :> target
        target degree>> { 0 4 } member?
        [ "CT°7 target must be I or V: " token append
          throw ] unless
        target degree>> target root-dsemi>>
        "common-tone-diminished7" 0 spec boa
    ] [
    token "/" split dup length 2 = [
        first2 :> target-token :> applied-token
        target-token mode (parse-base) :> target
        applied-token mode (parse-base) :> applied
        applied degree>> 4 =
        applied quality>>
        { "major" "dominant7" "augmented" "augmented7" }
        member? and [
            target degree>> 4 + 7 mod
            target root-dsemi>> 7 + 12 floored-mod
            applied quality>> applied inversion>>
            spec boa
        ] [
            applied degree>> 6 =
            applied quality>>
            { "diminished" "diminished7"
              "half-diminished" } member? and [
                target degree>> 6 + 7 mod
                target root-dsemi>> 1 - 12 floored-mod
                applied quality>> applied inversion>>
                spec boa
            ] [
                token
                "secondary must be V/x or vii/x: "
                prepend throw
            ] if
        ] if
    ] [
        drop token mode (parse-base)
    ] if
    ] if ;

:: (root-pitch) ( spec tonic -- pitch )
    tonic [
        tonic step>> 7 - spec degree>> +
        tonic semi>> 12 - spec root-dsemi>> +
        spelled
    ] with-tonic ;

:: (spec-tones) ( spec tonic -- pitches )
    spec tonic (root-pitch) :> root
    tonic [
        spec quality>> (quality-offsets) [| offset |
            root step>> offset first +
            root semi>> offset second + spelled
        ] map
    ] with-tonic ;

:: (spec>chord) ( spec tonic beats -- chord )
    spec inversion>> 0 > spec quality>> "augmented7" =
    or [
        spec tonic (spec-tones) :> tones
        tones spec inversion>> tail
        tones spec inversion>> head
        [| pitch |
            tonic [
                pitch step>> 7 + pitch semi>> 12 + spelled
            ] with-tonic
        ] map append beats explicit-chord
    ] [
        spec tonic (root-pitch) spec quality>>
        <harmony-chord> beats chord-beats
    ] if ;

PRIVATE>

! roman>skeleton/beats: parse a progression string into
! an accompaniment skeleton in the given key. Tokens
! are numerals with case quality (I ii iii IV V vi
! vii°), figured bass (6, 64, 65, 43, 42), seventh
! suffixes (7, M7, ø7, °7), augmented +, sus4/sus2,
! accidental prefixes (♭VI, iv, N6 for the Neapolitan),
! secondary dominants (V/V, V7/ii, vii°/V) and the
! special chords It+6, Fr+6, Ger+6, CT+6, CT°7
! (CTdim7 in ASCII, CT°7/V over the dominant). The
! special tokens become accompaniment qualities
! italian-sixth, french-sixth, german-sixth,
! common-tone-augmented-sixth and
! common-tone-diminished7 on their bass tone. A token
! may carry its length as ":beats" (I:2 V:2, fractions
! allowed); other tokens take the given default beats.
! "|" barlines in the string are ignored.
:: roman>skeleton/beats ( string tonic mode beats
                          -- skeleton )
    string split-words harvest
    [ "|" = not ] filter [| token |
        token ":" split dup length 2 = [
            first2 (parse-number) :> token-beats :> numeral
            numeral mode (parse-token) tonic token-beats
            (spec>chord)
        ] [
            drop token mode (parse-token) tonic beats
            (spec>chord)
        ] if
    ] map ;

: roman>skeleton ( string tonic mode -- skeleton )
    4 roman>skeleton/beats ;

! skeleton>roman-labels: read an accompaniment skeleton
! back as numerals in the given key, with the same
! candidate matching and context pass (secondary
! dominants, augmented-sixth and common-tone chords)
! as a score analysis, so analyze(parse(x)) = x also
! for "N6 Ger+6 I64 V I" and "I CT°7 I" -- the special
! labels need their context in the progression, as in
! a score. The bass is the chord root, or the first
! explicit pitch of an inverted explicit chord.
:: skeleton>roman-labels ( skeleton tonic mode -- labels )
    tonic mode key-signature boa :> key
    0 :> onset!
    skeleton [| chord index |
        chord quality>> "explicit" =
        [ chord pitches>> ]
        [ tonic [ chord chord-tones ] with-tonic ] if
        :> pitches
        index 1 + 0 onset chord beats>> pitches f { }
        slice boa
        onset chord beats>> + onset!
    ] map-index :> slices
    slices [| slice index |
        { } slice key index slices length 1 - =
        (label-slice)
    ] map-index (apply-context) roman-labels ;

! augmented-sixth-ratio: the augmented sixth flat-6 ->
! sharp-4 of the key, as an exact ratio under the given
! tonic and tuning table (225/128, 977 cents, triadic;
! 7/4, 969 cents, septimal). enharmonic-seventh-ratio
! is the minor seventh flat-6 -> flat-7, the dominant-
! seventh reading of the same bass (16/9, 996 cents,
! triadic; 25/14, 1004 cents, septimal). Equal
! temperament identifies the two at 1000 cents; in
! just intonation Ger+6 and the enharmonic V7 are
! different chords by the quotient of these ratios,
! and which one sounds is decided by spelling and
! resolution. Cents via ratio-cents.
:: augmented-sixth-ratio ( tonic tuning -- ratio )
    tonic tuning (aug6-ratio) ;

:: enharmonic-seventh-ratio ( tonic tuning -- ratio )
    tonic tuning (enharmonic-seventh-ratio*) ;
