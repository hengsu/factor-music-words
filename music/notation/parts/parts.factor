! Factor Music Words -- part extraction.
!
! Extracting one part from a full score into a standalone
! score that engraves and sounds on its own: the header
! (title, composer, opus, paper), tonic/mode (the written
! key), tuning, reference, meter and pickup carry over,
! the part name becomes the subtitle, and rest compression
! is switched on so consecutive whole-bar rests print as
! counted multi-measure rests in LilyPond. A transposing
! part stays at written pitch with its transposition
! declared, exactly as in the full score; sounding and
! MIDI still apply the interval, so the extracted part
! sounds at concert pitch like its voices did in the
! score.
!
! A part is a staff or a plain staff-group such as a piano
! grand staff; ensemble groups flatten into their parts,
! so a string quartet under one bracket is four parts.
! extract-part takes the part index, extract-part/named
! its name (declared with named in music.notation; an
! ensemble group name extracts the whole section with its
! grouping kept, and a staff inside a plain group can also
! be found by its own name and is then extracted alone). extract-staff-part takes a flattened staff index
! (score-staff-transpositions order), and
! extract-voice-part one voice of one staff -- the hymn
! style case, soprano out of a shared treble staff -- with
! an explicit part name (or f). A voice taken from a
! multi-voice staff gets neutral stems.
!
! Score-wide declarations survive extraction even when
! another part declared them: meter changes and jump
! signs (bar attributes), tempo marks (metronome,
! ritardando/accelerando spans, a tempo) and rehearsal
! marks are merged into the part's first voice at their
! bars, so the part keeps the performance plan, tempo
! line and rehearsal letters of the score. A rehearsal
! mark lands on the same event index of its bar when
! that event can carry it, else the bar's first
! note/chord/rest; a bar already carrying one (the
! declaring part itself) is left alone, and rest
! compression breaks at the marked rest.
! Extracting one voice also merges its staff's key and
! clef changes from the sibling voices. Key changes of
! other staves do not carry over: they belong to those
! staves' written keys.
!
! Cross-staff voices: extracting a whole staff-group
! keeps staff-change markers and the voices they move.
! Extracting a single staff or voice out of a group keeps
! the voice whole -- its notes all engrave on the origin
! staff -- and drops the staff-change markers, which
! would point outside the part; clef-change markers stay,
! so a passage written for the other staff may need its
! clef checked. A staff extracted from a transposing or
! named group inherits the group's transposition and name.
!
! Cue notes: extract-part-with-cues (and the named form)
! additionally fills the part's longer rests with another
! part's line, printed small (the cue mark), so the player
! can follow the entry. Rules: a rest span of at least a
! quarter note in the part's first voice is replaced when
! the cue part's first voice tiles exactly that span with
! its own events (boundaries aligned, at least one note or
! chord, no repeat-section); shorter rests and spans the
! cue line crosses stay rests. Cue copies keep only tie
! and grace marks, gain the cue mark, and the first cue
! note of a run is labeled with the cue part's name. Cue
! notes occupy their written time but do not sound in the
! part (sounding and MIDI skip them, LilyPond prints them
! small, MusicXML marks them <cue/>). They print at the
! pitch the part's player reads for the cue line's concert
! pitch: when the part and the cue part transpose
! differently, cue copies are transposed by the difference
! of the two intervals (spelling and ratio), so a violin
! cue in a B-flat clarinet part prints a tone higher. A
! far clef may still need the cue line checked by hand.
USING: accessors arrays assocs combinators kernel locals
       math music.notation.model sequences sets ;
IN: music.notation.parts

<PRIVATE

CONSTANT: tempo-mark-kinds
    { "metronome" "ritardando-start" "ritardando-end"
      "accelerando-start" "accelerando-end" "a-tempo" }

! { { staff effective-transposition inherited-name } ... }
! for every staff, flattened in score order.
DEFER: (located-staves)

:: (located-staves) ( item inherited-transposition inherited-name
                      -- located )
    item transposition>> inherited-transposition
    effective-transposition :> effective
    item ensemble-group? [ inherited-name ]
    [ item name>> inherited-name or ] if :> name
    item staff-group? [
        item staves>> [
            effective name (located-staves)
        ] map concat
    ] [ item effective name 3array 1array ] if ;

: (score-located-staves) ( score -- located )
    staves>> [ f f (located-staves) ] map concat ;

: (item-voices) ( item -- voices )
    dup staff-group?
    [ staves>> [ (item-voices) ] map concat ] [ voices>> ] if ;

:: (check-index) ( index seq what -- elt )
    index dup integer? [ 0 >= ] [ drop f ] if
    index seq length < and
    [ index seq nth ]
    [ what " index out of range" append throw ] if ;

! --- dropping staff-change markers (single-staff part) ---

DEFER: (strip-staff-changes)

:: (strip-staff-changes) ( events -- events' )
    events [ staff-change-marker? not ] filter [| event |
        {
            { [ event tuplet-group? ]
              [ event clone event events>>
                (strip-staff-changes) >>events ] }
            { [ event repeat-section? ]
              [ event clone
                event body>> (strip-staff-changes) >>body
                event alternatives>>
                [ (strip-staff-changes) ] map
                >>alternatives ] }
            [ event ]
        } cond
    ] map ;

: (voice-strip-staff-changes) ( voice -- voice' )
    dup bars>> [| bar |
        bar clone bar events>> (strip-staff-changes) >>events
    ] map swap stem>> voice-part boa ;

: (staff-strip-staff-changes) ( staff -- staff' )
    clone dup voices>>
    [ (voice-strip-staff-changes) ] map >>voices ;

! --- score-wide declarations merged into the part ---

! Meter changes by bar index, from every voice; a
! conflicting declaration at one bar is an error, as in
! the LilyPond projection.
:: (score-time-changes) ( score -- assoc )
    H{ } clone :> table
    score score-voices [| voice |
        voice bars>> [| bar index |
            bar bar-time :> time
            time [
                index table at :> existing
                existing [
                    existing time =
                    [ "conflicting time changes in score"
                      throw ] unless
                ] [ time index table set-at ] if
            ] when
        ] each-index
    ] each table ;

! Tempo marks by bar: { { bar kind value } ... } from the
! top-level events of every voice, first declaration of a
! kind at a bar winning. Marks inside repeat-sections or
! tuplets are not collected.
:: (score-tempo-marks) ( score -- triples )
    { } :> found!
    score score-voices [| voice |
        voice bars>> [| bar index |
            bar events>> [| event |
                event dup note-event? swap chord-event? or
                event rest-event? or [
                    event marks>>
                    [ kind>> tempo-mark-kinds member? ] filter
                    [| mark |
                        found [| triple |
                            triple first index =
                            triple second mark kind>> = and
                        ] any? [
                            found index mark kind>>
                            mark value>> 3array suffix found!
                        ] unless
                    ] each
                ] when
            ] each
        ] each-index
    ] each found ;

! Rehearsal marks by bar: { { bar event-index value } ... }
! from the top-level events of every voice, the first
! declaration at a bar winning. Marks inside
! repeat-sections or tuplets are not collected.
:: (score-rehearsal-marks) ( score -- triples )
    { } :> found!
    score score-voices [| voice |
        voice bars>> [| bar index |
            bar events>> [| event event-index |
                event dup note-event? swap chord-event? or
                event rest-event? or [
                    event marks>> "rehearsal" find-mark [
                        :> mark
                        found [ first index = ] any? [
                            found index event-index
                            mark value>> 3array suffix found!
                        ] unless
                    ] when*
                ] when
            ] each-index
        ] each-index
    ] each found ;

! Attach a rehearsal mark to the event-index-th event of
! a bar when it is a note/chord/rest, else to the first
! such event; a bar without one keeps no mark.
:: (bar-with-rehearsal-mark) ( bar event-index value -- bar' )
    event-index :> index!
    index bar events>> ?nth :> target
    target dup note-event? swap chord-event? or
    target rest-event? or not [
        bar events>> [| event |
            event dup note-event? swap chord-event? or
            event rest-event? or
        ] find drop index!
    ] when
    index [
        bar events>> [| event event-index |
            event-index index = [
                event clone event marks>>
                "rehearsal" value f mark boa suffix >>marks
            ] [ event ] if
        ] map-index :> events
        bar clone events >>events
    ] [ bar ] if ;

! Attach a tempo mark to the first note/chord/rest of a
! bar; a bar without one (empty, or a repeat-section
! alone) keeps no mark.
:: (bar-with-tempo-mark) ( bar kind value -- bar' )
    f :> done!
    bar events>> [| event |
        done not
        event dup note-event? swap chord-event? or
        event rest-event? or and [
            t done!
            event clone event marks>>
            kind value f mark boa suffix >>marks
        ] [ event ] if
    ] map :> events
    bar clone events >>events ;

! Merge meter changes, jump signs and tempo marks into
! one voice at their bars. Declarations the voice already
! carries stay; a meter change the voice contradicts is
! an error.
:: (merge-score-declarations) ( voice score -- voice' )
    score (score-time-changes) :> times
    score score-jump-markers :> jumps
    score (score-tempo-marks) :> tempos
    score (score-rehearsal-marks) :> rehearsals
    voice bars>> [| bar index |
        bar :> bar'!
        index times at :> time
        time [
            bar' bar-time :> own
            own [
                own time =
                [ "conflicting time changes in score"
                  throw ] unless
            ] [ bar' time bar-with-time bar'! ] if
        ] when
        jumps [ second index = ] filter [ first ] map
        [| kind |
            kind bar' bar-jump-markers member? [
                bar' kind bar-with-jump-marker bar'!
            ] unless
        ] each
        rehearsals [ first index = ] filter [| triple |
            bar' events>> [| event |
                event dup note-event? swap chord-event? or
                event rest-event? or [
                    event marks>> "rehearsal" has-mark?
                ] [ f ] if
            ] any? [
                bar' triple second triple third
                (bar-with-rehearsal-mark) bar'!
            ] unless
        ] each
        tempos [ first index = ] filter [| triple |
            bar' events>> [| event |
                event dup note-event? swap chord-event? or
                event rest-event? or [
                    event marks>> triple second has-mark?
                ] [ f ] if
            ] any? [
                bar' triple second triple third
                (bar-with-tempo-mark) bar'!
            ] unless
        ] each
        bar'
    ] map-index voice stem>> voice-part boa ;

! Replace the first voice of an item with its merged form.
DEFER: (item-merge-first-voice)

:: (item-merge-first-voice) ( item score -- item' )
    item staff-group? [
        item clone item staves>> dup empty? [ ] [
            dup first score (item-merge-first-voice)
            swap rest swap prefix
        ] if >>staves
    ] [
        item clone item voices>> dup empty? [ ] [
            dup first score (merge-score-declarations)
            swap rest swap prefix
        ] if >>voices
    ] if ;

! Key and clef changes declared by sibling voices of one
! staff, merged into the extracted voice by bar index.
:: (merge-staff-declarations) ( voice staff -- voice' )
    voice bars>> [| bar index |
        bar :> bar'!
        staff voices>> [| sibling |
            index sibling bars>> ?nth [
                dup bar-key :> key
                key bar' bar-key not and [
                    bar' key bar-with-key bar'!
                ] when
                bar-clef :> clef
                clef bar' bar-clef not and [
                    bar' clef bar-with-clef bar'!
                ] when
            ] when*
        ] each
        bar'
    ] map-index voice stem>> voice-part boa ;

! Pad a voice with whole-bar rests to the score's bar
! count, so a part whose last written bar precedes the
! final jump sign or meter change still carries them
! (the merge below then lands on the padded bars). The
! meter in force at each padded bar gives the rest
! duration.
:: (pad-voice) ( voice score bar-count -- voice' )
    voice bars>> length bar-count >= [ voice ] [
        score (score-time-changes) :> changes
        score time>> { 4 4 } or :> time!
        bar-count <iota> [| index |
            index changes at [ time! ] when*
            index voice bars>> length >= [
                time time-signature-duration { } rest-event
                boa 1array f bar boa
            ] [ f ] if
        ] map sift :> padding
        voice bars>> padding append voice stem>>
        voice-part boa
    ] if ;

DEFER: (pad-item)

:: (pad-item) ( item score bar-count -- item' )
    item staff-group? [
        item clone item staves>>
        [ score bar-count (pad-item) ] map >>staves
    ] [
        item clone item voices>>
        [ score bar-count (pad-voice) ] map >>voices
    ] if ;

! The standalone part score: header and context from the
! full score, one item padded to the score's bar count,
! part name as subtitle, rest compression on.
:: (part-score) ( score item name -- score' )
    score score-voices [ bars>> length ] map
    dup empty? [ drop 0 ] [ supremum ] if :> bar-count
    score clone
    item score bar-count (pad-item)
    score (item-merge-first-voice) 1array >>staves
    name [ name >>subtitle ] when
    t >>compress-rests? ;

! A staff taken out of its group: group transposition and
! name inherited, staff-change markers dropped.
:: (located-staff-part) ( score located -- score' )
    located first :> staff
    staff clone
    located second >>transposition
    staff name>> located third or >>name
    (staff-strip-staff-changes) :> item
    score item item name>> (part-score) ;

! { { item inherited-transposition } ... } for every part:
! staves and plain staff-groups, ensemble groups flattened
! (their transposition declaration inherited inward, their
! name not -- it names the section, not a part).
DEFER: (located-parts)

:: (located-parts) ( item inherited -- located )
    item ensemble-group? [
        item transposition>> inherited
        effective-transposition :> effective
        item staves>> [ effective (located-parts) ]
        map concat
    ] [ item inherited 2array 1array ] if ;

: (score-located-parts) ( score -- located )
    staves>> [ f (located-parts) ] map concat ;

! Every ensemble group of a score, outer before inner,
! with the transposition inherited from enclosing groups:
! { { group inherited } ... }.
DEFER: (located-ensembles)

:: (located-ensembles) ( item inherited -- located )
    item staff-group? [
        item transposition>> inherited
        effective-transposition :> effective
        item ensemble-group?
        [ item inherited 2array 1array ] [ { } ] if
        item staves>> [ effective (located-ensembles) ]
        map concat append
    ] [ { } ] if ;

: (score-located-ensembles) ( score -- located )
    staves>> [ f (located-ensembles) ] map concat ;

PRIVATE>

! The parts of a score: its staves and plain staff-groups
! in order, ensemble groups flattened into their parts.
! extract-part indexes this.
: score-parts ( score -- items )
    (score-located-parts) [ first ] map ;

! The part name of each part, f when unnamed.
: score-part-names ( score -- names )
    score-parts [ name>> ] map ;

! Extract one item as a standalone part score, under the
! transposition inherited from enclosing ensemble groups.
! A lone staff drops staff-change markers; a group (plain
! or ensemble section) keeps its structure and voices.
:: (extract-item) ( score item inherited -- score' )
    item clone
    item transposition>> inherited effective-transposition
    >>transposition :> item'
    item' staff? [ item' (staff-strip-staff-changes) ]
    [ item' ] if :> item''
    score item'' item name>> (part-score) ;

:: extract-part ( score index -- score' )
    index score (score-located-parts) "part" (check-index)
    :> located
    score located first located second (extract-item) ;

! Extract a part by name: a part of that name wins; else
! an ensemble group of that name extracts as a whole
! section (grouping kept); else a staff of that name
! inside a plain group is extracted alone (inheriting the
! group's transposition). No match, or several at the
! same level, throws.
:: extract-part/named ( score name -- score' )
    score (score-located-parts)
    [ first name>> name = ] filter :> parts
    parts length 1 = [
        score parts first first parts first second
        (extract-item)
    ] [
        parts empty? [
            score (score-located-ensembles)
            [ first name>> name = ] filter :> sections
            sections length 1 = [
                score sections first first
                sections first second (extract-item)
            ] [
                sections empty? [
                    score (score-located-staves)
                    [ first name>> name = ] filter :> located
                    located length 1 = [
                        score located first
                        (located-staff-part)
                    ] [
                        located empty?
                        "no part named "
                        "several staves named " ?
                        name append throw
                    ] if
                ] [
                    "several ensemble groups named "
                    name append throw
                ] if
            ] if
        ] [
            "several parts named " name append throw
        ] if
    ] if ;

! Extract the flattened staff at staff-index (groups
! flattened in score order) as a standalone part.
:: extract-staff-part ( score staff-index -- score' )
    staff-index score (score-located-staves) "staff"
    (check-index) :> located
    score located (located-staff-part) ;

! Extract one voice of one flattened staff as a part,
! named name (f keeps the staff or group name). The
! staff's key and clef changes merge in from its sibling
! voices; stems go neutral when the staff had several
! voices.
<PRIVATE

! --- cue notes ---

! Marks a cue copy keeps; everything else (dynamics,
! slurs, text, tempo) belongs to the cue part's own line.
CONSTANT: cue-keep-kinds { "tie" "grace" }

: (cue-marks) ( marks -- marks' )
    [ kind>> cue-keep-kinds member? ] filter
    "cue" f f mark boa suffix ;

DEFER: (cue-copy)

! One cue event: a copy carrying the cue mark. Rests stay
! rests (marks stripped), tuplets cue their contents,
! markers pass through.
:: (cue-copy) ( event iv -- event' )
    {
        { [ event note-event? ]
          [ event clone event pitch>> iv transpose >>pitch
            event marks>> (cue-marks) >>marks ] }
        { [ event chord-event? ]
          [ event clone
            event heads>> [| head |
                head clone head pitch>> iv transpose >>pitch
                head marks>>
                [ kind>> "tie" = ] filter >>marks
            ] map >>heads
            event marks>> (cue-marks) >>marks ] }
        { [ event rest-event? ]
          [ event clone { } >>marks ] }
        { [ event tuplet-group? ]
          [ event clone event events>>
            [ iv (cue-copy) ] map >>events ] }
        [ event ]
    } cond ;

! Drop tie marks from one event (a tie whose target lies
! outside the cue span would dangle).
:: (cue-untie) ( event -- event' )
    {
        { [ event note-event? ]
          [ event clone event marks>>
            [ kind>> "tie" = not ] filter >>marks ] }
        { [ event chord-event? ]
          [ event clone
            event heads>> [| head |
                head clone head marks>>
                [ kind>> "tie" = not ] filter >>marks
            ] map >>heads
            event marks>>
            [ kind>> "tie" = not ] filter >>marks ] }
        [ event ]
    } cond ;

! The cue events tiling [onset, onset+duration) of one
! bar, or f: boundaries must align exactly, the span must
! contain a note or chord, and no repeat-section may take
! part. Grace notes (duration 0) inside the span ride
! along.
:: (cue-span) ( cue-events onset duration iv -- events/f )
    onset duration + :> end
    0 :> cursor!
    { } :> picked!
    cue-events [| event |
        event event-duration :> dur
        cursor onset >= cursor dur + end <= and [
            picked event suffix picked!
        ] when
        cursor dur + cursor!
    ] each
    picked empty? [ f ] [
        picked first :> first-event
        ! onset of the first picked event, recomputed
        0 :> check!
        cue-events [| event |
            event first-event eq? [ check ] [
                check event event-duration + check! f
            ] if
        ] map sift first :> first-onset
        picked [ event-duration ] map sum :> total
        first-onset onset =
        total duration = and
        picked [ dup note-event? swap chord-event? or ]
        any? and
        picked [ repeat-section? ] any? not and
        [ picked [ iv (cue-copy) ] map :> copies
          copies last (cue-untie)
          copies length 1 - copies set-nth copies ]
        [ f ] if
    ] if ;

! Label the first cue note/chord with the cue part name.
:: (cue-label) ( events name -- events' )
    name [
        f :> done!
        events [| event |
            done not
            event dup note-event? swap chord-event? or and [
                t done!
                event clone event marks>>
                "text" name "above" mark boa suffix >>marks
            ] [ event ] if
        ] map
    ] [ events ] if ;

! One bar of the part with cue spans filled. Returns the
! bar and whether cues were inserted.
:: (bar-with-cues) ( bar cue-bar cue-name label? iv -- bar' cued? )
    0 :> onset!
    f :> cued!
    bar events>> [| event |
        event event-duration :> dur
        event rest-event? dur 1/4 >= and [
            cue-bar events>> onset dur iv (cue-span) :> span
            span [
                t cued!
                onset dur + onset!
                label? [ span cue-name (cue-label) ]
                [ span ] if :> filled
                ! A rehearsal mark on the replaced rest
                ! moves to the first cue event, so the
                ! part keeps its rehearsal letters.
                event marks>> "rehearsal" find-mark [
                    :> mark
                    filled [| cue-event index |
                        index 0 = [
                            cue-event clone
                            cue-event marks>> mark suffix
                            >>marks
                        ] [ cue-event ] if
                    ] map-index
                ] [ filled ] if*
            ] [ onset dur + onset! event 1array ] if
        ] [ onset dur + onset! event 1array ] if
    ] map concat :> events
    bar clone events >>events cued ;

! Replace the first voice of an item (through groups).
DEFER: (item-replace-first-voice)

:: (item-replace-first-voice) ( item voice -- item' )
    item staff-group? [
        item clone
        item staves>> first voice
        (item-replace-first-voice)
        1array item staves>> rest append >>staves
    ] [
        item clone
        voice 1array item voices>> rest append >>voices
    ] if ;

! Fill cue spans in the first voice of the part score
! from the first voice of the cue score, bar by bar. The
! name label appears on the first cue run and again after
! any bar without cues. A rehearsal mark on a replaced
! rest moves to the first cue event of the span.
! The interval cue copies move by so they print at the
! part's written pitch for the cue line's concert pitch:
! cue transposition minus part transposition (identity
! when a staff declares none).
:: (cue-interval) ( part cue -- iv )
    part score-staff-transpositions first second
    [ 0 0 1 interval boa ] unless* :> part-iv
    cue score-staff-transpositions first second
    [ 0 0 1 interval boa ] unless* :> cue-iv
    cue-iv dstep>> part-iv dstep>> -
    cue-iv dsemi>> part-iv dsemi>> -
    cue-iv ratio>> part-iv ratio>> / interval boa ;

:: (score-with-cues) ( part cue cue-name -- part' )
    part cue (cue-interval) :> iv
    part score-voices first :> voice
    cue score-voices first :> cue-voice
    f :> previous-cued!
    voice bars>> [| bar index |
        index cue-voice bars>> ?nth :> cue-bar
        cue-bar [
            bar cue-bar cue-name previous-cued not iv
            (bar-with-cues) :> cued :> bar'
            cued previous-cued!
            bar'
        ] [ bar ] if
    ] map-index voice stem>> voice-part boa :> voice'
    part clone
    part staves>> first voice' (item-replace-first-voice)
    1array part staves>> rest append >>staves ;

PRIVATE>

! Extract a part with cue notes from another part: index
! and cue-index are part indexes (score-parts order,
! through ensemble grouping). See the
! header for the generation rules.
:: extract-part-with-cues ( score index cue-index -- score' )
    score index extract-part :> part
    score cue-index extract-part :> cue
    part cue cue subtitle>> (score-with-cues) ;

! The named form: part and cue part by name.
:: extract-part/named-with-cues ( score name cue-name -- score' )
    score name extract-part/named :> part
    score cue-name extract-part/named :> cue
    part cue cue-name (score-with-cues) ;

:: extract-voice-part ( score staff-index voice-index name
                        -- score' )
    staff-index score (score-located-staves) "staff"
    (check-index) :> located
    located first :> staff
    voice-index staff voices>> "voice" (check-index)
    :> voice
    voice staff (merge-staff-declarations)
    (voice-strip-staff-changes) :> voice1!
    staff voices>> length 1 > [
        voice1 bars>> f voice-part boa voice1!
    ] when
    staff clone voice1 1array >>voices
    located second >>transposition
    name staff name>> or located third or :> part-name
    part-name >>name :> item
    score item part-name (part-score) ;
