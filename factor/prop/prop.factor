! Factor Music Words -- factor.prop: property testing
! with shrinking (prototype, 2027-01-02).
!
! Origin: the second mechanism borrowed from the
! Blood language study, after factor.caps.  The Lean
! bridge already states laws as theorems about the
! translated definitions; this vocabulary runs the
! same laws as random properties against the real
! Factor words, so a translation gap or a regression
! in the words themselves shows up as a concrete
! counterexample.  Generation is seeded and
! deterministic: the same seed always produces the
! same inputs, so a failure is reproducible from
! the seed alone.
!
! A property is { name generator property } where
! the generator quotation pushes one input (an
! array of arguments) and the property quotation
! consumes it and pushes a boolean.  On failure the
! input is shrunk greedily: array elements are
! removed or shrunk, numbers move toward 0 and 1,
! and a candidate is accepted only while the
! property still fails cleanly (an erroring
! candidate is malformed, not smaller).  The report
! carries both the original and the shrunk input.
USING: arrays assocs combinators continuations formatting io kernel
hashtables locals math math.bitwise math.functions music music.forms namespaces
prettyprint quotations sequences ;
IN: factor.prop

<PRIVATE
SYMBOL: prop-state
prop-state [ 88172645463325252 ] initialize

! xorshift64*: deterministic across runs and
! platforms because it is plain integer arithmetic
! masked to 64 bits.
: (next-random) ( -- n )
    prop-state get
    dup -12 shift bitxor
    dup 25 shift bitxor
    dup -27 shift bitxor
    18446744073709551615 bitand
    dup prop-state set
    2685821657736338717 * 18446744073709551615 bitand ;
PRIVATE>

: prop-seed! ( seed -- )
    dup zero? [ drop 88172645463325252 ] when
    prop-state set ;

: rand-below ( n -- k ) (next-random) swap mod abs ;

: rand-choice ( seq -- elt ) dup length rand-below swap nth ;

! --- generators: notes, phrases, rationals ---
: gen-ratio ( -- ratio )
    { 1/2 2/3 3/4 1 9/8 5/4 4/3 3/2 2 } rand-choice ;

: gen-dur ( -- dur ) { 1/4 1/2 1 3/2 2 3 } rand-choice ;

: gen-note ( -- note )
    6 rand-below zero?
    [ gen-dur f swap 2array ]
    [ gen-ratio gen-dur 2array ] if ;

: gen-phrase ( -- phrase )
    7 rand-below [ gen-note ] replicate ;

: gen-sounding-note ( -- note ) gen-ratio gen-dur 2array ;

: gen-sounding-phrase ( -- phrase )
    6 rand-below 1 + [ gen-sounding-note ] replicate ;

: gen-nonempty-phrase ( -- phrase )
    gen-phrase dup empty? [ drop { { 1 1 } } ] when ;

: gen-nat ( -- n ) 5 rand-below ;

: gen-episodes ( -- episodes )
    4 rand-below [ gen-phrase ] replicate ;

: gen-quots ( -- quots )
    4 rand-below
    [ { [ retro ] [ 2 up ] [ dup seq ]
        [ 1/2 augment ] } rand-choice ] replicate ;

! --- shrinking ---
<PRIVATE
DEFER: shrink-candidates
:: (number-candidates) ( x -- seq )
    { 0 1 } x 1 > [ x 2 / suffix ] when
    [ x = not ] filter ;

:: (array-candidates) ( x -- seq )
    x length <iota> [ x remove-nth ] map
    x length <iota> [| i |
        i x nth shrink-candidates
        [| c | x clone dup c i rot set-nth ] map ] map
    concat append ;

: shrink-candidates ( x -- seq )
    dup array? [ (array-candidates) ]
    [ dup number? [ (number-candidates) ]
      [ drop { } ] if ] if ;

! t = holds, f = fails cleanly, "error" = raised.
:: (prop-result) ( input prop -- result )
    [ input prop call( a -- b ) ] [ drop "error" ] recover ;

:: (shrink-step) ( input prop -- input'/f )
    input shrink-candidates
    [ prop (prop-result) f = ] find nip ;

:: (shrink) ( input prop steps -- input' steps' )
    steps 100 >= [ input steps ]
    [ input prop (shrink-step)
      dup [ prop steps 1 + (shrink) ]
      [ drop input steps ] if ] if ;

:: (report) ( name trials failures input shrunk steps -- assoc )
    { name trials failures input shrunk steps }
    { "name" "trials" "failures" "counterexample"
      "shrunk" "shrink-steps" } swap zip >hashtable ;

:: (check-loop) ( name gen prop trials done -- assoc )
    done trials >= [ name done 0 f f 0 (report) ]
    [ gen call( -- a ) :> input
      input prop (prop-result) t =
      [ name gen prop trials done 1 + (check-loop) ]
      [ input prop 0 (shrink) :> steps :> shrunk
        name done 1 + 1 input shrunk steps (report) ]
      if ] if ;
PRIVATE>

: shrink-candidates-of ( x -- seq ) shrink-candidates ;

! check-property: run one property; stops at the
! first counterexample and shrinks it.
:: check-property ( name gen prop trials seed -- assoc )
    seed prop-seed!
    name gen prop trials 0 (check-loop) ;

<PRIVATE
! refrain-length * (episodes + 1) + episode lengths
:: episodes-length-sum ( refrain episodes -- n )
    refrain length episodes length 1 + *
    episodes [ length ] map sum + ;

:: quots-length-sum ( theme quots -- n )
    theme length
    quots [ theme swap call( a -- b ) length ] map sum + ;
PRIVATE>

! --- the Lean laws, as random properties ---
! music: 7 laws.  music.forms: 15 laws.  The names
! are the LAWS: names in music.factor and
! forms.factor, so a failure here names the theorem
! whose Factor-side reading broke.
: law-properties ( -- properties )
    {
      { "law_retro_retro"
        [ gen-phrase 1array ]
        [ first dup retro retro = ] }
      { "law_transposeNote_one"
        [ gen-note 1array ]
        [ first dup 1 transpose-note = ] }
      { "law_freqOf_rest"
        [ gen-dur gen-ratio 2array ]
        [ first2 [| d b | d rest-note b freq-of f = ]
          call ] }
      { "law_stretchNote_one"
        [ gen-note 1array ]
        [ first dup 1 stretch-note = ] }
      { "law_totalDur_singleton"
        [ gen-note 1array ]
        [ first dup 1array total-dur swap dur = ] }
      { "law_totalDur_seq"
        [ gen-phrase gen-phrase 2array ]
        [ first2 [| a b | a b seq total-dur
            a total-dur b total-dur + = ] call ] }
      { "law_totalDur_up"
        [ gen-phrase gen-ratio 2array ]
        [ first2 dupd up total-dur swap total-dur = ] }
      { "law_rondo_empty"
        [ gen-phrase 1array ]
        [ first dup { } rondo = ] }
      { "law_rondo_length"
        [ gen-phrase gen-episodes 2array ]
        [ first2 [| r es | r es rondo length
            r es episodes-length-sum = ] call ] }
      { "law_ternary_totalDur"
        [ gen-phrase gen-phrase 2array ]
        [ first2 [| a b | a b ternary total-dur
            a total-dur b total-dur + a total-dur + = ]
          call ] }
      { "law_binary_unfold"
        [ gen-phrase gen-phrase 2array ]
        [ first2 [| a b | a b binary
            a dup seq b dup seq seq = ] call ] }
      { "law_rep_length"
        [ gen-phrase gen-nat 2array ]
        [ first2 [| p n | p n rep length
            p length n * = ] call ] }
      { "law_ostinato_voices"
        [ gen-nonempty-phrase gen-phrase 2array ]
        [ first2 ostinato length 2 = ] }
      { "law_steps_length"
        [ gen-phrase gen-ratio gen-nat 3array ]
        [ first3 [| p s n | p s n steps length
            p length n * = ] call ] }
      { "law_variations_length"
        [ gen-phrase gen-quots 2array ]
        [ first2 [| t qs | t qs variations length
            t qs quots-length-sum = ] call ] }
      { "law_restNoteP_rest"
        [ gen-dur 1array ]
        [ first rest-note rest-note? ] }
      { "law_restNoteP_note"
        [ gen-ratio gen-dur 2array ]
        [ first2 note rest-note? not ] }
      { "law_delayBy_zero"
        [ gen-phrase 1array ]
        [ first dup 0 delay-by = ] }
      { "law_delayBy_totalDur"
        [ gen-phrase gen-dur 2array ]
        [ first2 [| p b | p b delay-by total-dur
            b p total-dur + = ] call ] }
      { "law_transpose_rest"
        [ gen-dur gen-ratio 2array ]
        [ first2 [| d r | d rest-note r transpose-note
            d rest-note = ] call ] }
      { "law_canon_length"
        [ gen-phrase gen-dur gen-ratio gen-nat 4array ]
        [ first4 [| p d i n | p d i n canon length
            n = ] call ] }
      { "law_canon_zero"
        [ gen-phrase gen-dur gen-ratio 3array ]
        [ first3 0 canon { } = ] }
    } ;

! Extra properties, added 2027-01-02 after mutation
! testing (factor.prop.mutate) left six survivors:
! freq-of and freqs had no law at all, and the
! canon/steps/ostinato laws stated lengths only, so
! a wrong transposition ratio, a wrong canon delay,
! and floor-for-ceiling in ostinato all survived.
! These state the values the length laws omit.
: extra-properties ( -- properties )
    {
      { "freqs_values"
        [ gen-phrase gen-ratio 2array ]
        [ first2 [| p b | p b freqs
            p [ pitch dup [ b * >float ] when ] map
            = ] call ] }
      { "canon_voice_totals"
        [ gen-phrase gen-dur gen-ratio gen-nat 4array ]
        [ first4 [| p d i n | p d i n canon
            [ total-dur ] map
            n <iota> [ d * p total-dur + ] map = ]
          call ] }
      { "steps_last_pitch"
        [ gen-sounding-phrase gen-ratio gen-nat 1 +
          3array ]
        [ first3 [| p s n | n 1 - p length *
            p s n steps nth pitch
            p first pitch s n 1 - ^ * = ] call ] }
      { "ostinato_covers"
        [ gen-nonempty-phrase gen-phrase 2array ]
        [ first2 [| b m | b m ostinato first total-dur
            m total-dur >= ] call ] }
    } ;

: all-properties ( -- properties )
    law-properties extra-properties append ;

! run-properties: every property, one seed for
! the whole run so the run is reproducible as a
! whole.
:: run-properties ( trials seed -- reports )
    seed prop-seed!
    all-properties [| p |
        p first p second p third trials 0 (check-loop)
    ] map ;

: properties-failures ( reports -- n )
    [ "failures" of ] map sum ;

:: properties. ( trials seed -- )
    trials seed run-properties :> reports
    reports [| r |
        r "name" of r "trials" of
        "prop: %s %d trials" printf
        r "failures" of zero?
        [ " ok\n" write ]
        [ " FAILED counterexample=" write
          r "counterexample" of .
          "  shrunk=" write r "shrunk" of . ] if
    ] each
    reports properties-failures
    "prop: %d failures\n" printf ;
