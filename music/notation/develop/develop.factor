! Factor Music Words -- motive development candidates.
!
! Given a motive voice, generate the standard development
! moves (transposition, inversion, retrograde, augmentation,
! rhythm variants, sequence, imitation, fragmentation,
! ornament) as labeled candidates, measure each against a
! stated harmony and against the original, and rank them by
! a transparent penalty. The ranking is a sorting aid for
! the revision loop, not a judgment: every component is in
! the metrics tuple, and the formula is stated below.
USING: accessors arrays assocs combinators kernel locals
       make math math.functions math.order math.parser
       music.notation music.notation.analysis
       music.notation.forms music.notation.model
       music.notation.sounding music.notation.tuning
       sequences sorting strings ;
IN: music.notation.develop

! One candidate: label for display, kind the move family,
! voice the developed voice (for imitation, the answering
! voice), score a ready-to-engrave score holding the voice
! (both voices for imitation), metrics the measurements.
TUPLE: develop-candidate label kind voice score metrics ;

! Measurements. penalty is the ranking key, lower first:
!   ji-mean-cents + 2*range-excess + mean-leap
!   + 10*(1-contour) + 4*|beats/original-beats - 1|
!   - 5*exact-fraction
! ji-mean-cents is the duration-weighted mean deviation,
! in cents, of each candidate pitch class sounded against
! the harmony pitch classes (analysis sonority deviation).
! exact-fraction is the share of those sonorities that are
! an exact just triad or septimal seventh. range-excess is
! how many semitones the candidate range exceeds the
! original range. mean-leap is the mean absolute melodic
! interval in semitones. contour is the share of melodic
! direction signs matching the original, compared over the
! shorter sign sequence. errors/warnings are validate-score
! counts on the candidate score; candidates with errors
! are dropped from develop-candidates.
TUPLE: develop-metrics penalty ji-mean-cents exact-fraction
       range-semitones range-excess mean-leap contour beats
       errors warnings ;

! The penalty weights, named so the Space sync dump
! (tools/sync-space-data.py) reads one definition. The
! ji-mean-cents and mean-leap terms carry weight 1.
CONSTANT: develop-penalty-coefficients
    H{ { "range-excess" 2 } { "contour" 10 }
       { "length" 4 } { "exact-fraction" -5 } }

<PRIVATE

! --- pitch extraction ---

DEFER: (events-first-pitch)

:: (event-first-pitch) ( event -- pitch/f )
    {
        { [ event note-event? ] [ event pitch>> ] }
        { [ event chord-event? ]
          [ event heads>> dup empty?
            [ drop f ] [ first pitch>> ] if ] }
        { [ event tuplet-group? ]
          [ event events>> (events-first-pitch) ] }
        { [ event repeat-section? ]
          [ event body>> (events-first-pitch) ] }
        [ f ]
    } cond ;

: (events-first-pitch) ( events -- pitch/f )
    [ (event-first-pitch) ] map sift
    dup empty? [ drop f ] [ first ] if ;

: (voice-first-pitch) ( voice -- pitch/f )
    bars>> [ events>> (events-first-pitch) ] map sift
    dup empty? [ drop f ] [ first ] if ;

! Sounding pitches as semitone heights (cents/100), in
! onset order; chord heads appear as successive entries.
: (voice-heights) ( voice -- seq )
    >sounding [ second ratio-cents 100 / ] map ;

: (signs) ( heights -- seq )
    dup length 2 < [ drop { } ] [
        dup rest swap but-last
        [ - dup 0 > [ drop 1 ] [
            dup 0 < [ drop -1 ] [ drop 0 ] if ] if ]
        2map
    ] if ;

:: (contour) ( original candidate -- fraction )
    original (voice-heights) (signs) :> a
    candidate (voice-heights) (signs) :> b
    a length b length min :> n
    n zero? [ 1 ] [
        n <iota> [| i | i a nth i b nth = ] count n /
    ] if ;

:: (range) ( voice -- semitones )
    voice (voice-heights) :> heights
    heights empty? [ 0 ]
    [ heights supremum heights infimum - ] if ;

:: (mean-leap) ( voice -- semitones )
    voice (voice-heights) :> heights
    heights length 2 < [ 0 ] [
        heights rest heights but-last
        [ - abs ] 2map dup sum swap length /
    ] if ;

! --- just-intonation fit against a harmony ---

DEFER: (octave-reduce)

:: (octave-reduce) ( ratio -- ratio' )
    {
        { [ ratio 2 >= ] [ ratio 2 / (octave-reduce) ] }
        { [ ratio 1 < ] [ ratio 2 * (octave-reduce) ] }
        [ ratio ]
    } cond ;

: (dedupe) ( seq -- seq' )
    { } [| kept elt |
        elt kept member? [ kept ] [ kept elt suffix ] if
    ] reduce ;

:: (sonority-with) ( ratio harmony-ratios -- sonority )
    harmony-ratios ratio suffix
    [ (octave-reduce) ] map (dedupe) sort >array :> ratios
    0 1 ratios sonority boa ;

:: (exact-sonority?) ( sonority -- ? )
    sonority exact-triad?
    sonority exact-septimal-seventh? or ;

! Duration-weighted JI deviation and exact share of the
! candidate voice against the harmony pitches. With no
! harmony, both are 0: the ranking then rests on range,
! leap, contour and length alone.
:: (ji-fit) ( voice harmony -- mean-cents exact-fraction )
    harmony empty? [ 0 0 ] [
        harmony [ ratio>> ] map :> harmony-ratios
        voice >sounding :> events
        events empty? [ 0 0 ] [
            events [| event |
                event second harmony-ratios (sonority-with)
                :> son
                son sonority-mean-deviation event third *
                son (exact-sonority?) 1 0 ? event third *
                event third 3array
            ] map :> rows
            rows [ first ] map sum
            rows [ third ] map sum /
            rows [ second ] map sum
            rows [ third ] map sum / 2array
            first2
        ] if
    ] if ;

! --- candidate assembly ---

! Meter for the candidate score, from the motive's first
! bar total: 1 -> 4/4, 1/2 -> 2/4, 3/4 -> 3/4, 9/16 -> 9/16.
:: (voice-meter) ( voice -- time )
    voice bars>> dup empty? [ drop { 4 4 } ] [
        first bar-total :> total
        total 0 <= [ { 4 4 } ] [
            total numerator total denominator 2array
            dup second 1 = [ drop total 4 * >integer 4 2array ]
            [ dup second 2 = [
                drop total 4 * >integer 4 2array
              ] [ ] if ] if
        ] if
    ] if ;

:: (candidate-score) ( label voices meter -- score )
    voices treble-staff 1array <score>
    meter >>time label score-title ;

:: (metrics) ( voice voices harmony original meter label
               -- metrics score )
    voice harmony (ji-fit) :> exact :> ji
    voice (range) :> range
    original (range) :> original-range
    range original-range - 0 max :> excess
    voice (mean-leap) :> leap
    original voice (contour) :> contour
    voice voice-total-beats :> beats
    original voice-total-beats :> original-beats
    label voices meter (candidate-score) :> score
    score validate-score :> issues
    issues [ severity>> "error" = ] count :> errors
    issues [ severity>> "warning" = ] count :> warnings
    ji excess "range-excess" develop-penalty-coefficients at *
    + leap +
    contour 1 swap - "contour" develop-penalty-coefficients at *
    + original-beats 0 > [
        beats original-beats / 1 - abs
        "length" develop-penalty-coefficients at *
    ] [ 0 ] if +
    exact "exact-fraction" develop-penalty-coefficients at * +
    ji exact range excess leap contour beats errors warnings
    develop-metrics boa score ;

:: (candidate) ( label kind voice voices harmony original
                 meter -- candidate )
    voice voices harmony original meter label (metrics)
    :> score :> metrics
    label kind voice score metrics develop-candidate boa ;

! --- rhythm and ornament variants ---

! Dotted rhythm: within each bar, top-level events in
! even positions stretch by 3/2, odd positions shrink by
! 1/2, so a bar with an even event count keeps its total.
! Tuplets and repeats pass through untouched (and uncounted).
:: (dotted-event) ( event index long-first? -- event' )
    event note-event? event chord-event? or
    event rest-event? or [
        event clone
        event duration>>
        index even? long-first? = 3/2 1/2 ? * >>duration
    ] [ event clone ] if ;

:: (dotted-voice) ( voice long-first? -- voice' )
    voice bars>> [| bar |
        bar clone
        bar events>> [ long-first? (dotted-event) ]
        map-index >>events
    ] map voice stem>> voice-part boa ;

! Reverse dotted rhythm: the dotted pattern mirrored,
! short-long within each bar. A triplet-ized variant was
! tried first (augment-voice by 2/3) and dropped: scaled
! durations like a quarter times 2/3 are not writable
! standard values, so re-barring throws, and wrapping bars
! in a tuplet container breaks bar totals instead.

! Ornamented: a prall on the first note event.
:: (ornamented-voice) ( voice -- voice' )
    f :> done!
    voice bars>> [| bar |
        bar clone bar events>> [| event |
            done not event note-event? and [
                t done! event prall
            ] [ event clone ] if
        ] map >>events
    ] map voice stem>> voice-part boa ;

! Fragmentation: head is the first ceil(n/2) bars, tail
! the rest; a one-bar motive splits its events instead.
:: (fragment) ( voice head? -- voice' )
    voice bars>> :> bars
    bars length 1 > [
        bars length 1 + 2 /i :> cut
        head? [ bars cut head ] [ bars cut tail ] if
    ] [
        bars first events>> :> events
        events length 1 + 2 /i :> cut
        head? [ events cut head ] [ events cut tail ] if
        f bar boa 1array
    ] if voice stem>> voice-part boa ;

PRIVATE>

! develop-candidates: every development move applied to
! voice, measured against harmony (a sequence of pitches;
! empty for no harmonic reference), ranked by penalty
! ascending, ties by label. Candidates whose score fails
! validation with an error are dropped. The moves:
! original; diatonic transposition by -3..+4 steps except
! 0; strict transposition by fourth and fifth; strict and
! diatonic inversion about the first pitch; retrograde;
! strict and diatonic retrograde inversion; augmentation
! x2 and diminution /2; dotted and reverse-dotted rhythm;
! sequence up and down a step (three statements); imitation
! at the fifth and at the octave, entering one bar later
! (canon-notation, both voices in the score, the answer in
! the voice slot); head and tail fragments; prall ornament
! on the first note. A motive with no pitched note throws.
:: develop-candidates ( voice harmony -- candidates )
    voice (voice-first-pitch) :> axis
    axis [ "motive has no pitched note" throw ] unless
    voice (voice-meter) :> meter
    voice bars>> first bar-total 4 * :> bar-beats
    [
        "original" "original" voice voice 1array 4array ,
        { -3 -2 -1 1 2 3 4 } [| dstep |
            "degree " dstep 0 > "+" "" ? append
            dstep number>string append
            "transposition"
            voice dstep diatonic-transpose-voice
            dup 1array 4array ,
        ] each
        "strict fourth" "transposition"
        voice fourth-interval transpose-voice dup 1array 4array ,
        "strict fifth" "transposition"
        voice fifth-interval transpose-voice dup 1array 4array ,
        "inversion" "inversion"
        voice axis invert-voice dup 1array 4array ,
        "diatonic inversion" "inversion"
        voice axis step>> diatonic-invert-voice dup 1array 4array ,
        "retrograde" "retrograde"
        voice retrograde-voice dup 1array 4array ,
        "retrograde inversion" "retrograde"
        voice axis retrograde-invert-voice dup 1array 4array ,
        "diatonic retrograde inversion" "retrograde"
        voice axis step>> diatonic-retrograde-invert-voice
        dup 1array 4array ,
        "augmentation" "augmentation"
        voice 2 augment-voice dup 1array 4array ,
        "diminution" "augmentation"
        voice 1/2 diminish-voice dup 1array 4array ,
        "dotted rhythm" "rhythm"
        voice t (dotted-voice) dup 1array 4array ,
        "reverse dotted rhythm" "rhythm"
        voice f (dotted-voice) dup 1array 4array ,
        "sequence up" "sequence"
        voice 1 3 steps-diatonic-notation dup 1array 4array ,
        "sequence down" "sequence"
        voice -1 3 steps-diatonic-notation dup 1array 4array ,
        voice bar-beats fifth-interval 2 canon-notation
        :> canon-fifth
        "imitation at the fifth" "imitation"
        canon-fifth second canon-fifth 4array ,
        voice bar-beats octave-interval 2 canon-notation
        :> canon-octave
        "imitation at the octave" "imitation"
        canon-octave second canon-octave 4array ,
        "head fragment" "fragment"
        voice t (fragment) dup 1array 4array ,
        "tail fragment" "fragment"
        voice f (fragment) dup 1array 4array ,
        "ornamented" "ornament"
        voice (ornamented-voice) dup 1array 4array ,
    ] { } make
    [ first4 harmony voice meter (candidate) ] map
    [ metrics>> errors>> zero? ] filter
    [ dup metrics>> penalty>> swap label>> 2array ] sort-by ;

! motive-candidates: develop-candidates against the tonic
! triad built on the motive's first pitch (root, major
! third, fifth by strict interval), the quick authoring
! form when no harmony is at hand.
:: motive-candidates ( voice -- candidates )
    voice (voice-first-pitch) :> axis
    axis [ "motive has no pitched note" throw ] unless
    axis
    axis major-third-interval transpose
    axis fifth-interval transpose 3array
    voice swap develop-candidates ;

! develop-top: the n best-ranked candidates against
! harmony, for feeding the revision loop's variant blocks.
:: develop-top ( voice harmony n -- candidates )
    voice harmony develop-candidates n head ;

! candidate-penalty: the ranking key of a candidate.
: candidate-penalty ( candidate -- penalty )
    metrics>> penalty>> ;
