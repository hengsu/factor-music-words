! Factor Music Words -- harmony / just-intonation checking.
!
! The question this vocabulary answers: written as it is,
! does this score break the voice-leading conventions of
! four-part style, and where does its comma placement keep
! a chord from closing justly? harmony-check returns a
! deterministic sequence of harmony-finding tuples
! { kind severity bar beat voices pitches message
! fusion }: bar is the 1-based bar-container number, beat
! the offset in quarter-note beats inside that bar,
! voices the 0-based score-voices indices involved,
! pitches the written pitches at fault, severity "error",
! "warning" or "info", and fusion the ratio-derived
! fusion strength of the interval at fault where that is
! the ground of the rule (parallels and direct perfects;
! f elsewhere). Severity there is re-derived, not read
! from the fixed table: a spelled perfect fifth whose
! written ratio is a comma-off wolf fifth fuses weakly
! and grades warning, not error, and a septimal
! fifth-like interval weaker still -- the prohibition
! tracks the fusion of the just interval, so in this
! ratio model its strength is a function of the
! numerator and denominator, after Open Music Theory v2
! part-writing (doubling, tendency tones) read through
! just intonation.
!
! Style dependence is explicit: the rules are the
! common-practice four-part conventions (parallel and
! direct perfect intervals, crossing, overlap, spacing,
! leading-tone and chordal-seventh resolution, augmented
! melodic intervals). A piano texture, a string quartet
! with double stops, or a deliberately non-functional
! piece will collect findings that are not faults; the
! severity grades and the counts are the usable output,
! not a verdict. Voices are read in score-voices order,
! assumed high to low for crossing/spacing/overlap, in
! written order: repeat sections contribute body plus
! last alternative once, jumps are not expanded, so a
! parallel across a repeat boundary is missed. Grace and
! cue notes do not sound and are skipped; ties merge.
! Parallel perfect intervals require both voices to move
! in similar motion into the same perfect class; contrary
! motion into a perfect interval is not flagged. One
! parallel fifth is named in its harmonic context: a
! german augmented sixth (flat-6/1/flat-3/sharp-4 over
! the score tonic) moving straight to V parallels its
! flat-6/flat-3 fifth into 5/2, and the finding says so
! and points at the cadential-6/4 remedy (the roman
! vocabulary's Ger+6 I64 V), instead of leaving a bare
! parallel-fifth to be puzzled over. Direct
! (hidden) perfect intervals are checked in the outer
! voices only, similar motion with an upper-voice leap
! larger than a whole step. The leading tone is checked
! only over a dominant bass, and a chordal seventh only
! as a seventh above the bass (root position): both
! restrictions keep relative-major tonic contexts and
! inversions from flooding the report. Non-chord-tone
! findings (music.notation.nonchord motion classes) are
! likewise narrow, because a 4th above the bass is as
! often a second-inversion chord tone as a suspension:
! an unresolved suspension is a prepared pitch held or
! rearticulated into an accented 4th or 9th above the
! bass (the 7-6 figure is the chordal-seventh check's)
! at an actual harmony change (the pitch-class set
! changes, so bass arpeggiation inside one chord does
! not count), over a bass established as a chord root
! by its third and fifth sounding in the slice (a
! second-inversion chord tone over the fifth of its
! chord fails this), that does not leave by step; an
! unresolved appoggiatura is the highest sounding
! pitch leaping into an accented 2nd, 4th, 7th or 9th
! above such a bass and not resolving by step against
! the leap. A
! phrase-final appoggiatura with no departure is not
! flagged. On the validation pieces (BWV 244, the
! night piece, Heidenroeslein) these conditions report
! nothing: every accented 4th there is a chord tone of
! a second inversion or an arpeggiated bass.
!
! Doubling and the tendency-tone catalog are the static
! half of the same conventions. tendency-tone-catalog
! names every tendency tone (leading and applied leading
! tones, chordal seventh and ninth, the augmented-sixth
! flat-6 and sharp-4, the Neapolitan flat-2, borrowed
! flat-6/flat-3/flat-7, raised 4 and 6, diminished and
! augmented fifths, suspensions, subtonic, Picardy
! third) with its resolution expectation, the ratio of
! the resolving step, and whether it may be doubled
! ("never", "avoid", "free"); tendency-strength derives
! the pull from that ratio's fusion. The doubling check
! itself is gated to exactly four voices sounding one
! pitch each on a beat, in a slice whose spelled pitch
! classes exactly match a triad, seventh or special
! (augmented-sixth, Neapolitan) template, complete or
! with the fifth or third omitted: piano textures,
! orchestral doubling and non-chord slices get no
! verdict, which is what keeps the validation pieces'
! counts honest. doubling-assessments reports every such
! chord (doubled tone, its role, completeness, verdict
! preferred/acceptable/avoid/never/incomplete);
! findings are raised only for never/avoid doublings and
! a missing third. The bass-doubling principle is
! inversion-aware: root in root position, bass in second
! inversion and in N6 (the flat-2 never, flat-6 avoid),
! tonic in It+6, third of a diminished triad; a major
! third doubled is info, a minor third acceptable, the
! fifth acceptable, root-doubled fifth-omitted seventh
! the standard incomplete chord. v7-resolutions
! classifies each V7-I in that gated texture as the
! standard, incomplete-V7 or leading-tone-drop solution
! (or other), and an augmented-sixth flat-6/sharp-4 that
! does not open to 5 is an unresolved-tendency finding.
! The JI side
! reports sonorities that would close exactly if one
! pitch moved by a syntonic comma, naming the pitch and
! the comma-up/comma-down (or anchored retune) remedy;
! harmony-tuning-summary is the per-table comparison.
USING: accessors arrays assocs combinators formatting
       hashtables kernel locals make math math.functions
       math.parser music.notation.analysis
       music.notation.model music.notation.nonchord
       music.notation.tuning sequences
       sequences.generalizations sorting strings vectors ;
IN: music.notation.harmony

TUPLE: harmony-finding kind severity bar beat voices
       pitches message fusion ;

! Every finding kind and its base severity, named here so
! the checkers below and the Space sync dump
! (tools/sync-space-data.py) read one definition. The
! parallel/direct grades are re-derived from the written
! ratio's fusion strength (see the header), so the table
! value is the grade at full just fusion.
CONSTANT: harmony-finding-severities
    H{ { "parallel-fifth" "error" }
       { "parallel-octave" "error" }
       { "direct-fifth" "warning" }
       { "direct-octave" "warning" }
       { "voice-crossing" "warning" }
       { "spacing-gap" "info" }
       { "voice-overlap" "warning" }
       { "unresolved-leading-tone" "warning" }
       { "unresolved-seventh" "warning" }
       { "unresolved-suspension" "warning" }
       { "unresolved-appoggiatura" "warning" }
       { "unresolved-tendency" "warning" }
       { "doubled-leading-tone" "warning" }
       { "doubled-tendency" "warning" }
       { "doubled-third" "info" }
       { "incomplete-chord" "info" }
       { "augmented-melodic" "warning" }
       { "comma-placement" "info" } }

! One tendency tone: kind its catalog name, degree the
! scale degree or chord role it sits on, resolution the
! expected motion, ratio the resolving step as a ratio
! over 1 (16/15 a just semitone, 9/8 a whole step, 1/1
! no pull), doubling "never", "avoid" or "free".
TUPLE: tendency-tone kind degree resolution ratio
       doubling ;

CONSTANT: (tendency-catalog)
    { { "leading-tone" "^7" "^1, up semitone"
        16/15 "never" }
      { "applied-leading-tone"
        "raised tone, third of V/x"
        "target root, up semitone" 16/15 "never" }
      { "chordal-seventh" "7th above chord root"
        "down step to the next chord's third"
        9/8 "never" }
      { "chordal-ninth" "9th above chord root"
        "down step to the root or octave" 9/8 "avoid" }
      { "augmented-sixth-flat6" "flat-6"
        "^5, down semitone (outward)" 16/15 "never" }
      { "augmented-sixth-sharp4" "sharp-4"
        "^5, up semitone (outward)" 16/15 "never" }
      { "neapolitan-flat2" "flat-2"
        "^1 down semitone, or the leading tone to V"
        16/15 "never" }
      { "borrowed-flat6" "flat-6 in major"
        "^5 down semitone (root of flat-VI may double)"
        16/15 "avoid" }
      { "borrowed-flat3" "flat-3 in major"
        "^2 down step, held through a cadential 6/4"
        9/8 "avoid" }
      { "borrowed-flat7" "flat-7 in major"
        "^6 down step, weakly (root of flat-VII may double)"
        9/8 "avoid" }
      { "raised-fourth" "sharp-4"
        "^5, up semitone" 16/15 "never" }
      { "diminished-fifth" "flat-5 above chord root"
        "inward, down step" 9/8 "never" }
      { "augmented-fifth" "sharp-5 above chord root"
        "up semitone to the next chord's third"
        16/15 "never" }
      { "suspension-fourth" "4 above the bass"
        "3 above the bass, down step" 16/15 "avoid" }
      { "suspension-ninth" "9 above the bass"
        "8 above the bass, down step" 9/8 "avoid" }
      { "minor-raised-sixth" "raised ^6 in minor"
        "^7, up step" 9/8 "avoid" }
      { "minor-subtonic" "flat-7 in minor"
        "^1, up whole step, weakly" 9/8 "free" }
      { "picardy-third" "raised ^3 in minor"
        "final tonic colour, no resolution" 1 "avoid" } }

! tendency-tone-catalog: every tendency tone with its
! resolution expectation and doubling rule.
: tendency-tone-catalog ( -- tones )
    (tendency-catalog) [| entry |
        0 entry nth 1 entry nth 2 entry nth
        3 entry nth 4 entry nth tendency-tone boa
    ] map ;

! tendency-tone-named: one catalog entry by kind, or f.
:: tendency-tone-named ( kind -- tone/f )
    tendency-tone-catalog [ kind>> kind = ] find nip ;

! One gated four-voice chord's doubling verdict (see the
! header): root and doubled are written pitches (doubled
! f when nothing doubles), quality the template name,
! completeness "complete", "incomplete-fifth-omitted" or
! "incomplete-third-omitted", role the doubled tone's
! chord role, verdict "preferred", "acceptable",
! "avoid", "never" or "incomplete", kind the finding
! kind it raises or f, message one line.
TUPLE: doubling-assessment bar beat root quality
       completeness doubled role verdict kind message ;

! One V7-I resolution in the gated texture: solution
! "standard" (complete V7, tonic fifth omitted, root
! tripled), "incomplete-v7" (V7 fifth omitted and root
! doubled, complete tonic), "leading-tone-drop"
! (complete V7, leading tone falls to ^5, complete
! tonic) or "other".
TUPLE: v7-resolution bar beat solution message ;

<PRIVATE

:: (severity-of) ( kind -- severity )
    kind harmony-finding-severities at
    dup [ "unknown harmony finding kind" throw ] unless ;

! One sounding written pitch: onset/end in beats from the
! score start, ratio the concert ratio (transposition
! applied), bar 1-based, beat inside the bar, voice the
! score-voices index.
TUPLE: segment onset end pitch ratio bar beat voice ;

TUPLE: walk onset segments pending voice factor ;

:: <walk> ( voice factor -- walk )
    0 V{ } clone H{ } clone voice factor walk boa ;

: (beats) ( event mult -- beats )
    [ duration>> 4 * ] dip * ;

! Record one pitch, merging a tie continuation into the
! pending segment of the same spelling.
:: (sound) ( walk pitch ratio beats tied? bar beat -- )
    pitch step>> pitch semi>> 2array :> key
    key walk pending>> at [
        :> index
        index walk segments>> nth :> segment
        walk onset>> beats + segment end<<
        key walk pending>> delete-at
        tied? [ index key walk pending>> set-at ] when
    ] [
        walk onset>> walk onset>> beats + pitch ratio
        bar beat walk voice>> segment boa
        walk segments>> push
        tied? [
            walk segments>> length 1 - key
            walk pending>> set-at
        ] when
    ] if* ;

DEFER: (walk-events)

:: (walk-event) ( walk event mult bar bar-start -- )
    {
        { [ event grace-event? ] [ ] }
        { [ event cue-event? ]
          [ walk dup onset>> event mult (beats) + >>onset
            drop ] }
        { [ event note-event? ]
          [ walk event pitch>>
            event pitch>> ratio>> walk factor>> *
            event mult (beats)
            event marks>> "tie" has-mark?
            bar walk onset>> bar-start -
            (sound)
            walk dup onset>> event mult (beats) + >>onset
            drop ] }
        { [ event chord-event? ]
          [ event heads>> [ note-head? ] filter [| head |
                walk head pitch>>
                head pitch>> ratio>> walk factor>> *
                event mult (beats)
                head marks>> "tie" has-mark?
                event marks>> "tie" has-mark? or
                bar walk onset>> bar-start -
                (sound)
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

:: (voice-segments) ( voice index factor -- segments )
    index factor <walk> :> walk
    voice bars>> [| bar index |
        walk bar events>> 1 index 1 + walk onset>>
        (walk-events)
    ] each-index
    walk segments>> >array ;

! { { voice-index segments } ... } for the whole score,
! transposition factors applied to ratios only: spelling
! and interval classes stay written, as voice leading is
! read from the page.
:: (score-segments) ( score -- pairs )
    score score-voice-transpositions [| pair index |
        pair first index
        pair second [ ratio>> ] [ 1 ] if*
        (voice-segments) index swap 2array
    ] map-index ;

: (all-segments) ( pairs -- segments )
    [ second ] map concat ;

! --- pitch names and interval classes ---

CONSTANT: letter-names { "C" "D" "E" "F" "G" "A" "B" }
CONSTANT: letter-semis { 0 2 4 5 7 9 11 }

:: (pitch-name) ( pitch -- string )
    pitch step>> 7 floored-mod :> letter
    pitch step>> 7 /i :> octave
    pitch semi>> letter letter-semis nth -
    octave 4 - 12 * - :> alter
    [ letter letter-names nth %
      alter 0 > [ alter <iota> [ drop "#" % ] each ] when
      alter 0 < [ alter neg <iota> [ drop "b" % ] each ] when
      octave number>string % ] "" make ;

: (pitch-names) ( pitches -- string )
    [ (pitch-name) ] map " " join ;

! Perfect class of the interval between two pitches:
! "fifth", "octave" (unison included) or f. Spelling
! counts: an augmented fourth is not a fifth.
:: (perfect-class) ( p q -- class/f )
    q semi>> p semi>> - abs :> dsemi
    q step>> p step>> - abs :> dstep
    {
        { [ dsemi 12 mod 7 = dstep 7 mod 4 = and ]
          [ "fifth" ] }
        { [ dsemi 12 mod 0 = dstep 7 mod 0 = and ]
          [ "octave" ] }
        [ f ]
    } cond ;

: (sign) ( n -- -1/0/1 )
    dup 0 > [ drop 1 ] [ 0 < -1 0 ? ] if ;

:: (motion) ( p p' -- sign )
    p' semi>> p semi>> - (sign) ;

DEFER: (octave-reduce)

! Fusion strength of an interval ratio, re-derived from
! the ratio itself: 1 / (1 + Tenney height), the height
! log2(numerator * denominator) of the octave-reduced
! ratio. Octave 1, fifth 3/2 about 0.279, fourth 4/3
! 0.218, major third 5/4 0.188, septimal seventh 7/4
! 0.172, a comma-off wolf fifth 40/27 0.088. A tempered
! (float) ratio takes the nearest simple ratio's height,
! discounted by its cents distance, so meantone's fifth
! fuses almost as strongly as 3/2 and a septimal
! fifth-like 7/5 (0.163) plainly less than a just fifth:
! parallels of the latter are the lesser fault, which is
! the grading the fixed severity table cannot state.
:: (fusion-of-ratio) ( ratio -- fusion )
    ratio dup 1 < [ 1 swap / ] when
    (octave-reduce) :> r
    r 1 = [ 1 ] [
    r ratio? [
        r numerator>> r denominator>> *
        >float log 2 log / :> height
        1 1 height + /
    ] [
        { 1 16/15 9/8 6/5 5/4 4/3 7/5 3/2 8/5 5/3 7/4
          15/8 }
        [ r swap / >float log abs ] sort-by first :> near
        near (fusion-of-ratio)
        r near / >float log abs 1200 2 log / *
        neg 100 / 2.718281828459045 swap ^ *
    ] if ] if ;

:: (pitch-fusion) ( p q -- fusion )
    q ratio>> p ratio>> / (fusion-of-ratio) ;

! Severity re-derived from fusion: parallels keep error
! only at just-fifth fusion or stronger, direct perfects
! keep warning down to a septimal fifth-like interval.
: (parallel-severity) ( fusion -- severity )
    1/4 >= "error" "warning" ? ;

: (direct-severity) ( fusion -- severity )
    3/25 >= "warning" "info" ? ;

! --- slices ---

! One time slice: onset, end, and per voice the segments
! sounding through it (usually zero or one).
TUPLE: slice onset end by-voice ;

:: (boundaries) ( segments -- seq )
    segments [ onset>> ] map
    segments [ end>> ] map append
    sort { } [| kept elt |
        kept empty? [ t ] [ elt kept last = not ] if
        [ kept elt suffix ] [ kept ] if
    ] reduce ;

:: (active) ( segments onset -- seq )
    segments [| segment |
        segment onset>> onset <=
        onset segment end>> < and
    ] filter ;

:: (slices) ( pairs -- slices )
    pairs (all-segments) :> segments
    segments (boundaries) :> bounds
    bounds empty? [ { } ] [
        bounds but-last [| onset |
            onset
            bounds [ onset > ] filter infimum
            pairs [| pair |
                pair second onset (active)
            ] map >array
            slice boa
        ] map
    ] if ;

: (voice-segments-at) ( slice voice -- segments )
    swap by-voice>> nth ;

! Representative pitches of a voice in a slice, low to
! high; chord voices contribute every head, matched
! against the other voice in sorted order.
: (slice-pitches) ( slice voice -- pitches )
    (voice-segments-at) [ pitch>> ] map
    [ semi>> ] sort-by ;

:: (finding/fusion) ( kind severity segment voices
                      pitches message fusion -- finding )
    kind severity segment bar>> segment beat>>
    voices pitches message fusion harmony-finding boa ;

:: (finding) ( kind severity segment voices pitches
               message -- finding )
    kind severity segment voices pitches message f
    (finding/fusion) ;

! The segment of a voice in a slice (first when chorded),
! for bar/beat reporting.
:: (slice-segment) ( slice voice -- segment/f )
    slice voice (voice-segments-at)
    dup empty? [ drop f ] [ first ] if ;

! --- pair motion: parallels and direct perfects ---

! Consecutive slice pairs where both voices sound and
! time is contiguous, as { prev curr }.
:: (pair-steps) ( slices i j -- steps )
    slices [| slice |
        slice i (voice-segments-at) empty? not
        slice j (voice-segments-at) empty? not and
    ] filter :> sounding
    sounding length 2 < [ { } ] [
        sounding but-last sounding rest zip
        [ first2 [ end>> ] [ onset>> ] bi* = ] filter
    ] if ;

:: (matched) ( pitches pitches' -- pairs )
    pitches pitches' zip ;

! One matched pitch pair across a step:
! { i j prev curr p p' q q' }.
:: (step-pairs) ( slices i j -- tuples )
    slices i j (pair-steps) [| step |
        step first2 :> curr :> prev
        prev i (slice-pitches) curr i (slice-pitches)
        (matched) :> upper
        prev j (slice-pitches) curr j (slice-pitches)
        (matched) :> lower
        upper lower zip [| pair |
            i j prev curr
            pair first first2 pair second first2
            8 narray
        ] map
    ] map concat ;

! Spelled pitch classes of a slice relative to a tonic.
:: (relative-pcs) ( slice tonic -- pcs )
    slice by-voice>> concat [| segment |
        segment pitch>> step>> tonic step>> -
        7 floored-mod
        segment pitch>> semi>> tonic semi>> -
        12 floored-mod 2array
    ] map sort
    { } [| kept elt |
        kept empty? [ t ] [ elt kept last = not ] if
        [ kept elt suffix ] [ kept ] if
    ] reduce ;

:: (relative-pc) ( pitch tonic -- pc )
    pitch step>> tonic step>> - 7 floored-mod
    pitch semi>> tonic semi>> - 12 floored-mod 2array ;

! Is this parallel fifth the german-sixth one: the
! first slice is exactly flat-6/1/flat-3/sharp-4 over
! the tonic, the moving pair is its flat-6/flat-3
! fifth, and the second slice is dominant-function
! pitch classes (5, 7, 2, flat-7) over the tonic?
:: (ger6-parallel?) ( tuple tonic -- ? )
    tonic pitch? [
        2 tuple nth :> prev 3 tuple nth :> curr
        4 tuple nth :> p 6 tuple nth :> q
        prev tonic (relative-pcs)
        { { 0 0 } { 2 3 } { 3 6 } { 5 8 } } =
        p tonic (relative-pc) q tonic (relative-pc)
        2array sort { { 2 3 } { 5 8 } } = and
        curr tonic (relative-pcs)
        [ { { 1 2 } { 3 5 } { 4 7 } { 6 11 } }
          member? ] all? and
    ] [ f ] if ;

:: (parallel-finding) ( tuple tonic -- finding/f )
    0 tuple nth :> i 1 tuple nth :> j
    2 tuple nth :> prev 3 tuple nth :> curr
    4 tuple nth :> p 5 tuple nth :> p'
    6 tuple nth :> q 7 tuple nth :> q'
    p q (perfect-class) :> before
    p' q' (perfect-class) :> after
    before after = :> same?
    p p' (motion) :> mp
    q q' (motion) :> mq
    before same? and
    mp 0 = not and mq 0 = not and mp mq = and [
        p' q' (pitch-fusion) :> fusion
        "parallel-" after append
        fusion (parallel-severity)
        curr j (slice-segment)
        i j 2array p' q' 2array
        after { p q } (pitch-names)
        { p' q' } (pitch-names) fusion
        "parallel %s: %s -> %s (fusion %.3f)" sprintf
        after "fifth" = tuple tonic (ger6-parallel?) and [
            " (Ger+6 -> V direct: flat-6/flat-3 fifth parallels into 5/2; insert a cadential 6/4, roman Ger+6 I64 V, or move flat-3 to the tonic)"
            append
        ] when
        fusion (finding/fusion)
    ] [ f ] if ;

:: (direct-finding) ( tuple outer -- finding/f )
    0 tuple nth :> i 1 tuple nth :> j
    2 tuple nth :> prev 3 tuple nth :> curr
    4 tuple nth :> p 5 tuple nth :> p'
    6 tuple nth :> q 7 tuple nth :> q'
    i 0 = j outer = and [
        p' q' (perfect-class) :> after
        p q (perfect-class) :> before
        before after = not :> changed?
        p p' (motion) :> mp
        q q' (motion) :> mq
        after changed? and
        mp 0 = not and mq 0 = not and mp mq = and
        p' semi>> p semi>> - abs 2 > and [
            p' q' (pitch-fusion) :> fusion
            "direct-" after append
            fusion (direct-severity)
            curr j (slice-segment)
            i j 2array p' q' 2array
            after { p q } (pitch-names)
            { p' q' } (pitch-names) fusion
            "direct %s in outer voices: %s -> %s (fusion %.3f)"
            sprintf fusion (finding/fusion)
        ] [ f ] if
    ] [ f ] if ;

:: (pair-findings) ( slices voices tonic -- findings )
    voices <iota> [| i |
        voices <iota> [ i > ] filter [| j |
            slices i j (step-pairs) [| tuple |
                tuple tonic (parallel-finding)
                tuple voices 1 - (direct-finding)
                2array
            ] map concat
        ] map concat
    ] map concat sift ;

! --- adjacent voices: crossing, overlap, spacing ---

:: (adjacent-findings) ( slices voices -- findings )
    voices 1 - <iota> [| i |
        i 1 + :> j
        slices [| slice |
            slice i (slice-pitches) :> upper
            slice j (slice-pitches) :> lower
            upper empty? lower empty? or [ { } ] [
                V{ } clone :> found
                upper first semi>> lower last semi>> < [
                    "voice-crossing" dup (severity-of)
                    slice j (slice-segment)
                    i j 2array
                    upper first lower last 2array
                    upper first (pitch-name)
                    lower last (pitch-name)
                    "voice crossing: %s below %s" sprintf
                    (finding) found push
                ] when
                j voices 1 - < 
                upper first semi>> lower last semi>> -
                12 > and [
                    "spacing-gap" dup (severity-of)
                    slice j (slice-segment)
                    i j 2array
                    upper first lower last 2array
                    upper first (pitch-name)
                    lower last (pitch-name)
                    "spacing gap over an octave: %s %s"
                    sprintf
                    (finding) found push
                ] when
                found >array
            ] if
        ] map concat
        slices i j (step-pairs) [| tuple |
            3 tuple nth :> curr
            4 tuple nth :> p 5 tuple nth :> p'
            6 tuple nth :> q 7 tuple nth :> q'
            0 tuple nth :> ii 1 tuple nth :> jj
            p' semi>> q semi>> < q' semi>> p semi>> > or [
                "voice-overlap" dup (severity-of)
                curr jj (slice-segment)
                ii jj 2array p' q' 2array
                { p q } (pitch-names)
                { p' q' } (pitch-names)
                "voice overlap: %s -> %s" sprintf
                (finding)
            ] [ f ] if
        ] map sift append
    ] map concat ;

! --- melodic checks ---

! Single-pitch onset groups of one voice, in order:
! { segment next-segment/f } with contiguity left to the
! caller. Chord onsets break the melodic line.
:: (melodic-steps) ( segments -- steps )
    segments [ onset>> ] sort-by :> sorted
    sorted [ onset>> ] map
    { } [| kept elt |
        kept empty? [ t ] [ elt kept last = not ] if
        [ kept elt suffix ] [ kept ] if
    ] reduce :> onsets
    onsets [| onset |
        sorted [ onset>> onset = ] filter
    ] map [ length 1 = ] filter [ first ] map :> line
    line length 2 < [ { } ] [
        line but-last line rest zip
    ] if ;

: (contiguous?) ( step -- ? )
    first2 [ end>> ] [ onset>> ] bi* = ;

:: (augmented?) ( p p' -- ? )
    p' step>> p step>> - abs :> dstep
    p' semi>> p semi>> - abs :> dsemi
    dstep 7 /i 12 * dstep 7 mod letter-semis nth + :> base
    dsemi base > ;

:: (augmented-finding) ( voice step -- finding/f )
    step (contiguous?) [
        step first2 :> next :> segment
        segment pitch>> next pitch>> (augmented?) [
            "augmented-melodic" dup (severity-of) next
            voice 1array
            segment pitch>> next pitch>> 2array
            segment pitch>> (pitch-name)
            next pitch>> (pitch-name)
            "augmented melodic interval: %s -> %s" sprintf
            (finding)
        ] [ f ] if
    ] [ f ] if ;

! Lowest segment sounding at onset across all voices.
:: (bass-at) ( segments onset -- segment/f )
    segments onset (active)
    dup empty? [ drop f ] [
        [ pitch>> semi>> ] sort-by first
    ] if ;

:: (pc=) ( pitch step semi -- ? )
    pitch step>> 7 floored-mod step 7 floored-mod =
    pitch semi>> 12 floored-mod semi 12 floored-mod =
    and ;

:: (leading-finding) ( score segments voice step
                       -- finding/f )
    score tonic>> :> tonic
    tonic pitch? step (contiguous?) and [
        step first2 :> next :> segment
        segment pitch>> :> pitch
        segments segment onset>> (bass-at) :> bass
        pitch tonic step>> 1 - tonic semi>> 1 - (pc=)
        bass [
            bass pitch>> tonic step>> 4 +
            tonic semi>> 7 + (pc=)
        ] [ f ] if and
        next pitch>> step>> pitch step>> 1 + =
        next pitch>> semi>> pitch semi>> 1 + = and not
        and [
            "unresolved-leading-tone" dup (severity-of) segment
            voice 1array pitch 1array
            pitch (pitch-name) tonic (pitch-name)
            "leading tone %s does not resolve up to %s"
            sprintf
            (finding)
        ] [ f ] if
    ] [ f ] if ;

:: (seventh-finding) ( segments voice step -- finding/f )
    step (contiguous?) [
        step first2 :> next :> segment
        segment pitch>> :> pitch
        segments segment onset>> (bass-at) :> bass
        bass [
            pitch step>> bass pitch>> step>> - 7 mod 6 =
            pitch semi>> bass pitch>> semi>> - 12 mod
            dup 10 = swap 11 = or and
            pitch semi>> bass pitch>> semi>> > and
        ] [ f ] if
        next pitch>> step>> pitch step>> 1 - = not and [
            "unresolved-seventh" dup (severity-of) segment
            voice 1array pitch 1array
            pitch (pitch-name)
            "chordal seventh %s does not resolve down by step"
            sprintf
            (finding)
        ] [ f ] if
    ] [ f ] if ;

:: (melodic-findings) ( score pairs -- findings )
    pairs (all-segments) :> segments
    pairs [| pair |
        pair first :> voice
        pair second (melodic-steps) [| step |
            voice step (augmented-finding)
            score segments voice step (leading-finding)
            segments voice step (seventh-finding)
            3array
        ] map concat
    ] map concat sift ;

! --- non-chord tones: unresolved SUS / APP ---

! Figure of a pitch above the bass: { dstep dsemi }
! reduced by octave, spelling counted.
:: (figure) ( segment bass -- figure )
    segment pitch>> step>> bass pitch>> step>> -
    7 floored-mod
    segment pitch>> semi>> bass pitch>> semi>> -
    12 floored-mod 2array ;

! Segments of one voice contiguous before (prev?) or
! after a segment.
:: (neighbours) ( pairs segment prev? -- segments )
    pairs [ first segment voice>> = ] filter first second
    [| other |
        prev? [ other end>> segment onset>> = ]
        [ other onset>> segment end>> = ] if
    ] filter ;

:: (same-pitch?) ( pitch pitch' -- ? )
    pitch step>> pitch' step>> =
    pitch semi>> pitch' semi>> = and ;

! Prepared: held over the slice onset, or the same
! pitch immediately before in the voice.
:: (prepared?) ( pairs segment onset -- ? )
    segment onset>> onset <
    pairs segment t (neighbours)
    [ pitch>> segment pitch>> (same-pitch?) ] any?
    or ;

! Leaves by step (either direction: down is SUS
! resolution, up is retardation).
:: (leaves-by-step?) ( pairs segment -- ? )
    pairs segment f (neighbours) [| next |
        next pitch>> step>> segment pitch>> step>> -
        abs 1 =
    ] any? ;

! The bass segment of a slice: lowest sounding pitch.
:: (slice-bass) ( slice -- segment/f )
    slice by-voice>> concat
    dup empty? [ drop f ]
    [ [ pitch>> semi>> ] sort-by first ] if ;

! Was this segment already sounding against this bass
! pitch in the previous slice (so the dissonance is
! not new here)?
:: (already-dissonant?) ( slices index segment bass -- ? )
    index 0 > [
        index 1 - slices nth :> prev-slice
        prev-slice (slice-bass) :> prev-bass
        prev-bass [
            prev-bass pitch>> bass pitch>> (same-pitch?)
            prev-slice by-voice>> concat
            [ segment = ] any? and
        ] [ f ] if
    ] [ f ] if ;

! Spelled pitch-class set of a slice.
:: (slice-pcs) ( slice -- pcs )
    slice by-voice>> concat [| segment |
        segment pitch>> step>> 7 floored-mod
        segment pitch>> semi>> 12 floored-mod 2array
    ] map sort
    { } [| kept elt |
        kept empty? [ t ] [ elt kept last = not ] if
        [ kept elt suffix ] [ kept ] if
    ] reduce ;

! Did the harmony change into this slice, or is the
! bass merely arpeggiating inside one chord?
:: (harmony-changed?) ( slices index slice -- ? )
    index 0 > [
        index 1 - slices nth (slice-pcs)
        slice (slice-pcs) = not
    ] [ t ] if ;

! Is the bass established as a chord root, its third
! and fifth both sounding in the slice? Without that,
! an accented 4th above the bass is as likely the root
! of a second-inversion chord (the validation pieces'
! every case) as a suspension over a root-position
! chord, and the narrow reading wins.
:: (bass-root?) ( slice bass -- ? )
    slice by-voice>> concat [ pitch>> ] map :> pitches
    pitches [| pitch |
        pitch step>> bass pitch>> step>> - 7 floored-mod
        2 = pitch semi>> bass pitch>> semi>> -
        12 floored-mod { 3 4 } member? and
    ] any?
    pitches [| pitch |
        pitch step>> bass pitch>> step>> - 7 floored-mod
        4 = pitch semi>> bass pitch>> semi>> -
        12 floored-mod 7 = and
    ] any? and ;

:: (highest?) ( slice segment -- ? )
    slice by-voice>> concat [ pitch>> semi>> ] map
    supremum segment pitch>> semi>> = ;

:: (suspension-finding) ( score pairs slices index slice
                          segment bass -- finding/f )
    segment bass (figure) { { 3 5 } { 1 2 } } member?
    segment bass = not and
    segment pitch>> semi>> bass pitch>> semi>> > and
    pairs segment slice onset>> (prepared?) and
    slices index segment bass (already-dissonant?) not
    and
    slices index slice (harmony-changed?) and
    slice bass (bass-root?) and
    pairs segment (leaves-by-step?) not and [
        "unresolved-suspension" dup (severity-of)
        bass onset>> slice onset>> =
        [ bass ] [ segment ] if
        segment voice>> 1array
        segment pitch>> 1array
        segment pitch>> (pitch-name)
        bass pitch>> (pitch-name)
        "unresolved suspension: %s over %s does not resolve by step"
        sprintf (finding)
    ] [ f ] if ;

! Leap approach from a single contiguous predecessor,
! and no step departure against the leap.
:: (appoggiatura-finding) ( pairs slice segment bass
                            -- finding/f )
    segment bass (figure)
    { { 1 1 } { 1 2 } { 3 5 } { 6 10 } } member?
    segment bass = not and
    slice segment (highest?) and
    slice bass (bass-root?) and
    segment pitch>> semi>> bass pitch>> semi>> > and [
        pairs segment t (neighbours) :> prevs
        prevs length 1 = [
            prevs first pitch>> :> prev
            segment pitch>> step>> prev step>> - abs 2 >=
            pairs segment f (neighbours) :> nexts
            nexts empty? not and
            nexts [| next |
                next pitch>> step>> segment pitch>> step>>
                - :> dstep
                dstep abs 1 =
                dstep segment pitch>> semi>>
                prev semi>> - (sign) * 0 < and
            ] any? not and [
                "unresolved-appoggiatura" dup (severity-of)
                segment segment voice>> 1array
                segment pitch>> 1array
                segment pitch>> (pitch-name)
                bass pitch>> (pitch-name)
                "unresolved appoggiatura: %s over %s leaps in on an accented beat and does not resolve by step"
                sprintf (finding)
            ] [ f ] if
        ] [ f ] if
    ] [ f ] if ;

! Accented slices only: some segment starts at the
! slice onset on a beat of the score's time signature.
:: (nonchord-findings) ( score pairs slices -- findings )
    slices [| slice index |
        pairs (all-segments)
        [ onset>> slice onset>> = ] filter :> starters
        slice (slice-bass) :> bass
        starters empty? not bass and
        [ starters first beat>> score time>>
          accented-beat? ] [ f ] if [
            slice by-voice>> concat [| segment |
                score pairs slices index slice segment bass
                (suspension-finding)
                segment onset>> slice onset>> = [
                    pairs slice segment bass
                    (appoggiatura-finding)
                ] [ f ] if
                2array
            ] map concat
        ] [ { } ] if
    ] map-index concat sift ;

! --- doubling, tendency tones, V7 solutions ---

! Quality templates { dstep dsemi } from the root,
! mirroring accompaniment's quality offsets and roman's
! templates (harmony cannot use roman, which uses it).
CONSTANT: (doubling-templates)
    H{ { "major" { { 0 0 } { 2 4 } { 4 7 } } }
       { "minor" { { 0 0 } { 2 3 } { 4 7 } } }
       { "diminished" { { 0 0 } { 2 3 } { 4 6 } } }
       { "augmented" { { 0 0 } { 2 4 } { 4 8 } } }
       { "sus4" { { 0 0 } { 3 5 } { 4 7 } } }
       { "sus2" { { 0 0 } { 1 2 } { 4 7 } } }
       { "dominant7" { { 0 0 } { 2 4 } { 4 7 } { 6 10 } } }
       { "major7" { { 0 0 } { 2 4 } { 4 7 } { 6 11 } } }
       { "minor7" { { 0 0 } { 2 3 } { 4 7 } { 6 10 } } }
       { "half-diminished"
         { { 0 0 } { 2 3 } { 4 6 } { 6 10 } } }
       { "diminished7"
         { { 0 0 } { 2 3 } { 4 6 } { 6 9 } } }
       { "minor-major7"
         { { 0 0 } { 2 3 } { 4 7 } { 6 11 } } }
       { "augmented7"
         { { 0 0 } { 2 4 } { 4 8 } { 6 10 } } }
       { "italian-sixth" { { 0 0 } { 2 4 } { 5 10 } } }
       { "french-sixth"
         { { 0 0 } { 2 4 } { 3 6 } { 5 10 } } }
       { "german-sixth"
         { { 0 0 } { 2 4 } { 4 7 } { 5 10 } } } }

! One gated four-voice chord slice (see the header):
! segments in voice order, root-pc a spelled pitch class
! { step semi }, quality and completeness the template
! match, offsets the template offsets present.
TUPLE: chord-slice slice segments root-pc quality
       completeness offsets ;

:: (pc-of) ( pitch -- pc )
    pitch step>> 7 floored-mod
    pitch semi>> 12 floored-mod 2array ;

:: (pc-add) ( pc offset -- pc' )
    pc first offset first + 7 floored-mod
    pc second offset second + 12 floored-mod 2array ;

:: (pc-sub) ( pc pc' -- offset )
    pc first pc' first - 7 floored-mod
    pc second pc' second - 12 floored-mod 2array ;

: (unique-sorted) ( seq -- seq' )
    sort { } [| kept elt |
        kept empty? [ t ] [ elt kept last = not ] if
        [ kept elt suffix ] [ kept ] if
    ] reduce ;

:: (quality-rank) ( quality -- n )
    {
        { [ quality { "major" "minor" } member? ] [ 0 ] }
        { [ quality "dominant7" = ] [ 1 ] }
        { [ quality { "diminished" "augmented" "sus4"
                       "sus2" } member? ] [ 2 ] }
        [ 3 ]
    } cond ;

! Candidate matches { score root-pc quality completeness
! offsets } for a pitch-class set: complete templates,
! and the standard omissions (fifth, third). Special
! augmented-sixth qualities are excluded here; they are
! recognised against the tonic below, since their
! identity is the outward resolution, not the set.
:: (chord-candidates) ( pcs bass-pc -- candidates )
    pcs [| root-pc |
        (doubling-templates) >alist
        [ first { "italian-sixth" "french-sixth"
                  "german-sixth" } member? not ] filter
        [| pair |
            pair first :> quality
            pair second :> offsets
            "complete" offsets 0 3array
            "incomplete-fifth-omitted"
            2 offsets remove-nth 2 3array
            "incomplete-third-omitted"
            1 offsets remove-nth 4 3array 3array
            [| variant |
                variant second
                [ root-pc swap (pc-add) ] map
                (unique-sorted) pcs = [
                    variant third
                    root-pc bass-pc = [ 1 - ] when
                    quality (quality-rank) +
                    root-pc quality variant first
                    variant second 5 narray
                ] [ f ] if
            ] map
        ] map concat
    ] map concat sift [ first ] sort-by ;

! The augmented-sixth reading of a pitch-class set
! against the tonic: flat-6/1/sharp-4 (italian), adding
! degree 2 (french) or flat-3 (german), as relative
! spelled pitch classes.
CONSTANT: (aug6-patterns)
    { { "italian-sixth" { { 5 8 } { 0 0 } { 3 6 } } }
      { "french-sixth"
        { { 5 8 } { 0 0 } { 1 2 } { 3 6 } } }
      { "german-sixth"
        { { 5 8 } { 0 0 } { 2 3 } { 3 6 } } } }

:: (aug6-candidate) ( pcs tonic -- candidate/f )
    tonic pitch? [
        (aug6-patterns) [| pattern |
            pattern second
            [ tonic (pc-of) swap (pc-add) ] map
            (unique-sorted) pcs =
        ] find nip :> pattern
        pattern [
            -2 tonic (pc-of) { 5 8 } (pc-add)
            pattern first "complete"
            pattern first (doubling-templates) at 5 narray
        ] [ f ] if
    ] [ f ] if ;

:: (slice-chord) ( score slice -- chord-slice/f )
    slice by-voice>> [ length 1 = ] all?
    slice end>> slice onset>> - 1/2 >= and [
        slice by-voice>> [ first ] map :> segments
        segments [ pitch>> (pc-of) ] map :> pcs
        pcs (unique-sorted) :> distinct
        segments [ pitch>> semi>> ] sort-by first
        pitch>> (pc-of) :> bass-pc
        distinct bass-pc (chord-candidates)
        distinct score tonic>> (aug6-candidate)
        [ prefix ] [ ] if* :> candidates
        candidates empty? [ f ] [
            candidates [ first ] sort-by first :> best
            slice segments 1 best nth 2 best nth
            3 best nth 4 best nth chord-slice boa
        ] if
    ] [ f ] if ;

:: (chord-key) ( chord -- key )
    chord segments>> [ pitch>> (pc-of) ] map sort
    chord segments>> [ pitch>> semi>> ] sort-by first
    pitch>> (pc-of) 2array ;

! Gated chord slices in order, consecutive restatements
! of the same pitch-class multiset over the same bass
! counted once. A slice must start on a beat (some voice
! begins there, on the meter's beat) so passing slices
! between beats get no doubling verdict.
:: (chord-slices) ( score pairs slices -- chords )
    pairs length 4 = [
        slices [| slice |
            slice by-voice>> concat
            [ onset>> slice onset>> = ] filter :> starters
            starters empty? not
            [ starters first beat>> score time>>
              accented-beat? ] [ f ] if
            [ score slice (slice-chord) ] [ f ] if
        ] map sift
        { } [| kept chord |
            kept empty? [ t ]
            [ chord (chord-key)
              kept last (chord-key) = not ] if
            [ kept chord suffix ] [ kept ] if
        ] reduce
    ] [ { } ] if ;

:: (relative-pc-of) ( pc tonic -- rel/f )
    tonic pitch? [ pc tonic (pc-of) (pc-sub) ] [ f ] if ;

:: (mode-scale) ( score -- pcs )
    score mode>> { "major" "ionian" "lydian"
                    "mixolydian" } member?
    { { 0 0 } { 1 2 } { 2 4 } { 3 5 } { 4 7 } { 5 9 }
      { 6 11 } }
    { { 0 0 } { 1 2 } { 2 3 } { 3 5 } { 4 7 } { 5 8 }
      { 6 11 } } ? ;

:: (role-name) ( chord offset -- role )
    chord quality>>
    { "italian-sixth" "french-sixth" "german-sixth" }
    member? [
        offset {
            { { 0 0 } "flat-6" }
            { { 2 4 } "tonic" }
            { { 4 7 } "flat-3" }
            { { 3 6 } "degree-2" }
            { { 5 10 } "sharp-4" }
        } at [ "chord tone" ] unless*
    ] [
        offset first {
            { 0 "root" } { 1 "second" } { 2 "third" }
            { 3 "fourth" } { 4 "fifth" } { 5 "sixth" }
            { 6 "seventh" }
        } at [ "chord tone" ] unless*
    ] if ;

! Verdict for one doubled pitch class:
! { rank verdict kind } with rank never 3, avoid 2,
! acceptable 1, preferred 0; kind f raises no finding.
:: (doubled-verdict) ( score chord pc -- verdict )
    chord quality>> :> quality
    pc chord root-pc>> (pc-sub) :> offset
    chord offset (role-name) :> role
    pc score tonic>> (relative-pc-of) :> rel
    chord root-pc>> score tonic>> (relative-pc-of)
    :> root-rel
    chord segments>> [ pitch>> semi>> ] sort-by first
    pitch>> (pc-of) :> bass-pc
    {
        { [ quality { "italian-sixth" "french-sixth"
                        "german-sixth" } member? ]
          [ role
            H{ { "flat-6" { 3 "never" "doubled-tendency" } }
               { "sharp-4"
                 { 3 "never" "doubled-tendency" } }
               { "tonic" { 0 "preferred" f } }
               { "flat-3" { 2 "avoid" "doubled-tendency" } }
               { "degree-2" { 1 "acceptable" f } } } at
            dup [ ] [ drop { 1 "acceptable" f } ] if ] }
        { [ quality "major" = root-rel { 1 1 } = and
            bass-pc score tonic>> (relative-pc-of)
            { 3 5 } = and ]
          [ ! Neapolitan: double the bass (degree 4)
            offset first 0 = [
                { 3 "never" "doubled-tendency" }
            ] [
                pc bass-pc = [ { 0 "preferred" f } ]
                [ { 2 "avoid" "doubled-tendency" } ] if
            ] if ] }
        { [ rel { 6 11 } =
            role { "root" "third" } member? and
            quality { "major" "dominant7" "diminished"
                      "diminished7" "half-diminished" }
            member? and ]
          [ { 3 "never" "doubled-leading-tone" } ] }
        { [ role "seventh" = ]
          [ { 3 "never" "doubled-tendency" } ] }
        { [ offset { { 4 6 } { 4 8 } } member? ]
          [ { 3 "never" "doubled-tendency" } ] }
        { [ role "third" = ]
          [ {
              { [ quality { "diminished" "diminished7"
                            "half-diminished" }
                  member? ]
                [ { 0 "preferred" f } ] }
              { [ quality { "minor" "minor7"
                            "minor-major7" } member? ]
                [ { 1 "acceptable" f } ] }
              { [ rel score (mode-scale) member? not
                  root-rel { 0 0 } = not and ]
                [ ! chromatic third: applied leading tone
                  { 3 "never" "doubled-tendency" } ] }
              [ { 2 "avoid" "doubled-third" } ]
            } cond ] }
        { [ role { "second" "fourth" "sixth" } member? ]
          [ { 2 "avoid" "doubled-tendency" } ] }
        { [ role "root" = ]
          [ quality { "diminished" "diminished7"
                      "half-diminished" } member? [
                { 2 "avoid" "doubled-tendency" }
            ] [
                bass-pc chord root-pc>> (pc-sub)
                { 4 7 } = [
                    ! second inversion / cadential 6/4:
                    ! the bass, not the root, doubles;
                    ! reported, not a finding
                    { 2 "avoid" f }
                ] [ { 0 "preferred" f } ] if
            ] if ] }
        { [ role "fifth" = ]
          [ pc bass-pc = [ { 0 "preferred" f } ]
            [ { 1 "acceptable" f } ] if ] }
        [ { 1 "acceptable" f } ]
    } cond ;

:: (chord-assessment) ( score chord -- assessment )
    chord segments>> :> segments
    segments [ pitch>> (pc-of) ] map :> pcs
    pcs (unique-sorted) [| pc |
        pcs [ pc = ] count 1 >
    ] filter :> doubled-pcs
    segments [ pitch>> (pc-of) chord root-pc>> = ]
    filter [ pitch>> semi>> ] sort-by
    dup empty? [ drop segments first pitch>> ]
    [ first pitch>> ] if :> root
    doubled-pcs [| pc |
        score chord pc (doubled-verdict) pc suffix
    ] map [ first ] sort-by reverse :> verdicts
    verdicts empty? [
        f "none" "preferred" f 0
    ] [
        verdicts first :> worst
        segments
        [ pitch>> (pc-of) 3 worst nth = ] filter
        [ pitch>> semi>> ] sort-by first pitch>>
        chord 3 worst nth chord root-pc>> (pc-sub)
        (role-name)
        1 worst nth 2 worst nth 0 worst nth
    ] if :> rank :> kind! :> verdict! :> role :> doubled
    chord completeness>>
    "incomplete-third-omitted" = rank 3 < and [
        "incomplete" verdict!
        "incomplete-chord" kind!
    ] when
    segments first bar>> segments first beat>>
    root chord quality>> chord completeness>>
    doubled role verdict kind
    root (pitch-name) chord quality>>
    doubled [ (pitch-name) ] [ "nothing" ] if*
    role chord completeness>> verdict
    "%s %s: doubled %s (%s), %s, verdict %s" sprintf
    doubling-assessment boa ;

:: (doubling-findings) ( score pairs slices -- findings )
    score pairs slices (chord-slices) [| chord |
        score chord (chord-assessment) :> assessment
        assessment kind>> [
            chord segments>> :> segments
            assessment kind>> dup (severity-of)
            segments first
            assessment kind>> "incomplete-chord" = [
                segments [ voice>> ] map
                segments [ pitch>> ] map
            ] [
                segments [ pitch>> (pc-of)
                    assessment doubled>> (pc-of) = ]
                filter dup [ voice>> ] map
                swap [ pitch>> ] map
            ] if
            assessment message>> (finding)
        ] [ f ] if
    ] map sift ;

! Augmented-sixth tones must open outward to degree 5
! in the next gated chord; anything else (a held
! sharp-4 into V, a flat-6 falling to flat-5) is an
! unresolved tendency tone. The cadential 6/4 satisfies
! the same motion, so it needs no special case.
:: (aug6-findings) ( score pairs slices -- findings )
    score pairs slices (chord-slices) :> chords
    chords length 2 < [ { } ] [
        chords but-last chords rest zip [| pair |
            pair first2 :> next :> chord
            chord quality>>
            { "italian-sixth" "french-sixth"
              "german-sixth" } member? [
                chord segments>> [| segment |
                    segment pitch>> (pc-of)
                    score tonic>> (relative-pc-of) :> rel
                    rel { 5 8 } = rel { 3 6 } = or [
                        rel { 5 8 } = -1 1 ? :> step-dir
                        segment voice>> next segments>>
                        nth :> following
                        following pitch>> semi>>
                        segment pitch>> semi>> step-dir + =
                        following pitch>> step>>
                        segment pitch>> step>> step-dir + =
                        and [
                            f
                        ] [
                            "unresolved-tendency"
                            dup (severity-of) segment
                            segment voice>> 1array
                            segment pitch>> 1array
                            segment pitch>> (pitch-name)
                            rel { 5 8 } = "flat-6" "sharp-4" ?
                            "augmented-sixth %s %s does not open to degree 5"
                            sprintf (finding)
                        ] if
                    ] [ f ] if
                ] map
            ] [ { } ] if
        ] map concat sift
    ] if ;

:: (v7-classify) ( score chord next -- resolution/f )
    chord quality>> "dominant7" =
    chord root-pc>> score tonic>> (relative-pc-of)
    { 4 7 } = and
    next root-pc>> score tonic>> (relative-pc-of)
    { 0 0 } = and
    next quality>> { "major" "minor" } member? and [
        chord segments>> [| segment |
            segment pitch>> (pc-of)
            score tonic>> (relative-pc-of) { 6 11 } =
        ] find nip :> leading
        f :> landing!
        leading [
            leading voice>> next segments>> nth
            pitch>> (pc-of) score tonic>>
            (relative-pc-of) landing!
        ] when
        chord completeness>>
        "incomplete-fifth-omitted" =
        next completeness>> "complete" = and [
            "incomplete-v7"
            "incomplete V7 (fifth omitted, root doubled) to a complete tonic"
        ] [
            chord completeness>> "complete" =
            next completeness>>
            "incomplete-fifth-omitted" = and [
                "standard"
                "complete V7, all tendency tones resolve, tonic fifth omitted and root tripled"
            ] [
                chord completeness>> "complete" =
                next completeness>> "complete" = and
                landing { 4 7 } = and [
                    "leading-tone-drop"
                    "complete V7, leading tone drops to degree 5 for a complete tonic"
                ] [
                    "other"
                    "V7 to tonic by another disposition"
                ] if
            ] if
        ] if :> message :> solution
        next segments>> first bar>>
        next segments>> first beat>>
        solution message v7-resolution boa
    ] [ f ] if ;


! --- JI: comma placement ---

:: (octave-reduce) ( ratio -- ratio' )
    {
        { [ ratio 2 >= ] [ ratio 2 / (octave-reduce) ] }
        { [ ratio 1 < ] [ ratio 2 * (octave-reduce) ] }
        [ ratio ]
    } cond ;

:: (pc-set) ( ratios -- seq )
    ratios [ (octave-reduce) ] map
    { } [| kept elt |
        elt kept member? [ kept ] [ kept elt suffix ] if
    ] reduce sort >array ;

:: (exact-set?) ( ratios -- ? )
    0 0 ratios (pc-set) sonority boa :> sonority
    sonority exact-triad?
    sonority exact-septimal-seventh? or ;

! A sonority that closes exactly after moving one pitch
! by a syntonic comma: { segment direction } or f.
:: (comma-fix) ( active -- pair/f )
    active [ ratio>> ] map :> ratios
    ratios (exact-set?) [ f ] [
        active [| segment |
            { { 81/80 "comma-up" } { 80/81 "comma-down" } }
            [| fix |
                ratios [ segment ratio>> = not ] filter
                segment ratio>> fix first * suffix
                (exact-set?)
                [ segment fix second 2array ] [ f ] if
            ] map
        ] map concat sift
        dup empty? [ drop f ] [ first ] if
    ] if ;

:: (comma-findings) ( score pairs -- findings )
    pairs (all-segments) :> segments
    score score-sonorities [| sonority |
        segments sonority onset>> (active) :> active
        active [ ratio>> (octave-reduce) ] map
        { } [| kept elt |
            elt kept member? [ kept ] [ kept elt suffix ] if
        ] reduce length dup 3 = swap 4 = or
        [ active (comma-fix) ] [ f ] if
    ] map sift
    [ first2 :> direction :> segment
      "comma-placement" dup (severity-of) segment
      segment voice>> 1array
      segment pitch>> 1array
      segment pitch>> (pitch-name) direction
      "%s by a syntonic comma (%s) closes this chord; or re-anchor the table (score-retune/anchored)"
      sprintf
      (finding)
    ] map ;

PRIVATE>

! voice-leading-check: the four-part conventions over the
! written voices (see the file header for the exact rules
! and their style dependence).
:: voice-leading-check ( score -- findings )
    score (score-segments) :> pairs
    pairs (slices) :> slices
    pairs length :> voices
    slices voices score tonic>> (pair-findings)
    slices voices (adjacent-findings) append
    score pairs (melodic-findings) append
    score pairs slices (nonchord-findings) append
    score pairs slices (doubling-findings) append
    score pairs slices (aug6-findings) append ;


! fusion-strength: the fusion of an interval ratio,
! 1 / (1 + Tenney height) of the octave-reduced ratio
! (see the header). Public because the severity
! re-derivation and the tendency pull are stated in it.
: fusion-strength ( ratio -- fusion )
    (fusion-of-ratio) ;

! tendency-strength: the pull of a catalog tendency
! tone, derived from its resolving step's ratio: a
! semitone step (16/15) pulls harder than a whole step
! (9/8), and the Picardy third, with no resolution,
! pulls not at all.
:: tendency-strength ( tone -- strength )
    1 tone ratio>> (fusion-of-ratio) - ;

! doubling-assessments: every gated four-voice chord's
! doubling verdict, preferred and acceptable included,
! so which tones may and must not double and whether
! the chord is complete is readable without findings.
:: doubling-assessments ( score -- assessments )
    score (score-segments) :> pairs
    score pairs pairs (slices) (chord-slices)
    [ score swap (chord-assessment) ] map ;

! v7-resolutions: each V7-I in the gated texture
! classified standard / incomplete-v7 /
! leading-tone-drop / other.
:: v7-resolutions ( score -- resolutions )
    score (score-segments) :> pairs
    score pairs pairs (slices) (chord-slices) :> chords
    chords length 2 < [ { } ] [
        chords but-last chords rest zip
        [| pair | score pair first pair second
          (v7-classify) ] map sift
    ] if ;

! ji-check: comma-placement findings only.
:: ji-check ( score -- findings )
    score score (score-segments) (comma-findings) ;

! harmony-check: voice leading plus JI comma placement,
! sorted by bar, beat and kind so the output is
! deterministic.
:: harmony-check ( score -- findings )
    score voice-leading-check
    score ji-check append
    [ dup bar>> swap dup beat>> swap kind>> 3array ]
    sort-by ;

! harmony-counts: findings by kind, an assoc sorted by
! kind, for summaries and regression counts.
:: harmony-counts ( findings -- assoc )
    H{ } clone :> counts
    findings [| finding |
        finding kind>> counts at [ 1 + ] [ 1 ] if*
        finding kind>> counts set-at
    ] each
    counts >alist [ first ] sort-by >hashtable ;

! harmony-tuning-summary: the per-table analysis of the
! score under every registered tuning table (empty when
! the score has no tonic to anchor the tables).
:: harmony-tuning-summary ( score -- analyses )
    score tonic>> pitch? [
        tuning-names [ score swap analyze-tuning ] map
    ] [ { } ] if ;

! harmony-verdict: one sentence counting findings by
! severity, for notebook prose.
:: harmony-verdict ( findings -- string )
    findings [ severity>> "error" = ] filter length
    findings [ severity>> "warning" = ] filter length
    findings [ severity>> "info" = ] filter length
    "harmony check: %d error(s), %d warning(s), %d info"
    sprintf ;
