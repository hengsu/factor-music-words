! Factor Music Words -- non-chord-tone motion.
!
! The question this vocabulary answers: a pitch that is
! not a chord tone -- how did it arrive, and how does it
! leave? Following Open Music Theory v2 (section on
! non-chord tones), classification is of the motion, not
! of the pitch: approach and departure (step, leap, or
! stationary, with direction) plus metric accent give
! passing tone PT, neighbour NT, appoggiatura APP,
! escape tone ESC, suspension SUS, retardation RET,
! anticipation ANT and pedal PED. The same pitch is a
! PT in one context and a SUS in another. APP also
! covers the unaccented leap-step shape (the incomplete
! neighbour); accented? is what separates the two
! readings, and a PT may likewise be accented.
!
! This vocabulary depends on the model only, so both
! roman (which discounts classified decorations in
! candidate scoring and names them in the residue) and
! harmony (unresolved suspension / appoggiatura
! findings) can use it without a cycle. It does not
! decide what the chord is: classify-nonchord reads
! motion alone, segment-tone attaches a segment's
! neighbours, and nonchord-decorates? checks the
! motion's endpoints against a caller-supplied chord.
! score-decorations takes the chord at each onset as a
! quotation for callers that already know the harmony.
!
! Accent is metric position, not dynamics: a note
! starting on a beat of the time signature (any beat,
! so beat 2 of 3/4 counts) is accented, a subdivision
! is not. The pickup bar's beat 0 therefore reads as
! accented; that is a stated limitation. Segments are
! read in written order like harmony and roman: repeat
! sections contribute body plus last alternative once,
! jumps are not expanded, grace and cue notes do not
! sound, ties merge. A chord voice's melodic line is
! ambiguous, so when several pitches share the
! neighbouring onset only a same-pitch neighbour
! (preparation, pedal, anticipation) is trusted; other
! approaches and departures read as absent.
!
! The ratio model adds one datum equal temperament
! cannot state: resolution-ratio, the exact ratio from
! the decoration to its departure pitch (9/8 for a
! whole-step resolution under one tuning table, 10/9
! under another), so a 4-3 suspension's pull is a
! number, not just a figure.
USING: accessors arrays ascii assocs combinators formatting
       hashtables kernel locals make math math.functions
       math.order math.parser music.notation.model
       sequences sorting strings vectors ;
IN: music.notation.nonchord

! One sounding written pitch: onset/end in quarter-note
! beats from the score start, bar 1-based, beat the
! offset inside the bar, voice the score-voices index,
! time the time signature in force at its bar.
TUPLE: nonchord-segment onset end pitch bar beat voice
       time fermata? ;

! One classified decoration. kind is "PT", "NT", "APP",
! "ESC", "SUS", "RET", "ANT" or "PED"; bar/beat/onset
! locate the slice where the pitch is non-chord (for a
! held suspension that is later than the segment onset);
! prev/next are the neighbouring pitches in the voice
! (f when absent or not contiguous); resolution-ratio
! is next.ratio / pitch.ratio, f when there is no next.
TUPLE: nonchord-tone kind accented? voice bar beat onset
       duration pitch prev next resolution-ratio ;

CONSTANT: nonchord-kinds
    { "PT" "NT" "APP" "ESC" "SUS" "RET" "ANT" "PED" }

CONSTANT: (kind-ja)
    H{ { "PT" "経過音" } { "NT" "刺繍音" }
       { "APP" "倚音" } { "ESC" "逸音" }
       { "SUS" "掛留音" } { "RET" "遅延音" }
       { "ANT" "先行音" } { "PED" "保続音" } }

: nonchord-kind-ja ( kind -- string )
    (kind-ja) at dup [ "unknown non-chord kind" throw ]
    unless ;

! accented-beat?: is this offset inside the bar on a
! beat of the time signature? The beat unit is
! 4/denominator quarter notes (an eighth in 6/8).
:: accented-beat? ( beat time -- ? )
    time [ { 4 4 } ] unless* second 4 swap / :> unit
    beat unit / integer? ;

<PRIVATE

! --- motion classification ---

: (sign) ( n -- -1/0/1 )
    dup 0 > [ drop 1 ] [ 0 < -1 0 ? ] if ;

! Motion from one pitch to the next: class "same",
! "step" or "leap" and direction by semitone (by step
! when the semitone does not move, an enharmonic step).
! A chromatic semitone (F to F-sharp) is a step; an
! augmented second (F to G-sharp) is a leap.
:: (motion) ( from to -- class direction )
    to step>> from step>> - :> dstep
    to semi>> from semi>> - :> dsemi
    {
        { [ dstep 0 = dsemi 0 = and ] [ "same" 0 ] }
        { [ dstep abs 1 = dsemi abs 2 <= and ]
          [ "step" dsemi 0 = dstep dsemi ? (sign) ] }
        { [ dstep 0 = dsemi abs 1 = and ]
          [ "step" dsemi (sign) ] }
        [ "leap" dsemi (sign) ]
    } cond ;

PRIVATE>

! classify-nonchord: the kind for a pitch approached
! from prev (f at a phrase start or after a rest) and
! left to next (f at the end), or f when the motion is
! no recognised decoration (leap in and leap out, a
! step in with a same-direction leap out, no approach).
! A stationary approach with a leap or absent departure
! is an unresolved SUS when accented, a PED fragment
! when not; a leap approach with no departure is an
! unresolved APP when accented.
:: classify-nonchord ( prev pitch next accented? -- kind/f )
    prev [ prev pitch (motion) ] [ f 0 ] if
    :> in-dir :> in-class
    next [ pitch next (motion) ] [ f 0 ] if
    :> out-dir :> out-class
    in-class "same" = :> in-same?
    out-class "same" = :> out-same?
    in-class "step" = :> in-step?
    out-class "step" = :> out-step?
    in-class "leap" = :> in-leap?
    out-class "leap" = :> out-leap?
    {
        { [ in-same? out-same? and ] [ "PED" ] }
        { [ in-same? out-step? and out-dir -1 = and ]
          [ "SUS" ] }
        { [ in-same? out-step? and out-dir 1 = and ]
          [ "RET" ] }
        { [ in-same? ] [ accented? "SUS" "PED" ? ] }
        { [ out-same? in-class f = not and ] [ "ANT" ] }
        { [ in-step? out-step? and in-dir out-dir = and ]
          [ "PT" ] }
        { [ in-step? out-step? and ] [ "NT" ] }
        { [ in-leap? out-step? and ] [ "APP" ] }
        { [ in-leap? out-class f = and accented? and ]
          [ "APP" ] }
        { [ in-step? out-leap? and
            in-dir out-dir = not and ]
          [ "ESC" ] }
        [ f ]
    } cond ;

<PRIVATE

! --- score walking (written order, as harmony) ---

TUPLE: walk onset segments pending voice time ;

:: <walk> ( voice time -- walk )
    0 V{ } clone H{ } clone voice time walk boa ;

: (beats) ( event mult -- beats )
    [ duration>> 4 * ] dip * ;

! Record one pitch, merging a tie continuation into the
! pending segment of the same spelling.
:: (sound) ( walk pitch beats tied? fermata? bar beat -- )
    pitch step>> pitch semi>> 2array :> key
    key walk pending>> at [
        :> index
        index walk segments>> nth :> segment
        walk onset>> beats + segment end<<
        segment fermata?>> fermata? or segment fermata?<<
        key walk pending>> delete-at
        tied? [ index key walk pending>> set-at ] when
    ] [
        walk onset>> walk onset>> beats + pitch bar beat
        walk voice>> walk time>> fermata?
        nonchord-segment boa walk segments>> push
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
          [ walk event pitch>> event mult (beats)
            event marks>> "tie" has-mark?
            event marks>> "fermata" has-mark?
            bar walk onset>> bar-start - (sound)
            walk dup onset>> event mult (beats) + >>onset
            drop ] }
        { [ event chord-event? ]
          [ event heads>> [| head |
                walk head pitch>> event mult (beats)
                head marks>> "tie" has-mark?
                event marks>> "tie" has-mark? or
                event marks>> "fermata" has-mark?
                head marks>> "fermata" has-mark? or
                bar walk onset>> bar-start - (sound)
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

:: (voice-segments) ( voice index time -- segments )
    index time <walk> :> walk
    voice bars>> [| bar index |
        bar bar-time [ walk time<< ] when*
        walk bar events>> 1 index 1 + walk onset>>
        (walk-events)
    ] each-index
    walk segments>> >array ;

PRIVATE>

! score-nonchord-segments: every sounding pitch of the
! score as a nonchord-segment, ties merged, in written
! order per voice (voices in score-voices order).
:: score-nonchord-segments ( score -- segments )
    score score-voices [| voice index |
        voice index score time>> (voice-segments)
    ] map-index concat ;

<PRIVATE

:: (same-pitch?) ( pitch pitch' -- ? )
    pitch step>> pitch' step>> =
    pitch semi>> pitch' semi>> = and ;

! The neighbouring segment in the same voice ending at
! this onset (prev?) or starting at this end. Several
! candidates (a chord) trust only a same-pitch one.
:: (neighbour) ( segments segment prev? -- segment/f )
    segments [| other |
        other voice>> segment voice>> =
        prev? [ other end>> segment onset>> = ]
        [ other onset>> segment end>> = ] if and
        other segment = not and
    ] filter :> candidates
    candidates length 1 = [ candidates first ] [
        candidates
        [ pitch>> segment pitch>> (same-pitch?) ] filter
        dup length 1 = [ first ] [ drop f ] if
    ] if ;

:: (neighbour-pitch) ( segments segment prev? -- pitch/f )
    segments segment prev? (neighbour)
    [ pitch>> ] [ f ] if* ;

PRIVATE>

! segment-tone/at: classify one segment's motion, the
! tone located at the given bar/beat/onset slice (where
! the pitch is heard as non-chord; a held suspension's
! slice is after its onset). f when the motion is no
! recognised decoration. Whether the pitch is actually
! outside a chord is the caller's question.
:: segment-tone/at ( segments segment bar beat onset
                     accented? -- tone/f )
    ! A segment held over the slice onset arrived
    ! stationary: that is the suspension preparation.
    segment onset>> onset <
    [ segment pitch>> ]
    [ segments segment t (neighbour-pitch) ] if :> prev
    segments segment f (neighbour-pitch) :> next
    prev segment pitch>> next accented?
    classify-nonchord :> kind
    kind [
        kind accented? segment voice>> bar beat onset
        segment end>> segment onset>> -
        segment pitch>> prev next
        next [ next ratio>> segment pitch>> ratio>> / ]
        [ f ] if
        nonchord-tone boa
    ] [ f ] if ;

! segment-tone: segment-tone/at at the segment's own
! onset, accented by its beat in its time signature.
:: segment-tone ( segments segment -- tone/f )
    segments segment segment bar>> segment beat>>
    segment onset>>
    segment beat>> segment time>> accented-beat?
    segment-tone/at ;

<PRIVATE

: (pc) ( pitch -- pc )
    [ step>> 7 floored-mod ] [ semi>> 12 floored-mod ]
    bi 2array ;

:: (chord-tone?) ( pitch chord-pitches -- ? )
    pitch (pc) chord-pitches [ (pc) ] map member? ;

:: (endpoint?) ( pitch/f chord-pitches -- ? )
    pitch/f [ chord-pitches (chord-tone?) ] [ f ] if* ;

! Stepwise departure, chromatic semitone included: the
! resolution an APP, SUS or RET must actually make.
:: (resolves?) ( tone -- ? )
    tone next>> [
        tone pitch>> tone next>> (motion)
        drop "step" =
    ] [ f ] if ;

PRIVATE>

! nonchord-decorates?: does this tone decorate the
! given chord (its pitch classes as pitches, any
! octave)? The endpoint the figure resolves from or to
! must be a chord tone: PT either end (a double passing
! tone chains), NT/ESC/ANT the approach end, APP/SUS/
! RET the departure end, PED always (static through a
! foreign harmony). An unresolved APP or SUS therefore
! does not decorate: it is named, but earns no discount
! in roman scoring.
:: nonchord-decorates? ( tone chord-pitches -- ? )
    {
        { [ tone kind>> "PT" = ]
          [ tone prev>> chord-pitches (endpoint?)
            tone next>> chord-pitches (endpoint?) or ] }
        { [ tone kind>> { "NT" "ESC" "ANT" } member? ]
          [ tone prev>> chord-pitches (endpoint?) ] }
        { [ tone kind>> { "APP" "SUS" "RET" } member? ]
          [ tone (resolves?)
            tone next>> chord-pitches (endpoint?) and ] }
        { [ tone kind>> "PED" = ] [ t ] }
        [ f ]
    } cond ;

<PRIVATE

:: (pitch-name) ( pitch -- string )
    pitch pitch-letter >upper :> letter
    pitch pitch-alter :> alter
    pitch pitch-octave :> octave
    [ letter %
      alter 0 > [ alter <iota> [ drop "#" % ] each ] when
      alter 0 < [ alter neg <iota> [ drop "b" % ] each ]
      when
      octave number>string % ] "" make ;

PRIVATE>

! nonchord-tone-summary: one Japanese line naming the
! pitch, kind, accent and resolution ratio.
:: nonchord-tone-summary ( tone -- string )
    [ tone pitch>> (pitch-name) %
      "（" % tone kind>> nonchord-kind-ja % " " %
      tone kind>> %
      tone accented?>> "、強拍" "、弱拍" ? %
      tone next>> [
          "、" % tone next>> (pitch-name) % "へ解決 比" %
          tone resolution-ratio>> number>string %
      ] when
      "）" % ] "" make ;

! nonchord-summary: Japanese lines, one per tone with
! bar and beat, for notebook prose.
:: nonchord-summary ( tones -- string )
    [ tones [| tone |
          "第" % tone bar>> number>string % "小節 拍" %
          tone beat>> >float number>string % ": " %
          tone nonchord-tone-summary % "\n" %
      ] each ] "" make ;

<PRIVATE

:: (boundaries) ( segments -- seq )
    segments [ onset>> ] map sort
    { } [| kept elt |
        kept empty? [ t ] [ elt kept last = not ] if
        [ kept elt suffix ] [ kept ] if
    ] reduce ;

:: (active) ( segments onset -- seq )
    segments [| segment |
        segment onset>> onset <=
        onset segment end>> < and
    ] filter ;

PRIVATE>

! score-decorations: classified decorations of a score
! whose harmony the caller states as a quotation
! ( onset -- chord-pitches ). At each onset where a
! segment starts, active pitches outside the chord are
! classified; a segment is reported once, at the first
! onset where it is non-chord (a held suspension is
! reported where the harmony leaves it, not where it
! was prepared). Unclassified non-chord pitches are
! omitted; roman's residue names those.
:: score-decorations ( score quot -- tones )
    score score-nonchord-segments :> segments
    H{ } clone :> reported
    segments (boundaries) [| onset |
        segments [ onset>> onset = ] filter :> starters
        starters empty? [ { } ] [
            starters first :> starter
            onset quot call( onset -- pitches )
            :> chord-pitches
            segments onset (active) [| segment |
                segment pitch>> chord-pitches (chord-tone?)
                not
                segment reported key? not and [
                    segments segment starter bar>>
                    starter beat>> onset
                    starter beat>> starter time>>
                    accented-beat? segment-tone/at
                    dup [ t segment reported set-at ] when
                ] [ f ] if
            ] map sift
        ] if
    ] map concat ;
