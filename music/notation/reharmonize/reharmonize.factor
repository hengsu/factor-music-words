! Factor Music Words -- reharmonization parts.
!
! Jazz/popular chord addition and substitution (Open Music
! Theory v2, popular harmony) as transformations on the
! accompaniment harmonic skeleton: insert a secondary
! dominant or a ii-V before a target chord, substitute a
! dominant by its tritone substitute, borrow the parallel
! quality from the opposite mode, and generate modal
! shuttles. The skeleton is the common representation, so
! roman>skeleton input and skeleton>roman-labels output
! compose with every operation here, and the result feeds
! accompaniment-voice unchanged.
!
! Roots of inserted/substituted chords are spelled through
! the current tonic/tuning context, like chord tones: run
! the transformation under the key's tonic (with-tonic) so
! ratios join the progression's anchor. Insertions split
! the target's beats (half for a secondary dominant,
! quarter/quarter/half for ii-V), so total length is
! preserved.
!
! The tritone substitute is an equal-temperament symmetry:
! V7 and flat-II7 share their third and seventh enhar-
! monically. In just intonation the sharing is approximate
! and substitution-cost measures it, the same accounting
! as the enharmonic-reinterpretation cost of extension 4:
! the largest cents distance between enharmonically paired
! tones of the two chords. Which spelling sounds, and
! where it resolves, decides which chord it is.
USING: accessors arrays assocs combinators kernel locals
       math math.order music.notation.accompaniment
       music.notation.model music.notation.tuning
       sequences ;
IN: music.notation.reharmonize

<PRIVATE

:: (root-shift) ( root dstep dsemi -- pitch )
    root step>> dstep + root semi>> dsemi + spelled ;

:: (check-index) ( skeleton index -- chord )
    index 0 >= index skeleton length < and
    [ "reharmonize index out of range" throw ] unless
    index skeleton nth ;

:: (replace) ( skeleton index chords -- skeleton' )
    skeleton index head chords append
    skeleton index 1 + tail append ;

:: (dominant-of) ( chord beats -- chord' )
    chord root>> 4 7 (root-shift) dominant7-chord
    beats chord-beats ;

: (dominant-quality?) ( quality -- ? )
    { "dominant7" "dominant9" "dominant13"
      "dominant-flat9" "dominant-sharp11" } member? ;

:: (substitute-chord) ( chord -- chord' )
    chord quality>> (dominant-quality?)
    [ "tritone substitute needs a dominant quality" throw ]
    unless
    chord root>> -3 -6 (root-shift)
    chord quality>> <harmony-chord>
    chord beats>> chord-beats ;

! Cents distance between two ratios, octave-blind:
! 2/1 is 0, 81/80 is about 21.5 either way round.
:: (cents-distance) ( ratio1 ratio2 -- cents )
    ratio1 ratio2 / ratio-cents abs 1200 mod :> cents
    cents 1200 cents - min ;

PRIVATE>

! insert-secondary-dominant: V7 of the chord at index,
! inserted before it on half its beats. The target keeps
! the other half, so the skeleton's total is unchanged.
:: insert-secondary-dominant ( skeleton index -- skeleton' )
    skeleton index (check-index) :> target
    target beats>> 2 / :> half
    skeleton index
    target half (dominant-of)
    target clone half >>beats 2array (replace) ;

! ii-v-ize: ii7-V7 of the chord at index inserted before
! it, a quarter of its beats each; the target keeps half.
! Before a tonic this is the ii-V-I of jazz practice;
! before any chord it tonicizes that chord.
:: ii-v-ize ( skeleton index -- skeleton' )
    skeleton index (check-index) :> target
    target beats>> 4 / :> quarter
    target root>> 1 2 (root-shift) minor7-chord
    quarter chord-beats :> ii
    target quarter 2 * (dominant-of) :> v
    skeleton index
    ii v target clone target beats>> 2 / >>beats 3array
    (replace) ;

! tritone-substitute: a dominant-quality chord replaced
! by the dominant a diminished fifth below (V7 -> flat-
! II7), same quality and beats. Spelling moves with the
! root, so the substitute's third is the original's
! seventh respelled, not the same pitch.
:: tritone-substitute ( skeleton index -- skeleton' )
    skeleton index (check-index) (substitute-chord) :> sub
    skeleton index sub 1array (replace) ;

! substitution-cost: the largest cents distance between
! enharmonically paired tones (same semi mod 12) of a
! dominant chord and its tritone substitute, under the
! current tonic/tuning context. Zero in equal tempera-
! ment; in just intonation it is the price of the
! symmetry, and it depends on the table and the anchor.
:: substitution-cost ( chord -- cents )
    chord chord-tones :> tones
    chord (substitute-chord) chord-tones :> sub-tones
    tones [| tone |
        sub-tones [ semi>> 12 floored-mod
            tone semi>> 12 floored-mod = ] filter
        [ ratio>> tone ratio>> (cents-distance) ] map
    ] map concat dup empty? [ drop 0 ] [ supremum ] if ;

! borrow-substitute: modal interchange in its narrowest
! form, the same root with the parallel mode's quality
! (IV -> iv, I -> i, and back; seventh and ninth
! qualities likewise). Other qualities throw: borrowing
! a dominant or a diminished chord is a different move.
:: borrow-substitute ( skeleton index -- skeleton' )
    skeleton index (check-index) :> target
    target quality>> H{
        { "major" "minor" } { "minor" "major" }
        { "major7" "minor7" } { "minor7" "major7" }
        { "major9" "minor9" } { "minor9" "major9" }
    } at dup [ "quality cannot be borrowed" throw ] unless
    :> quality
    skeleton index
    target root>> quality <harmony-chord>
    target beats>> chord-beats 1array (replace) ;

! shuttle: a two-chord modal shuttle of the given mode,
! each chord the given beats, roots spelled from the
! tonic. The colour degree is what makes the mode audible:
! dorian i-IV (raised 6 in the IV chord), mixolydian
! I-flat-VII (lowered 7), aeolian i-flat-VI, lydian I-II
! (raised 4). Under the septimal table the flat-VII root
! is 7/4, so the mixolydian shuttle closes more tightly
! than in equal temperament.
: shuttle-modes ( -- modes )
    { "dorian" "mixolydian" "aeolian" "lydian" } ;

:: (shuttle-spec) ( mode -- spec )
    mode H{
        { "dorian" { "minor" { 3 5 } "major" } }
        { "mixolydian" { "major" { 6 10 } "major" } }
        { "aeolian" { "minor" { 5 8 } "major" } }
        { "lydian" { "major" { 1 2 } "major" } }
    } at dup [ "unknown shuttle mode" throw ] unless ;

:: shuttle ( tonic mode beats -- skeleton )
    mode (shuttle-spec) first3 :> q2 :> offset :> q1
    tonic [
        tonic q1 <harmony-chord> beats chord-beats
        tonic offset first offset second (root-shift)
        q2 <harmony-chord> beats chord-beats 2array
    ] with-tonic ;
