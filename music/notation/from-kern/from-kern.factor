! Factor Music Words -- Humdrum **kern to notation model.
!
! Reads a **kern score (with optional **dynam spines) into
! the canonical notation model: pitch spelling (letter
! repetition for octave, # / - / n accidentals including
! doubles, X forced accidentals, explicit naturals as
! forced), durations (reciprocal, dots, % fractions, breve
! 0), chords, rests (yy invisible rests as spacers, rest
! position letters dropped), grace notes (q; a grace chord
! splits into successive grace notes), ties, beams, slurs,
! phrases, articulations and ornaments with a model mark,
! spine splits/merges as voices on a staff (a multi-staff
! score becomes one PianoStaff group, staff 1 on top),
! pickup and dashed barlines (merged into the surrounding
! bar), key signature / key designation, meter, clef
! (bar-head changes as bar attributes, mid-bar as markers),
! tempo (*MM), ottava spans (kern encodes sounding pitch
! under 8va, as does the model), and **dynam dynamics and
! hairpins (< [ > ] ; parentheses are continuations).
! Non-standard durations group into tuplet-groups (1/24 as
! triplet sixteenths, 9/40 as a dotted-quarter quintuplet,
! and so on); non-standard dyadic rests split into
! standard rests (9/8 as dotted-half + dotted-quarter).
!
! Kern carries spelling, not ratios: ratios are re-derived
! with the triadic table anchored at the key designation's
! tonic (C when absent or empty), the from-musicxml
! convention. Use score-retune for equal / septimal / etc.
!
! Everything not carried is counted in the report assoc
! returned by kern>notation-score/report: tremolo spans
! (their notes are written out and sound), stem
! directions, partial beams, hidden signifiers, rest
! positions, generic ornaments/articulations, unknown
! interpretations and spine types, reference records other
! than COM/OTL/OPS, stray span ends, ties whose pitch is
! absent from both neighbouring slots (cross-voice ties),
! and padding spacers. Pedal and tempo words are not
! invented: a file without them imports without them.
USING: accessors arrays assocs combinators generalizations
       io.encodings.utf8 io.files kernel locals math
       math.functions math.order math.parser
       music.notation.model music.notation.tuning sequences
       sequences.generalizations sets sorting splitting
       strings vectors ;
IN: music.notation.from-kern

<PRIVATE

TUPLE: kern-state report spines segments dynam clefs ottavas
       tempos key-changes time-changes bar bar-starts time
       key tonic mode title composer opus staff-clefs
       next-id slice ;
TUPLE: kern-spine type staff segment cursor parent ;
TUPLE: kern-segment id staff events parent start end lane ;
TUPLE: kern-event onset bar event ;
TUPLE: kern-subtoken kind pitch duration grace? head-marks
       event-marks ;

:: (bump-by) ( state key n -- )
    state report>> :> report
    key report at 0 or n + key report set-at ;
:: (bump) ( state key -- ) state key 1 (bump-by) ;
:: (bump-named) ( state prefix name -- )
    state prefix name append (bump) ;

: (digit?) ( ch -- ? ) CHAR: 0 CHAR: 9 between? ;
:: (char-at) ( string i -- ch )
    i string length < [ i string nth ] [ 0 ] if ;
:: (letter-index) ( ch -- index/f )
    ch { { CHAR: c 0 } { CHAR: d 1 } { CHAR: e 2 }
         { CHAR: f 3 } { CHAR: g 4 } { CHAR: a 5 }
         { CHAR: b 6 } { CHAR: C 0 } { CHAR: D 1 }
         { CHAR: E 2 } { CHAR: F 3 } { CHAR: G 4 }
         { CHAR: A 5 } { CHAR: B 6 } } at ;

! Tonic pitch for a letter index and alter at octave 4,
! ratio from the C-anchored triadic table (the
! from-musicxml convention).
:: (tonic-pitch) ( letter alter -- pitch )
    letter 28 + :> step
    letter natural-semis nth alter + :> semi
    28 0 1 pitch boa
    [ triadic-tuning [ step semi spelled ] with-tuning ]
    with-tonic ;

! Duration at the head of a subtoken, after an optional
! grace q. Returns f and the index unchanged for a
! durationless subtoken (a chord continuation inherits).
:: (scan-duration) ( token i -- duration/f i' )
    i :> j!
    [ token j (char-at) (digit?) ] [ j 1 + j! ] while
    j i = [ f i ] [
        i j token subseq string>number :> recip
        recip 0 = [ 2 ] [ 1 recip / ] if :> duration!
        token j (char-at) CHAR: % = [
            j 1 + :> k!
            [ token k (char-at) (digit?) ] [ k 1 + k! ] while
            j 1 + k token subseq string>number
            recip / duration! k j!
        ] when
        0 :> dots!
        [ token j (char-at) CHAR: . = ]
        [ dots 1 + dots! j 1 + j! ] while
        dots 2^ 1 - duration * dots 2^ /
        duration + j
    ] if ;
PRIVATE>

<PRIVATE

! Signifier characters after pitch/rest. Returns
! { head-marks event-marks grace? }.
:: (signifier-marks) ( state string -- head event grace? )
    V{ } clone :> head V{ } clone :> event f :> grace?!
    string [| ch |
        ch {
            { CHAR: [ [ "tie" <mark> head push
                        state "tie-starts" (bump) ] }
            { CHAR: _ [ "tie" <mark> head push
                        state "tie-middles" (bump) ] }
            { CHAR: ] [ "tie" <mark> head push
                        state "tie-ends" (bump) ] }
            { CHAR: L [ "beam-start" <mark> event push
                        state "beam-starts" (bump) ] }
            { CHAR: J [ "beam-end" <mark> event push
                        state "beam-ends" (bump) ] }
            { CHAR: K [ state "partial-beams-dropped" (bump) ] }
            { CHAR: k [ state "partial-beams-dropped" (bump) ] }
            { CHAR: ( [ "slur-start" <mark> event push ] }
            { CHAR: ) [ "slur-end" <mark> event push ] }
            { CHAR: { [ "phrase-start" <mark> event push ] }
            { CHAR: } [ "phrase-end" <mark> event push ] }
            { CHAR: q [ t grace?! ] }
            { CHAR: Q [ t grace?!
                        "cue" <mark> event push ] }
            { CHAR: / [ state "stem-directions-dropped" (bump) ] }
            { CHAR: \\ [ state "stem-directions-dropped" (bump) ] }
            { CHAR: y [ state "hidden-signifiers-dropped" (bump) ] }
            { CHAR: X [ "forced-accidental" <mark> head push
                        state "forced-accidentals" (bump) ] }
            { CHAR: z [ "forced-accidental" <mark> head push
                        state "forced-accidentals" (bump) ] }
            { CHAR: ' [ "staccato" <mark> event push ] }
            { CHAR: ` [ "staccatissimo" <mark> event push ] }
            { CHAR: ^ [ "accent" <mark> event push ] }
            { CHAR: ~ [ "tenuto" <mark> event push ] }
            { CHAR: ; [ "fermata" <mark> event push ] }
            { CHAR: T [ "trill" <mark> event push ] }
            { CHAR: t [ "trill" <mark> event push ] }
            { CHAR: M [ "mordent" <mark> event push ] }
            { CHAR: m [ "mordent" <mark> event push ] }
            { CHAR: W [ "turn" <mark> event push ] }
            { CHAR: w [ "turn" <mark> event push ] }
            { CHAR: S [ "turn" <mark> event push ] }
            { CHAR: $ [ "turn" <mark> event push ] }
            { CHAR: : [ "arpeggio" <mark> event push ] }
            { CHAR: O [ state "generic-ornaments-dropped" (bump) ] }
            { CHAR: o [ state "generic-ornaments-dropped" (bump) ] }
            { CHAR: R [ state "generic-ornaments-dropped" (bump) ] }
            { CHAR: " [ state "generic-articulations-dropped"
                        (bump) ] }
            [ drop ]
        } case
    ] each
    head >array event >array grace? ;

:: (parse-subtoken) ( state token inherited -- sub/f )
    token empty? [ f ] [
    0 :> i!
    [ i token length <
      token i (char-at) "[_]" member? and ]
    [ i 1 + i! ] while
    token i (char-at) CHAR: q = [
        i 1 + i! ] when
    token i (scan-duration) :> i! :> duration!
    duration [ drop ] [ inherited duration! ] if*
    token i (char-at) CHAR: q = [
        i 1 + i! ] when
    i token length >= [ f ] [
    token i (char-at) CHAR: r = [
        i 1 + :> k!
        [ k token length <
          token k (char-at) (letter-index) and ]
        [ k 1 + k! ] while
        k i 1 + > [
            state "rest-positions-dropped" (bump) ] when
        token k tail :> rest-suffix
        0 i token subseq rest-suffix append :> signifiers!
        "yy" signifiers subseq? :> invisible?
        invisible? [
            signifiers "yy" "" replace signifiers! ] when
        state signifiers (signifier-marks)
        :> suffix-grace :> event-marks! :> head-marks!
        invisible? [
            event-marks "spacer" <mark> suffix event-marks!
            state "invisible-rests" (bump) ] when
        state "rests" (bump)
        "rest" f duration suffix-grace head-marks event-marks
        kern-subtoken boa
    ] [
        token i (char-at) :> letter
        letter (letter-index) :> letter-idx
        letter-idx [
            drop i :> k!
            [ k token length <
              token k (char-at) letter = and ]
            [ k 1 + k! ] while
            k i - :> reps
            letter CHAR: a >= [ 3 reps + ] [ 4 reps - ] if
            :> octave
            0 :> alter! f :> natural?!
            [ k token length <
              token k (char-at) "#-" member? and ]
            [ token k (char-at) CHAR: # =
              [ alter 1 + alter! ] [ alter 1 - alter! ] if
              k 1 + k! ] while
            k token length <
            token k (char-at) CHAR: n = and [
                t natural?! k 1 + k! ] when
            [ k token length <
              token k (char-at) "#-" member? and ]
            [ token k (char-at) CHAR: # =
              [ alter 1 + alter! ] [ alter 1 - alter! ] if
              k 1 + k! ] while
            0 i token subseq token k tail append
            :> signifiers!
            "yy" signifiers subseq? :> invisible?
            invisible? [
                signifiers "yy" "" replace signifiers! ] when
            state signifiers (signifier-marks)
            :> suffix-grace :> event-marks! :> head-marks!
            natural? [
                state "explicit-naturals" (bump)
                head-marks "forced-accidental" <mark>
                suffix head-marks! ] when
            invisible? [
                event-marks "cue" <mark> suffix event-marks!
                state "invisible-notes" (bump) ] when
            octave 7 * letter-idx + :> step
            step octave 4 - 12 *
            letter-idx natural-semis nth + alter +
            spelled :> pitch
            state "note-heads" (bump)
            "note" pitch duration suffix-grace
            head-marks event-marks kern-subtoken boa
        ] [
            state "unparsed-subtokens" (bump) f
        ] if*
    ] if
    ] if
    ] if ;

! One kern cell -> events and the advance (max non-grace
! duration; grace events have duration 0 in the model).
:: (parse-cell) ( state cell -- events advance )
    cell " " split [ empty? not ] filter :> subtokens
    f :> inherited!
    subtokens [| token |
        state token inherited (parse-subtoken) dup [
            dup duration>> inherited!
        ] when
    ] map sift :> subs
    subs [ grace?>> ] filter :> graces
    subs [ grace?>> not ] filter :> mains
    V{ } clone :> events
    graces length 1 > [
        state "grace-chords-split" (bump) ] when
    graces [| sub |
        sub kind>> "rest" = [
            sub duration>> sub event-marks>>
            "grace" <mark> suffix rest-event boa
        ] [
            sub pitch>> sub duration>>
            sub event-marks>> sub head-marks>> append
            "grace" <mark> suffix note-event boa
        ] if events push
        state "grace-notes" (bump)
    ] each
    mains [ kind>> "note" = ] filter :> notes
    mains [ kind>> "rest" = ] filter :> rests
    notes empty? not [
        notes first duration>> :> duration
        notes first event-marks>> :> marks!
        notes rest [ event-marks>> marks append marks! ] each
        notes length 1 = [
            notes first pitch>> duration
            marks notes first head-marks>> append
            note-event boa
        ] [
            notes [| sub |
                sub pitch>> sub head-marks>> note-head boa
            ] map duration marks chord-event boa
            state "chord-events" (bump)
        ] if events push
    ] when
    rests [| sub |
        sub duration>>
        sub event-marks>> sub head-marks>> append
        rest-event boa events push
    ] each
    mains [ duration>> ] map 0 [ max ] reduce :> advance
    events >array advance ;

:: (dynam-marks) ( state token -- marks )
    V{ } clone :> marks
    token " " split [ empty? not ] filter [| part |
        part {
            { "<" [ "cresc-start" <mark> marks push
                    state "hairpin-starts" (bump) ] }
            { "[" [ "cresc-end" <mark> marks push
                    state "hairpin-ends" (bump) ] }
            { ">" [ "dim-start" <mark> marks push
                    state "hairpin-starts" (bump) ] }
            { "]" [ "dim-end" <mark> marks push
                    state "hairpin-ends" (bump) ] }
            { "(" [ state "hairpin-continuations" (bump) ] }
            { ")" [ state "hairpin-continuations" (bump) ] }
            { "sf" [ "sfz" <mark> marks push
                     state "dynamics" (bump)
                     state "sf-mapped-to-sfz" (bump) ] }
            [ drop part { "pp" "p" "mp" "mf" "f" "ff" "sfz" }
              member? [
                  part <mark> marks push
                  state "dynamics" (bump)
              ] [
                  state "ignored-dynam-token-" part
                  (bump-named)
              ] if ]
        } case
    ] each
    marks >array ;

:: (reference-line) ( state line -- )
    line 3 tail ":" split1 :> value :> key
    value [ dup " " head? ] [ 1 tail ] while :> text
    key {
        { "COM" [ state text >>composer drop ] }
        { "OPS" [ state text >>opus drop ] }
        { "OTL" [ state text >>title drop ] }
        { "OTL@@EN" [ state text >>title drop ] }
        { "OTL@@FR" [ state title>> [
                          state text >>title drop
                      ] unless ] }
        [ drop state "reference-records-ignored" (bump) ]
    } case ;

! Key designation *G: / *a: / *e-: ; empty *X: is counted.
:: (key-designation) ( state token -- )
    token 1 tail ":" split first :> name
    name empty? name "X" = or [
        state "empty-key-designations" (bump)
    ] [
        name first (letter-index) :> letter
        letter [
            drop name first CHAR: a >= :> minor?
            0 :> alter!
            name rest [| ch |
                ch CHAR: # = [ alter 1 + alter! ] when
                ch CHAR: - = [ alter 1 - alter! ] when
            ] each
            letter alter (tonic-pitch) :> tonic
            state tonic >>tonic drop
            state minor? "minor" "major" ? >>mode drop
            tonic state mode>> key-signature boa
            state swap >>key drop
            state "key-designations" (bump)
        ] [
            state "unknown-key-designations" (bump)
        ] if*
    ] if ;
PRIVATE>

<PRIVATE

:: (new-segment) ( state staff-name parent start -- segment )
    state next-id>> :> id
    state id 1 + >>next-id drop
    id staff-name V{ } clone parent start f f
    kern-segment boa dup state segments>> push ;

:: (ensure-segment) ( state spine -- segment )
    spine segment>> [
    ] [
        spine staff>> [
            state "default-staff-assignments" (bump)
            state spines>> [ type>> "kern" = ] filter :> kerns
            kerns length spine kerns index -
            number>string spine swap >>staff drop
        ] unless
        state spine staff>> spine parent>> spine cursor>>
        (new-segment) dup spine swap >>segment drop
    ] if* ;

:: (close-segment) ( spine -- )
    spine segment>> [ :> segment
        segment end>> [
            drop
        ] [
            segment spine cursor>> >>end drop
        ] if*
        spine f >>segment drop
    ] when* ;

:: (fifths-tonic) ( fifths -- letter alter )
    fifths {
        { -7 [ 0 -1 ] } { -6 [ 4 -1 ] } { -5 [ 1 -1 ] }
        { -4 [ 5 -1 ] } { -3 [ 2 -1 ] } { -2 [ 6 -1 ] }
        { -1 [ 3 0 ] } { 0 [ 0 0 ] } { 1 [ 4 0 ] }
        { 2 [ 1 0 ] } { 3 [ 5 0 ] } { 4 [ 2 0 ] }
        { 5 [ 6 0 ] } { 6 [ 3 1 ] } { 7 [ 0 1 ] }
        [ drop 0 0 ]
    } case ;

:: (staff-one?) ( spine -- ? )
    spine staff>> dup [ "1" = ] [ drop t ] if ;

:: (interpretation-token) ( state spine token onset -- )
    { { [ spine type>> "dynam" =
          token "*staff" head? not and ] [ ] }
      { [ token "*" = ] [ ] }
      { [ token "*staff" head? ]
        [ token 6 tail "/" split first :> staff-name
          staff-name empty? not [
              spine staff-name >>staff drop ] when ] }
      { [ token "*clef" head? ]
        [ token 5 tail { { "G2" "treble" } { "F4" "bass" }
                          { "C3" "alto" } { "C4" "tenor" }
                          { "G1" "french" } { "F3" "baritone" }
                          { "C1" "soprano" } { "C2" "mezzosoprano" }
                          { "C5" "baritone" } } at :> clef
          clef [
              drop spine staff>> [
                  drop state spine (ensure-segment) :> segment
                  onset spine staff>> clef segment id>> 4 narray
                  state clefs>> push
                  state "clef-changes" (bump)
                  onset 0 = [
                      clef spine staff>>
                      state staff-clefs>> set-at ] when
              ] when*
          ] [
              state "unknown-clefs" (bump)
          ] if* ] }
      { [ token "*k[" head?
          spine (staff-one?) and ]
        [ token 3 tail "]" split first :> inside
          inside [ CHAR: # = ] count
          inside [ CHAR: - = ] count - :> fifths
          fifths (fifths-tonic) :> alter :> letter
          letter alter (tonic-pitch) :> tonic
          state mode>> "major" or :> mode
          tonic mode key-signature boa :> key
          state key>> [
              drop onset key 2array state key-changes>> push
          ] [
              state key >>key drop
              state tonic >>tonic drop
          ] if*
          state "key-signatures" (bump) ] }
      { [ token "*M" head? token "*MM" head? not and
          spine (staff-one?) and ]
        [ token 2 tail "/" split [ string>number ] map
          dup length 2 = [
              dup first2 2array :> time drop
              state time>> [
                  drop onset time 2array
                  state time-changes>> push
              ] [
                  state time >>time drop
              ] if*
              state "meters" (bump)
          ] [
              drop state "unknown-meters" (bump)
          ] if ] }
      { [ token "*k[" head? ] [ ] }
      { [ token "*M" head? token "*MM" head? not and ] [ ] }
      { [ token "*MM" head? ]
        [ token 3 tail string>number :> bpm
          bpm [
              drop onset { 1/4 bpm } "metronome" swap
              <mark-value> 2array state tempos>> push
              state "tempos" (bump)
          ] [
              state "unknown-tempos" (bump)
          ] if* ] }
      { [ token "*8va" = token "*8vb" = or ]
        [ state spine (ensure-segment) :> segment
          onset spine staff>>
          "ottava-start"
          segment id>> token "*8va" = 1 -1 ? 5 narray
          state ottavas>> push
          state "ottava-starts" (bump) ] }
      { [ token "*X8va" = token "*X8vb" = or ]
        [ state spine (ensure-segment) :> segment
          onset spine staff>> "ottava-end" segment id>> f
          5 narray state ottavas>> push
          state "ottava-ends" (bump) ] }
      { [ token "*tremolo" = ]
        [ state "tremolo-spans-dropped" (bump) ] }
      { [ token "*Xtremolo" = ]
        [ state "tremolo-ends" (bump) ] }
      { [ token "*I" head? ]
        [ state "instrument-interpretations" (bump) ] }
      { [ token "*X:" = ]
        [ state token (key-designation) ] }
      { [ token length 2 >= token 1 (char-at)
          (letter-index) and ":" token subseq? and ]
        [ state token (key-designation) ] }
      [ state "unknown-interpretations" (bump) ]
    } cond ;

:: (onset) ( state -- onset )
    state spines>> [ type>> "kern" = ] filter
    [ cursor>> ] map 0 [ max ] reduce ;

:: (interpretation-line) ( state cells -- )
    state spines>> >vector :> spines!
    0 :> i!
    [ i cells length < ] [
        i cells nth :> cell
        i spines length < [ i spines nth ] [ f ] if :> spine
        spine [
            cell "*^" = [
                state spine (ensure-segment) :> segment
                spine (close-segment)
                spine type>> spine staff>> f spine cursor>>
                segment id>> kern-spine boa :> new-spine
                new-spine i 1 + spines insert-nth spines!
                spine segment id>> >>parent drop
                state "spine-splits" (bump)
            ] [
            cell "*v" = [
                spine (close-segment)
                i 1 + cells length <
                i 1 + cells nth "*v" = and [
                    i 1 + spines nth (close-segment)
                    i 1 + spines remove-nth spines!
                    state "spine-merges" (bump)
                ] when
            ] [
            cell "*-" = [
                spine (close-segment)
                i spines remove-nth spines!
                i 1 - i!
                state "spine-terminators" (bump)
            ] [
                state spine cell state (onset)
                (interpretation-token)
            ] if ] if ] if
        ] when
        i 1 + i!
    ] while
    state spines >>spines drop ;

:: (barline-line) ( state cells -- )
    cells first "=-" head? [
        state "dashed-barlines-merged" (bump)
    ] [
        cells first "==" head? [
            state "final-barlines" (bump)
        ] [
            state "barlines" (bump)
        ] if
        state state bar>> 1 + >>bar drop
        state spines>> [ type>> "kern" = ] filter
        [ cursor>> ] map 0 [ max ] reduce
        state bar-starts>> push
    ] if ;

:: (kern-cell) ( state spine cell onset -- )
    state spine (ensure-segment) :> segment
    state tonic>> [ 28 0 1 pitch boa ] unless*
    [ triadic-tuning [ state cell (parse-cell) ]
      with-tuning ] with-tonic :> advance :> events
    events [| event |
        onset state bar>> event kern-event boa
        segment events>> push
    ] each
    spine onset advance + >>cursor drop ;

:: (data-line) ( state cells -- )
    state spines>> [| spine index |
        spine type>> "kern" =
        index cells length < and
        index cells nth "." = not and
        [ spine cursor>> ] [ 0 ] if
    ] map-index 0 [ max ] reduce
    state slice>> max :> onset
    state onset >>slice drop
    state spines>> [| spine index |
        index cells length < [ index cells nth ] [ "." ] if
        :> cell
        cell "." = [
            state "null-tokens" (bump)
        ] [
            spine type>> {
                { "kern" [ state spine cell spine cursor>> onset max (kern-cell) ] }
                { "dynam" [ state cell (dynam-marks)
                            dup empty? [
                                drop
                            ] [
                                onset swap 2array
                                state dynam>> push
                            ] if
                            state "dynam-tokens" (bump) ] }
                [ drop state "unsupported-spine-tokens" (bump) ]
            } case
        ] if
    ] each-index ;

:: (exclusive-line) ( state cells -- )
    cells [| cell |
        cell 2 tail :> type
        type { "kern" "dynam" } member? [
            type f f 0 f kern-spine boa state spines>> push
        ] [
            state "unsupported-spine-types" (bump)
            type f f 0 f kern-spine boa state spines>> push
        ] if
    ] each ;

:: (parse-lines) ( state string -- )
    string split-lines [| line |
        line empty? [
        ] [
        line "!!!" head? [
            state line (reference-line)
        ] [
        line "!!" head? [
            state "comments" (bump)
            line "!!LO:" head? [
                state "layout-comments" (bump) ] when
        ] [
        line "!" head? [
            state "comments" (bump)
        ] [
            line "\t" split :> cells
            cells first "**" head? [
                state cells (exclusive-line)
            ] [
            cells first "*" head? [
                state cells (interpretation-line)
            ] [
            cells first "=" head? [
                state cells (barline-line)
            ] [
                state cells (data-line)
            ] if ] if ] if
        ] if ] if ] if ] if
    ] each
    state spines>> [ (close-segment) ] each ;
PRIVATE>

<PRIVATE

:: (segment-end) ( segment -- end )
    segment end>> [
    ] [
        segment events>> [| wrapper |
            wrapper onset>> wrapper event>> duration>> +
        ] map segment start>> [ max ] reduce
        dup segment swap >>end drop
    ] if* ;

:: (assign-lanes) ( state -- lanes )
    H{ } clone :> lanes
    state segments>> [| a b |
        a start>> b start>> = [
            a id>> b id>> <
        ] [
            a start>> b start>> <
        ] if
    ] sort-with :> segments
    segments [| segment |
        segment staff>> lanes at [
        ] [
            V{ } clone dup segment staff>> lanes set-at
        ] if* :> staff-lanes
        segment parent>> [
            drop state segments>> [ id>> segment parent>> = ]
            find nip :> parent
            parent [ drop parent lane>> ] [ f ] if*
        ] [ f ] if* :> parent-lane!
        parent-lane [
            drop parent-lane staff-lanes nth dup empty? [
                drop
            ] [
                last (segment-end) segment start>> >
                [ f parent-lane! ] when
            ] if
        ] when*
        parent-lane [
            staff-lanes [| lane |
                lane empty? [
                    t
                ] [
                    lane last (segment-end)
                    segment start>> <=
                ] if
            ] find drop parent-lane!
        ] unless
        parent-lane [
            V{ } clone staff-lanes push
            staff-lanes length 1 - parent-lane!
        ] unless
        segment parent-lane >>lane drop
        segment parent-lane staff-lanes nth push
    ] each
    lanes ;

: (standard-duration?) ( duration -- ? )
    { 2 3/2 1 3/4 1/2 3/8 1/4 3/16 1/8 3/32 1/16
      3/64 1/32 3/128 1/64 } member? ;

:: (dyadic?) ( duration -- ? )
    duration denominator :> den!
    [ den even? den 1 > and ] [ den 2 /i den! ] while
    den 1 = ;

! Decomposition into standard durations, dotted values
! preferred (9/8 -> dotted-half + dotted-quarter), or f.
:: (standard-pieces) ( duration -- pieces/f )
    duration 0 <= duration (dyadic?) not or [ f ] [
        V{ } clone :> pieces!
        duration :> remaining!
        [ remaining 0 > pieces length 8 < and ] [
            remaining (standard-duration?)
            remaining 3/2 <= and [
                remaining pieces push 0 remaining!
            ] [
                { 3/2 3/4 3/8 3/16 3/32 3/64 3/128
                  1 1/2 1/4 1/8 1/16 1/32 1/64 }
                [ remaining <= ] find nip :> piece
                piece [
                    drop piece pieces push
                    remaining piece - remaining!
                ] [
                    0 remaining! f pieces!
                ] if*
            ] if
        ] while
        pieces [ drop remaining 0 =
                 [ pieces >array ] [ f ] if ] [ f ] if*
    ] if ;

! Written base, scale and label for a non-standard
! duration: 1/24 -> { 1/16 2/3 "3/2" }, 9/40 ->
! { 3/8 3/5 "5/3" }. Smallest label wins.
:: (tuplet-form) ( duration -- form/f )
    f :> best! f :> best-score!
    { 3/2 1 3/4 1/2 3/8 1/4 3/16 1/8 3/32 1/16
      3/64 1/32 } [| base |
        duration base / :> scale
        scale 1/2 >= scale 2 <= and [
            scale numerator scale denominator + :> score
            best-score [ score best-score < ] [ t ] if [
                base scale
                scale denominator number>string "/" append
                scale numerator number>string append
                3array best! score best-score!
            ] when
        ] when
    ] each
    best ;

:: (with-duration) ( event duration -- event' )
    event clone duration >>duration ;

:: (split-rest) ( state wrapper -- wrappers )
    wrapper event>> duration>> (standard-pieces) :> pieces
    state "rests-split" (bump)
    pieces [| piece index |
        wrapper onset>>
        pieces index head sum +
        wrapper bar>>
        piece index 0 = [ wrapper event>> marks>> ] [ { } ] if
        rest-event boa kern-event boa
    ] map-index ;

:: (split-note) ( state wrapper -- wrappers )
    wrapper event>> duration>> (standard-pieces) :> pieces
    state "notes-split-tied" (bump)
    pieces [| piece index |
        index pieces length 1 - < :> tie?
        wrapper event>> :> event
        event chord-event? [
            event heads>> [| head |
                head pitch>>
                index 0 = [ head marks>> ] [ { } ] if
                tie? [ "tie" <mark> suffix ] when
                note-head boa
            ] map piece
            index 0 = [ event marks>> ] [ { } ] if
            chord-event boa
        ] [
            event pitch>> piece
            index 0 = [ event marks>> ] [ { } ] if
            tie? [ "tie" <mark> suffix ] when
            note-event boa
        ] if :> new-event
        wrapper onset>> pieces index head sum +
        wrapper bar>> new-event kern-event boa
    ] map-index ;

! Group one bar's wrappers: tuplet runs of one
! non-standard duration, dyadic rests split, other
! non-standard notes split and tied.
:: (sounding-event?) ( event -- ? )
    event note-event? event chord-event? or
    event rest-event? or ;

:: (grace-event?) ( event -- ? )
    event marks>> [ kind>> "grace" = ] any? ;

:: (group-bar) ( state wrappers -- events )
    V{ } clone :> out
    0 :> i!
    [ i wrappers length < ] [
        i wrappers nth :> wrapper
        wrapper event>> (sounding-event?) [
            wrapper event>> (grace-event?) not
            wrapper event>> duration>> 0 > and
            wrapper event>> duration>>
            (standard-duration?) not and
        ] [ f ] if [
            wrapper event>> duration>> :> duration
            wrapper event>> rest-event?
            duration (standard-pieces) and [
                state wrapper (split-rest)
                [ event>> out push ] each
                i 1 + i!
            ] [
            duration (tuplet-form) :> form
            form [
                drop i 1 + :> j!
                [ j wrappers length <
                  [ j wrappers nth event>> duration>>
                    duration = ]
                  [ f ] if ]
                [ j 1 + j! ] while
                i j wrappers subseq :> run
                run length 1 > duration (dyadic?) not or [
                    run [| item |
                        item event>> form first
                        (with-duration)
                    ] map form second form third
                    tuplet-group boa out push
                    state "tuplet-groups" (bump)
                    state run length "tuplet-events"
                    swap (bump-by)
                    j i!
                ] [
                    wrapper event>> rest-event? [
                        state wrapper (split-rest)
                    ] [
                        state wrapper (split-note)
                    ] if [ event>> out push ] each
                    i 1 + i!
                ] if
            ] [
                wrapper event>> rest-event? [
                    state wrapper (split-rest)
                ] [
                    state wrapper (split-note)
                ] if [ event>> out push ] each
                i 1 + i!
            ] if*
            ] if
        ] [
            wrapper event>> out push
            i 1 + i!
        ] if
    ] while
    out >array ;

:: (add-marks) ( event marks -- event' )
    event clone dup marks>> marks append >>marks ;

:: (apply-at-onset) ( state wrappers onset marks count? -- )
    wrappers [| wrapper |
        wrapper event>> (grace-event?) not
        wrapper onset>> onset >= and
    ] find drop :> index
    index [
        drop index wrappers nth :> wrapper
        wrapper event>> marks (add-marks)
        wrapper swap >>event drop
    ] [
        count? [
            state "marks-without-target" (bump) ] when
    ] if* ;

:: (span-family) ( kind -- family/f start? )
    kind {
        { "cresc-start" [ "cresc" t ] }
        { "cresc-end" [ "cresc" f ] }
        { "dim-start" [ "dim" t ] }
        { "dim-end" [ "dim" f ] }
        { "slur-start" [ "slur" t ] }
        { "slur-end" [ "slur" f ] }
        { "phrase-start" [ "phrase" t ] }
        { "phrase-end" [ "phrase" f ] }
        { "beam-start" [ "beam" t ] }
        { "beam-end" [ "beam" f ] }
        { "ottava-start" [ "ottava" t ] }
        { "ottava-end" [ "ottava" f ] }
        [ drop f f ]
    } case ;

:: (dynamic-kind?) ( kind -- ? )
    kind { "pp" "p" "mp" "mf" "f" "ff" } member? ;

:: (sanitize-spans) ( state wrappers -- )
    H{ } clone :> open-counts
    wrappers [| wrapper |
        V{ } clone :> kept
        wrapper event>> marks>> [| mark |
            mark kind>> (dynamic-kind?) [
                { "cresc" "dim" } [| family |
                    family open-counts at 0 or 0 > [
                        family "-end" append <mark> kept push
                        0 family open-counts set-at
                        state "hairpins-closed-by-dynamic"
                        (bump)
                    ] when
                ] each
                mark kept push
            ] [
            mark kind>> (span-family) :> start? :> family
            family [
                drop family open-counts at 0 or :> count
                start? [
                    count 1 + family open-counts set-at
                    mark kept push
                ] [
                    count 0 > [
                        count 1 - family open-counts set-at
                        mark kept push
                    ] [
                        state "stray-span-ends-dropped" (bump)
                    ] if
                ] if
            ] [
                mark kept push
            ] if*
            ] if
        ] each
        wrapper event>> kept >array >>marks
        wrapper swap >>event drop
    ] each
    open-counts [| family count |
        count 0 > [
            wrappers [| wrapper |
                wrapper event>> (grace-event?) not
                wrapper event>> marks>>
                [ kind>> "spacer" = ] any? not and
            ] filter dup empty? [
                drop wrappers last
            ] [
                last
            ] if :> wrapper
            family "-end" append <mark> 1array :> marks
            count [ wrapper event>> marks (add-marks)
                    wrapper swap >>event drop
                    state "span-ends-synthesized"
                    (bump) ] times
        ] when
    ] assoc-each ;

:: (slot-pitches) ( event -- pitches )
    event chord-event? [
        event heads>> [ pitch>> ] map
    ] [
        event note-event? [ event pitch>> 1array ] [ { } ] if
    ] if ;

:: (same-pitch?) ( pitch pitches -- ? )
    pitches [| other |
        other step>> pitch step>> =
        other semi>> pitch semi>> = and
    ] any? ;

:: (tie-keep?) ( state pitch previous next -- ? )
    previous [ drop pitch previous (slot-pitches)
               (same-pitch?) ] [ f ] if* :> before?
    next [ drop pitch next (slot-pitches)
           (same-pitch?) ] [ f ] if* :> after?
    after? dup [
    ] [
        before? [
            state "tie-ends-absorbed" (bump)
        ] [
            state "tie-marks-dropped" (bump)
        ] if
    ] if ;

! A tie mark survives only with the same pitch in a
! neighbouring slot; cross-voice ties are dropped.
:: (sanitize-ties) ( state wrappers -- )
    wrappers [ event>> (grace-event?) not ] filter :> slots
    slots [| wrapper index |
        index 0 > [ index 1 - slots nth event>> ] [ f ] if
        :> previous
        index 1 + slots length <
        [ index 1 + slots nth event>> ] [ f ] if :> next
        wrapper event>> chord-event? [
            wrapper event>> heads>> [| head |
                head marks>> [| mark |
                    mark kind>> "tie" = [
                        state head pitch>> previous next
                        (tie-keep?)
                    ] [ t ] if
                ] filter head swap >>marks
            ] map wrapper event>> swap >>heads
            wrapper swap >>event drop
        ] [
        wrapper event>> note-event? [
            wrapper event>> marks>> [| mark |
                mark kind>> "tie" = [
                    state wrapper event>> pitch>> previous
                    next (tie-keep?)
                ] [ t ] if
            ] filter wrapper event>> swap >>marks
            wrapper swap >>event drop
        ] when ] if
    ] each-index ;
PRIVATE>

<PRIVATE

:: (bar-count) ( state -- n )
    "final-barlines" state report>> at 0 or 0 >
    [ state bar>> ] [ state bar>> 1 + ] if ;

:: (bar-start) ( state bar-index -- onset )
    bar-index state bar-starts>> nth ;
:: (bar-end) ( state bar-index -- onset )
    bar-index 1 + state bar-starts>> length <
    [ bar-index 1 + state bar-starts>> nth ]
    [ state segments>> [ (segment-end) ] map
      state bar-starts>> last [ max ] reduce ] if ;

:: (spacer-wrappers) ( state onset duration bar-index
                       -- wrappers )
    duration (standard-pieces) [ { duration } ] unless*
    :> pieces
    pieces [| piece index |
        onset pieces index head sum + bar-index
        piece "spacer" <mark> 1array rest-event boa
        kern-event boa
    ] map-index
    dup length 0 > [
        state "padding-spacers" (bump) ] when ;

:: (lane-wrappers) ( state lane -- wrappers )
    lane [ events>> ] map concat >vector :> raw
    raw [| a b |
        a onset>> b onset>> = [
            a event>> duration>> b event>> duration>> <
        ] [
            a onset>> b onset>> <
        ] if
    ] sort-with >vector :> sorted
    V{ } clone :> out
    state (bar-count) <iota> [| bar-index |
        state bar-index (bar-start) :> cursor!
        state bar-index (bar-end) :> bar-end
        sorted [ bar>> bar-index = ] filter [| wrapper |
            wrapper event>> (grace-event?) not [
                wrapper onset>> cursor > [
                    state cursor wrapper onset>> cursor -
                    bar-index (spacer-wrappers)
                    [ out push ] each
                ] when
                wrapper out push
                cursor wrapper onset>> wrapper event>>
                duration>> + max cursor!
            ] [
                wrapper out push
            ] if
        ] each
        bar-end cursor > [
            state cursor bar-end cursor - bar-index
            (spacer-wrappers) [ out push ] each
        ] when
    ] each
    out ;

:: (dedupe-clefs-ottavas) ( state -- )
    { } :> seen!
    state clefs>> [| entry |
        entry third entry first entry fourth 3array
        seen member? [
            state "duplicate-clef-changes" (bump) f
        ] [
            entry third entry first entry fourth 3array
            seen suffix seen! entry
        ] if
    ] map sift >vector state swap >>clefs drop
    { } seen!
    state ottavas>> [| entry |
        entry second entry first entry third 3array
        seen member? [
            state "duplicate-ottava-marks" (bump) f
        ] [
            entry second entry first entry third 3array
            seen suffix seen! entry
        ] if
    ] map sift >vector state swap >>ottavas drop ;

:: (initial-clef) ( state staff-name -- clef )
    staff-name state staff-clefs>> at [
    ] [
        staff-name "1" = "treble" "bass" ?
    ] if* ;

:: (bar-attributes) ( state staff-name lane-index bar-index
                      -- attributes )
    H{ } clone :> attributes
    bar-index 0 > [
        state bar-index (bar-start) :> onset
        state key-changes>> [ first onset = ] find nip
        [ second "key" attributes set-at ] when*
        state time-changes>> [ first onset = ] find nip
        [ second "time" attributes set-at ] when*
        lane-index 0 = [
            state clefs>> [| entry |
                entry second staff-name =
                entry first onset = and
            ] find nip [ third "clef" attributes set-at ]
            when*
        ] when
    ] when
    attributes ;

:: (insert-markers) ( state wrappers staff-name lane-index
                      -- wrappers )
    V{ } clone :> markers
    state key-changes>> [| entry |
        entry first :> onset
        state (bar-count) <iota>
        [ state swap (bar-start) onset = ] any? not [
            onset 0 entry second tonic>> entry second mode>>
            key-change-marker boa kern-event boa
            markers push
        ] when
    ] each
    state time-changes>> [| entry |
        entry first :> onset
        state (bar-count) <iota>
        [ state swap (bar-start) onset = ] any? not [
            onset 0 entry second time-change-marker boa
            kern-event boa markers push
        ] when
    ] each
    lane-index 0 = [
        state clefs>> [| entry |
            entry second staff-name = entry first 0 > and [
                entry first :> onset
                state (bar-count) <iota>
                [ state swap (bar-start) onset = ] any? not [
                    onset 0 entry third clef-change-marker
                    boa kern-event boa markers push
                ] when
            ] when
        ] each
    ] when
    markers empty? [ wrappers ] [
        wrappers markers append
        [| a b | a onset>> b onset>> < ] sort-with >vector
        dup [| wrapper |
            state (bar-count) <iota> [| bar-index |
                wrapper onset>> state bar-index (bar-start)
                >= wrapper onset>> state bar-index (bar-end)
                < and
            ] find drop [ wrapper swap >>bar drop ]
            when*
        ] each
    ] if ;

:: (ottava-mark) ( entry -- mark )
    entry third 4 entry nth dup
    [ <mark-value> ] [ drop <mark> ] if ;

:: (lane-voice) ( state staff-name lane-index lane first?
                  -- voice )
    state lane (lane-wrappers) :> wrappers!
    state dynam>> [| entry |
        state wrappers entry first entry second first?
        (apply-at-onset)
    ] each
    state ottavas>> [| entry |
        entry second staff-name =
        lane [ id>> entry fourth = ] any? and [
            state wrappers entry first
            entry (ottava-mark) 1array f (apply-at-onset)
        ] when
    ] each
    first? [
        state tempos>> [| entry |
            state wrappers entry first entry second 1array
            f (apply-at-onset)
        ] each
    ] when
    state wrappers (sanitize-spans)
    state wrappers (sanitize-ties)
    state wrappers staff-name lane-index (insert-markers)
    wrappers!
    state (bar-count) <iota> [| bar-index |
        wrappers [ bar>> bar-index = ] filter >array
        state swap (group-bar)
        state staff-name lane-index bar-index
        (bar-attributes)
        bar boa
    ] map
    staff-name "1" = lane-index 0 = and
    staff-name "1" = not lane-index 0 > and or
    "up" "down" ? voice-part boa ;

:: (staff-voices) ( state staff-name lanes first-staff?
                    -- staff )
    lanes [| lane lane-index |
        state staff-name lane-index lane
        first-staff? lane-index 0 = and (lane-voice)
    ] map-index
    state staff-name (initial-clef)
    swap f f staff boa ;

:: (build-score) ( state -- score )
    state segments>> empty? [
        "no **kern data found" throw ] when
    state (dedupe-clefs-ottavas)
    state (assign-lanes) :> lanes
    lanes keys [ string>number 0 or ] sort-by :> staffs
    staffs [| staff-name index |
        state staff-name staff-name lanes at index 0 =
        (staff-voices)
    ] map-index :> staff-objs
    staff-objs length 1 = [
        staff-objs
    ] [
        "PianoStaff" staff-objs f "Piano"
        staff-group boa 1array
    ] if :> items
    state time>> { 4 4 } or :> time
    time first2 / :> meter-duration
    state 0 (bar-end) state 0 (bar-start) -
    :> first-duration
    first-duration meter-duration <
    state (bar-count) 1 > and
    [ first-duration ] [ f ] if :> partial
    state "bars" state (bar-count) (bump-by)
    state "staves" staffs length (bump-by)
    state "voices"
    staffs [ lanes at length ] map sum (bump-by)
    state "segments" state segments>> length (bump-by)
    state tonic>> [ 28 0 1 pitch boa ] unless*
    state mode>> "major" or
    "triadic" 440 time partial items
    state title>> f state composer>> state opus>>
    f f f score boa ;

:: (new-state) ( -- state )
    H{ } clone V{ } clone V{ } clone V{ } clone V{ } clone
    V{ } clone V{ } clone V{ } clone V{ } clone
    0 V{ 0 } clone f f f f f f f H{ } clone 0 0
    kern-state boa ;

PRIVATE>

:: kern>notation-score/report ( string -- score report )
    (new-state) :> state
    state string (parse-lines)
    state (build-score) state report>> ;

: kern>notation-score ( string -- score )
    kern>notation-score/report drop ;

:: kern-file>notation-score/report ( path -- score report )
    path utf8 file-contents kern>notation-score/report ;

: kern-file>notation-score ( path -- score )
    kern-file>notation-score/report drop ;
