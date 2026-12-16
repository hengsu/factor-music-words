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
! pitch-class set: non-chord tones cost most, a missing
! fifth least, a missing third or seventh in between,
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
! the message says so. Cadences are read at phrase
! boundaries only: a transition into a bar-initial chord
! or the final chord. A half cadence additionally needs
! the dominant to be final or fermata-marked, because
! I-V inside a phrase is not a cadence; the Phrygian
! half (iv6-V in minor) is named separately.
!
! The input side parses a progression string ("I V vi
! IV", "ii7 V7 I", "N6 V i", "V/V V I", beats as
! "I:2 V:2") into an accompaniment harmonic skeleton,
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
       music.notation.tuning sequences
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
! against, message a Japanese explanation.
TUPLE: roman-chord bar beat onset duration label degree
       root quality inversion figured bass soprano pitches
       non-chord missing confidence borrowed? secondary
       key fermata? message ;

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
    }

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

! Score one candidate against the sonority pitch
! classes; f when the root is absent or fewer than two
! chord tones sound (a rootless seventh is the
! diminished chord on its third, and matches there).
:: (score-candidate) ( mode pcs bass-pc degree root-dsemi
                       quality -- candidate/f )
    degree root-dsemi quality (template-pcs) :> template
    template [ pcs member? ] filter :> matched
    pcs [ template member? not ] filter :> extra
    template [ pcs member? not ] filter :> missing
    degree root-dsemi 12 floored-mod 2array pcs member?
    matched length 2 >= and [
        template [ bass-pc = ] find drop :> inversion
        extra length 4 *
        quality missing degree root-dsemi (missing-cost) +
        mode degree root-dsemi quality (prior) +
        inversion f = [ 3/2 ] [ inversion ] if +
        :> penalty
        degree root-dsemi quality penalty matched extra
        missing inversion candidate boa
    ] [ f ] if ;

:: (candidates) ( mode pcs bass-pc -- seq )
    7 <iota> [| degree |
        { -1 0 1 } [| shift |
            degree mode (scale-semis) nth shift +
            :> root-dsemi
            (templates) keys [| quality |
                mode pcs bass-pc degree root-dsemi quality
                (score-candidate)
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

:: (best-candidate) ( mode pcs bass-pc -- candidate/f )
    mode pcs bass-pc (candidates)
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
! residue. final? marks the score's last sonority for
! the Picardy reading.
:: (candidate-message) ( mode candidate tonic final?
                         -- string )
    candidate quality>> (templates) at third :> quality-ja
    mode candidate degree>> candidate root-dsemi>>
    candidate quality>> (borrowed?) :> borrowed?
    candidate degree>> 1 = candidate quality>> "major" = and
    candidate root-dsemi>>
    1 mode (scale-semis) nth 1 - = and :> neapolitan?
    mode (major-mode?) not candidate degree>> 0 = and
    candidate quality>> "major" = and :> picardy?
    [ quality-ja %
      neapolitan? [ "（ナポリの六）" % ] when
      borrowed? neapolitan? not and
      [ "（平行調からの借用）" % ] when
      picardy? final? and
      [ "（ピカルディ終止の長三和音）" % ] when
      picardy? final? not and
      [ "（平行長調からの借用）" % ] when
      candidate extra>> empty? not [
          "、非和声音 " %
          candidate extra>> [ tonic (pc-pitch) ] map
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

TUPLE: segment onset end pitch bar beat fermata? ;

TUPLE: walk onset segments ;

: (beats) ( event mult -- beats )
    [ duration>> 4 * ] dip * ;

DEFER: (walk-events)

:: (walk-event) ( walk event mult bar bar-start -- )
    {
        { [ event grace-event? ] [ ] }
        { [ event cue-event? ]
          [ walk dup onset>> event mult (beats) + >>onset
            drop ] }
        { [ event note-event? ]
          [ walk onset>> walk onset>> event mult (beats) +
            event pitch>> bar walk onset>> bar-start -
            event marks>> "fermata" has-mark?
            segment boa walk segments>> push
            walk dup onset>> event mult (beats) + >>onset
            drop ] }
        { [ event chord-event? ]
          [ event heads>> [| head |
                walk onset>> walk onset>> event mult (beats) +
                head pitch>> bar walk onset>> bar-start -
                event marks>> "fermata" has-mark?
                head marks>> "fermata" has-mark? or
                segment boa walk segments>> push
            ] each
            walk dup onset>> event mult (beats) + >>onset
            drop ] }
        { [ event rest-event? ]
          [ walk dup onset>> event mult (beats) + >>onset
            drop ] }
        { [ event tuplet-group? ]
          [ walk event events>> mult event scale>> *
            bar bar-start (walk-events) ] }
        { [ event repeat-section? ]
          [ walk event body>>
            event alternatives>> dup empty?
            [ drop { } ] [ last ] if append
            mult bar bar-start (walk-events) ] }
        [ ]
    } cond ;

:: (walk-events) ( walk events mult bar bar-start -- )
    events [| event |
        walk event mult bar bar-start (walk-event)
    ] each ;

:: (voice-segments) ( voice -- segments )
    0 V{ } clone walk boa :> walk
    voice bars>> [| bar index |
        walk bar events>> 1 index 1 + walk onset>>
        (walk-events)
    ] each-index
    walk segments>> >array ;

: (score-segments) ( score -- segments )
    score-voices [ (voice-segments) ] map concat ;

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

! One merged sonority before labelling.
TUPLE: slice bar beat onset duration pitches fermata? ;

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
            reference bar>>
            reference beat>> onset reference onset>> - +
            onset duration pitches
            active [ fermata?>> ] any? slice boa
        ] if
    ] if ;

:: (slices) ( score -- slices )
    score (score-segments) :> segments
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
                tail-slices rest swap prefix
            ] [ tail-slices head prefix ] if
        ] if
    ] if ;

! Label one merged slice against a key.
:: (label-slice) ( slice key final? -- chord )
    key tonic>> :> tonic
    key mode>> :> mode
    slice pitches>> [ tonic (pitch-pc) ] map (dedupe)
    :> pcs
    slice pitches>> [ semi>> ] sort-by :> sorted
    sorted first :> bass
    sorted last :> soprano
    mode pcs bass tonic (pitch-pc) (best-candidate)
    :> candidate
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
        mode candidate tonic final? (candidate-message)
        roman-chord boa
    ] [
        slice bar>> slice beat>> slice onset>>
        slice duration>> "?" f f "unknown" f ""
        bass soprano sorted sorted { } 0 f f key
        slice fermata?>>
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
! numeral, with the residue still named. Only slices
! with confidence below 1 move, and only to a neighbour
! at least as confident.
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
    neighbour (chord-template-pcs)
    [ chord bass>> chord key>> tonic>> (pitch-pc) = ]
    find drop :> inversion
    neighbour degree>>
    neighbour root>> semi>> chord key>> tonic>> semi>> -
    neighbour quality>> 0 { } { } { } inversion
    candidate boa :> candidate
    chord clone
    chord key>> mode>> candidate (candidate-label) >>label
    neighbour degree>> >>degree
    neighbour root>> >>root
    neighbour quality>> >>quality
    inversion >>inversion
    neighbour quality>> inversion (figured) >>figured
    neighbour borrowed?>> >>borrowed?
    neighbour quality>> (templates) at third
    "、文脈により前後和音の一部として読む" append
    >>message ;

:: (smooth-chords) ( chords -- chords' )
    chords [| chord index |
        chord confidence>> 1 < chord degree>> and [
            index 0 > [ index 1 - chords nth ] [ f ] if
            :> prev
            index 1 + chords length <
            [ index 1 + chords nth ] [ f ] if :> next
            prev [ chord prev (subset-of-neighbour?) ]
            [ f ] if [
                chord prev (smooth-to)
            ] [
                next [ chord next (subset-of-neighbour?) ]
                [ f ] if
                [ chord next (smooth-to) ] [ chord ] if
            ] if
        ] [ chord ] if
    ] map-index ;

DEFER: (apply-context)

:: (apply-context) ( chords -- chords' )
    chords empty? [ { } ] [
        chords rest (apply-context) :> tail-chords
        tail-chords empty? [ chords first 1array ] [
            tail-chords first :> next
            chords first label>> next label>> =
            chords first degree>> next degree>> = and [
                tail-chords chords first prefix
            ] [
                tail-chords chords first next
                (relabel-secondary)
                prefix
            ] if
        ] if
    ] if ;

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
    score (slices) tonic (merge-slices) :> slices
    slices [| slice index |
        slice key index slices length 1 - = (label-slice)
    ] map-index (smooth-chords) (apply-context) ;

! roman-analysis/keys: analyse with explicit key
! segments, an assoc of 1-based bar to key-signature,
! over the score's declared key changes and initial key.
:: roman-analysis/keys ( score explicit -- chords )
    score tonic>> pitch?
    [ "roman-analysis needs a score tonic" throw ] unless
    score score-key :> initial
    score (declared-keys) :> declared
    score (slices) score tonic>> (merge-slices) :> slices
    slices [| slice index |
        slice
        initial declared explicit slice bar>> (key-at)
        index slices length 1 - = (label-slice)
    ] map-index (smooth-chords) (apply-context) ;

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

:: (parse-base) ( token mode -- spec )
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
    ] if ;

:: (parse-token) ( token mode -- spec )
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
! accidental prefixes (♭VI, iv, N6 for the Neapolitan)
! and secondary dominants (V/V, V7/ii, vii°/V). A token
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
! candidate matching and secondary context pass as a
! score analysis. The bass is the chord root, or the
! first explicit pitch of an inverted explicit chord.
:: skeleton>roman-labels ( skeleton tonic mode -- labels )
    tonic mode key-signature boa :> key
    0 :> onset!
    skeleton [| chord index |
        chord quality>> "explicit" =
        [ chord pitches>> ]
        [ tonic [ chord chord-tones ] with-tonic ] if
        :> pitches
        index 1 + 0 onset chord beats>> pitches f
        slice boa
        onset chord beats>> + onset!
    ] map-index :> slices
    slices [| slice index |
        slice key index slices length 1 - = (label-slice)
    ] map-index (apply-context) roman-labels ;
