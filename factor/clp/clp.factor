! Factor Music Words -- CLP(FD) core prototype.
!
! A small finite-domain constraint solver in the spirit
! of SWI-Prolog's library(clpfd), built after the
! 2026-12-31 evaluation (see
! ~/workspace/proactivity/2026-12-31-swi-prolog-factor.md):
! extra/logic answers relation queries but has no
! domains, propagation or labeling, so generation
! problems (voice leading from a chord progression)
! need this layer.  The core is deliberately generic:
!
!   variables    named (integers or strings), each with
!                a finite domain (a sequence of values;
!                values may be any objects)
!   constraints  a variable list plus a quotation
!                ( values -- ? ) over the values in
!                variable order
!   propagation  generalized arc consistency: a value
!                survives only if some combination of
!                the other variables' current domains
!                satisfies the constraint (support
!                search with early exit, worklist of
!                constraints touching a shrunk domain)
!   labeling     first-fail: branch on the smallest
!                non-singleton domain
!   optimization branch and bound over a cost quotation.
!                clp-optimize passes the partial
!                assignment (variables fixed so far);
!                clp-optimize/domains passes the current
!                domains, so the bound can price what
!                unassigned variables must still cost.
!                Either way bound must lower-bound every
!                completion (admissible), and equal the
!                cost on a full assignment; candidate
!                values are tried in bound order so a
!                good incumbent is found early
!
! Reification: reify ties a boolean variable
! (domain within { 0 1 }) to a constraint quotation
! over other variables, B = 1 exactly when the
! quotation holds.  It is one more constraint, over
! the extended variable set, so the same generalized
! arc consistency propagates both ways: fixing B
! prunes the variables to combinations where the
! quotation has B's truth value, and domains that
! force the quotation true (or false) fix B.
! reify-not is B = 1 exactly when the quotation
! fails.  bool-not / bool-and / bool-or combine
! booleans, and exactly-k / at-most-k / at-least-k
! count how many of a boolean list are 1, which is
! what soft constraints and penalties are built
! from (see music.clp-voice's voice-leading/soft).
! Reified constraints are named like any other, so
! clp-explain can report them in a core.
!
! Failure explanation: clp-explain, on an
! unsatisfiable problem, answers a clp-explanation
! whose core is a subset-minimal set of conflicting
! constraints (deletion-based: each constraint is
! tentatively dropped and kept dropped while the
! problem stays unsatisfiable, so removing any one
! core constraint makes the core satisfiable -- not
! a guarantee of smallest cardinality, and domains
! are taken as given, so a core can be empty when
! the domains alone already conflict), whose wiped
! records a domain that propagation emptied while
! solving the core (variable, domain before, the
! constraint that emptied it, and the variables
! fixed at that point), and whose checks counts the
! satisfiability checks spent.  Constraints carry a
! name and a description (constrain/named) so the
! explanation can say which rule conflicts;
! constrain names them constraint-N.
!
! Limits, stated plainly: support search enumerates
! combinations, so wide constraints over large domains
! are expensive when a value truly has no support --
! reification inherits that cost, since its support
! search enumerates the reified quotation's variable
! combinations for each boolean value; there is no
! element/table global beyond what a quotation
! states, explanation costs
! one satisfiability check per constraint (each can
! be a full search), and cost bounds are the
! caller's contract.  This is a prototype core,
! not clpfd.
USING: accessors arrays assocs combinators formatting
       hashtables io kernel locals math namespaces
       sequences sets sorting strings vectors ;
IN: factor.clp

TUPLE: clp-problem vars domains constraints ;
TUPLE: clp-constraint vars quot name description ;
TUPLE: clp-wipeout var domain constraint context ;
TUPLE: clp-explanation core wiped checks total ;

: <clp> ( -- problem )
    V{ } clone H{ } clone V{ } clone clp-problem boa ;

! clp-var: declare a variable with its finite domain.
:: clp-var ( problem name domain -- problem )
    name problem vars>> push
    domain >array name problem domains>> set-at
    problem ;

! constrain/named: add a named constraint; quot
! receives the values of vars, in order, as one array
! and answers whether the combination is allowed.
! Name and description are what clp-explain reports.
:: constrain/named ( problem vars quot name description
                     -- problem )
    vars >array quot name description
    clp-constraint boa
    problem constraints>> push
    problem ;

! constrain: add a constraint with an automatic name.
:: constrain ( problem vars quot -- problem )
    problem vars quot
    problem constraints>> length 1 +
    "constraint-%d" sprintf f
    constrain/named ;

! all-different: pairwise distinct values, decomposed
! into binary constraints (a single n-ary constraint
! would make support search enumerate combinations
! that a pairwise check prunes at once).
:: all-different ( problem vars -- problem )
    vars length <iota> [| i |
        vars length <iota> [ i > ] filter [| j |
            problem i vars nth j vars nth 2array
            [| vals | vals first vals second = not ]
            i vars nth j vars nth
            "all-different %u %u" sprintf
            "pairwise distinct values"
            constrain/named drop
        ] each
    ] each
    problem ;

! The boolean variable of a reification must already
! be declared with a domain inside { 0 1 }; anything
! else is an error, not a silent coercion.
:: (check-boolean) ( problem bool -- )
    bool problem domains>> at* [
        { 0 1 } subset? not
        [ "reify: boolean domain must be within { 0 1 }"
          throw ] when
    ] [ "reify: boolean variable not declared" throw ]
    if ;

! reify/named: bool = 1 exactly when quot holds over
! vars.  One constraint over vars plus bool, so GAC
! propagates both directions: bool fixed prunes vars
! to combinations of that truth value, and vars whose
! domains force quot fix bool.  Named, so clp-explain
! reports it like any other constraint.
:: reify/named ( problem bool vars quot name description
                 -- problem )
    problem bool (check-boolean)
    problem vars >array bool suffix
    [| vals |
        vals but-last quot call( values -- ? ) >boolean
        vals last 1 = =
    ] name description constrain/named ;

! reify: the same with an automatic name.
:: reify ( problem bool vars quot -- problem )
    problem bool vars quot
    problem constraints>> length 1 +
    "reify-%d" sprintf f reify/named ;

! reify-not/named: bool = 1 exactly when quot fails.
:: reify-not/named ( problem bool vars quot name
                     description -- problem )
    problem bool vars
    [| vals | vals quot call( values -- ? ) not ]
    name description reify/named ;

! reify-not: the same with an automatic name.
:: reify-not ( problem bool vars quot -- problem )
    problem bool vars quot
    problem constraints>> length 1 +
    "reify-not-%d" sprintf f reify-not/named ;

! bool-not: b is the negation of a.
:: bool-not ( problem b a -- problem )
    problem b (check-boolean)
    problem a (check-boolean)
    problem { b a } [| vals | vals sum 1 = ]
    b a "bool-not %u %u" sprintf
    "boolean negation" constrain/named ;

! bool-and: b = 1 exactly when every boolean in bs
! is 1 (the empty conjunction is true).
:: bool-and ( problem b bs -- problem )
    problem b (check-boolean)
    bs [ problem swap (check-boolean) ] each
    problem bs >array b suffix
    [| vals |
        vals but-last [ 1 = ] all? vals last 1 = =
    ] b "bool-and %u" sprintf
    "boolean conjunction" constrain/named ;

! bool-or: b = 1 exactly when some boolean in bs
! is 1 (the empty disjunction is false).
:: bool-or ( problem b bs -- problem )
    problem b (check-boolean)
    bs [ problem swap (check-boolean) ] each
    problem bs >array b suffix
    [| vals |
        vals but-last [ 1 = ] any? vals last 1 = =
    ] b "bool-or %u" sprintf
    "boolean disjunction" constrain/named ;

! exactly-k: exactly k of the booleans bs are 1.
! With reified booleans this is the counting layer:
! exactly k of a list of conditions hold.
:: exactly-k ( problem bs k -- problem )
    bs [ problem swap (check-boolean) ] each
    problem bs >array [| vals | vals sum k = ]
    k "exactly-%d" sprintf
    "exactly k booleans are 1" constrain/named ;

! at-most-k / at-least-k: the one-sided counts.
:: at-most-k ( problem bs k -- problem )
    bs [ problem swap (check-boolean) ] each
    problem bs >array [| vals | vals sum k <= ]
    k "at-most-%d" sprintf
    "at most k booleans are 1" constrain/named ;

:: at-least-k ( problem bs k -- problem )
    bs [ problem swap (check-boolean) ] each
    problem bs >array [| vals | vals sum k >= ]
    k "at-least-%d" sprintf
    "at least k booleans are 1" constrain/named ;

<PRIVATE

SYMBOL: (nodes)
SYMBOL: (record-wipeout?)
SYMBOL: (wipeout)

: (count-node) ( -- )
    (nodes) [ 1 + ] change ;

: (assigned) ( domains -- assignment )
    [| name domain | domain length 1 = ] assoc-filter
    [| name domain | name domain first ] assoc-map ;

! Record the first domain propagation empties, when
! recording is on (clp-explain turns it on for the
! core solve; ordinary searches pay one symbol read).
! The wipeout symbol holds a one-element vector as a
! box: searches run inside their own with-variable
! namespace, so setting the symbol there would be
! discarded on exit, while pushing into the box is
! visible outside.
:: (note-wipeout) ( var domain constraint domains -- )
    (record-wipeout?) get
    (wipeout) get dup [ empty? ] [ drop f ] if and [
        var domain clone constraint
        domains (assigned) clp-wipeout boa
        (wipeout) get push
    ] when ;

! Does some completion of positions pos.. satisfy quot,
! given domains (array of domain arrays) and the values
! fixed so far in partial (an array being filled)?
:: (support-from) ( quot domains partial pos -- ? )
    pos domains length = [
        partial quot call( values -- ? )
    ] [
        pos domains nth [| value |
            value pos partial set-nth
            quot domains partial pos 1 + (support-from)
        ] any?
    ] if ;

! Support for value at position index of a constraint:
! some combination of the other domains satisfies quot.
:: (supported?) ( constraint domains index value -- ? )
    domains length f <array> :> partial
    value index partial set-nth
    ! fill positions left to right, giving index the
    ! singleton domain { value }
    domains [| domain i |
        i index = [ value 1array ] [ domain ] if
    ] map-index :> narrowed
    constraint quot>> narrowed partial 0 (support-from) ;

! Revise one constraint: shrink each variable's domain
! to supported values.  Answers the names whose domain
! shrank, or f if some domain emptied.
:: (revise) ( constraint domains -- changed/f )
    V{ } clone :> changed
    t :> ok!
    constraint vars>> [| name index |
        ok [
            constraint vars>> [ domains at ] map :> ds
            index ds nth [| value |
                constraint ds index value (supported?)
            ] filter :> kept
            kept empty? [
                name index ds nth constraint domains
                (note-wipeout)
                f ok!
            ] [
                kept length index ds nth length < [
                    kept name domains set-at
                    name changed push
                ] when
            ] if
        ] when
    ] each-index
    ok [ changed >array ] [ f ] if ;

! Constraints mentioning any of names.
:: (touching) ( problem names -- constraints )
    problem constraints>> [| constraint |
        constraint vars>> names intersects?
    ] filter ;

! Propagate to a fixpoint; answers domains or f.
! An initially empty domain fails at once, recorded
! with no constraint to blame.
:: (propagate) ( problem domains -- domains/f )
    problem vars>> [ domains at empty? ] find nip :> empty
    empty [
        empty { } f domains (note-wipeout)
        f
    ] [
    problem constraints>> >array :> queue!
    t :> ok!
    [ ok queue empty? not and ] [
        queue first :> constraint
        queue rest queue!
        constraint domains (revise) :> changed
        changed [
            changed empty? not [
                problem changed (touching)
                queue append queue!
            ] when
        ] [ f ok! ] if
    ] while
    ok [ domains ] [ f ] if
    ] if ;

:: (first-fail) ( problem domains -- name/f )
    problem vars>> [ domains at length 1 > ] filter
    dup empty? [ drop f ]
    [ [ domains at length ] sort-by first ] if ;

:: (branch-domains) ( domains name value -- domains' )
    domains clone value 1array name pick set-at ;

DEFER: (search)
DEFER: (search-first)
DEFER: (search-best)

! All solutions under domains, as assignment hashtables.
:: (search) ( problem domains -- solutions )
    (count-node)
    problem domains clone (propagate) :> propagated
    propagated [
        problem propagated (first-fail) :> name
        name [
            name propagated at [| value |
                problem
                propagated name value (branch-domains)
                (search)
            ] map concat
        ] [
            propagated (assigned) 1array
        ] if
    ] [ { } ] if ;

! One solution under domains, or f; stops at the
! first, where (search) enumerates them all.  This
! is the satisfiability check explanation relies on.
:: (search-first) ( problem domains -- solution/f )
    (count-node)
    problem domains clone (propagate) :> propagated
    propagated [
        problem propagated (first-fail) :> name
        name [
            f :> found!
            name propagated at [| value |
                found [ ] [
                    problem
                    propagated name value (branch-domains)
                    (search-first) found!
                ] if
            ] each
            found
        ] [
            propagated (assigned)
        ] if
    ] [ f ] if ;

! The same variables and domains with only the given
! constraints: the subproblem deletion works on.
:: (problem-with) ( problem constraints -- problem' )
    problem vars>> clone problem domains>> clone
    constraints >vector clp-problem boa ;

! Branch and bound: answers { solution/f cost/f } under
! domains, given incumbent best ({ solution cost } or f)
! and cost quotation ( domains -- bound ).  The bound
! of the propagated domains prunes; values are tried
! in bound order of their branch domains (before
! propagation, so the bound must hold for any domains
! that still contain the completions).
:: (search-best) ( problem domains cost best -- best' )
    (count-node)
    problem domains clone (propagate) :> propagated
    propagated [
        propagated cost call( domains -- bound ) :> bound
        best [ bound best second < ] [ t ] if [
            problem propagated (first-fail) :> name
            name [
                name propagated at [| value |
                    propagated name value (branch-domains)
                    cost call( domains -- bound )
                    value 2array
                ] map [ first ] sort-by [ second ] map
                best [| incumbent value |
                    problem
                    propagated name value (branch-domains)
                    cost incumbent (search-best)
                ] reduce
            ] [
                propagated (assigned) bound 2array
            ] if
        ] [ best ] if
    ] [ best ] if ;

PRIVATE>

! clp-solve: every solution, as a hashtable of
! name -> value.  Order is search order.
:: clp-solve ( problem -- solutions )
    0 (nodes) [
        problem problem domains>> (search)
    ] with-variable ;

! clp-solve/stats: solutions and search nodes visited.
:: clp-solve/stats ( problem -- solutions nodes )
    0 (nodes) [
        problem problem domains>> (search)
        (nodes) get
    ] with-variable ;

! clp-solve-first: one solution or f, stopping at
! the first found.
:: clp-solve-first ( problem -- solution/f )
    0 (nodes) [
        problem problem domains>> (search-first)
    ] with-variable ;

! clp-satisfiable?: whether any solution exists.
: clp-satisfiable? ( problem -- ? )
    clp-solve-first >boolean ;

! clp-without: the problem with one constraint
! removed (by identity), for checking a core.
:: clp-without ( problem constraint -- problem' )
    problem problem constraints>>
    [ constraint eq? not ] filter (problem-with) ;

! clp-optimize/domains: branch and bound where cost
! receives the current domains (a hashtable of name to
! domain array) and must lower-bound the cost of every
! completion those domains still allow; when every
! domain is a singleton it is the cost.  Pricing the
! unassigned variables from their domains prunes far
! earlier than counting only what is already fixed.
! Answers the best solution (or f), its cost (or f),
! and nodes visited.
:: clp-optimize/domains ( problem cost
                          -- solution/f cost/f nodes )
    0 (nodes) [
        problem problem domains>> cost f (search-best)
        dup [ first2 ] [ drop f f ] if
        (nodes) get
    ] with-variable ;

! clp-optimize: branch and bound where cost receives
! the partial assignment (fixed variables only), under
! the same admissibility contract.
:: clp-optimize ( problem cost -- solution/f cost/f nodes )
    problem
    [| domains | domains (assigned) cost call( a -- bound ) ]
    clp-optimize/domains ;

<PRIVATE

! Deletion-based core: tentatively drop each
! constraint in turn; keep it dropped while the
! rest stays unsatisfiable.  What remains is
! unsatisfiable, and removing any one of it is
! satisfiable (subset-minimal; a smaller core of a
! different shape may exist).  Answers the core and
! the satisfiability checks spent (one per
! constraint, each potentially a full search).
:: (deletion-core) ( problem -- core checks )
    problem constraints>> >vector clone :> core
    0 :> checks!
    problem constraints>> clone [| constraint |
        checks 1 + checks!
        problem core [ constraint eq? not ] filter
        (problem-with) clp-satisfiable? not [
            constraint core remove! drop
        ] when
    ] each
    core >array checks ;

! Solve the core alone with wipeout recording on,
! to exhibit a domain propagation emptied.  The
! first wipeout met is recorded; under branching it
! is one concrete dead end, not the whole reason.
:: (core-wipeout) ( problem core -- wipeout/f )
    V{ } clone :> box
    box (wipeout) [
        t (record-wipeout?) [
            problem core (problem-with) clp-solve-first
            drop
        ] with-variable
    ] with-variable
    box dup empty? [ drop f ] [ first ] if ;

: (show) ( object -- string ) "%u" sprintf ;

:: (constraint-line) ( constraint -- line )
    "- " constraint name>> append
    constraint description>> [
        ": " append constraint description>> append
    ] when
    " [vars: " append
    constraint vars>> [ (show) ] map ", " join append
    "]" append ;

PRIVATE>

! clp-explain: why a problem has no solution, as a
! clp-explanation (core, wiped, checks, total), or
! f when it is satisfiable.  The core is
! subset-minimal over the constraints as named;
! domains are taken as given, so when the domains
! alone conflict the core is empty and wiped names
! the empty domain.  Cost is one satisfiability
! check per constraint plus the core solve.
:: clp-explain ( problem -- explanation/f )
    problem clp-satisfiable? [ f ] [
        problem (deletion-core) :> checks :> core
        core problem core (core-wipeout) checks 1 +
        problem constraints>> length
        clp-explanation boa
    ] if ;

! clp-core-minimal?: verify an explanation by
! re-solving: the core alone is unsatisfiable and
! removing any one core constraint is satisfiable.
:: clp-core-minimal? ( problem explanation -- ? )
    explanation core>> :> core
    problem core (problem-with) clp-satisfiable? not
    core [| constraint |
        problem core [ constraint eq? not ] filter
        (problem-with) clp-satisfiable?
    ] all? and ;

! clp-explanation-lines: the explanation as text
! lines, for display or embedding in a larger report.
:: clp-explanation-lines ( explanation -- lines )
    V{ } clone :> lines
    "no solution" lines push
    explanation core>> empty? [
        "the domains alone conflict (empty core)"
        lines push
    ] [
        explanation core>> length explanation total>>
        "conflicting constraints (subset-minimal core, %d of %d):"
        sprintf lines push
        explanation core>> [ (constraint-line) lines push ]
        each
    ] if
    explanation wiped>> [
        explanation wiped>> :> wiped
        wiped var>> wiped domain>>
        "propagation emptied the domain of %u (was %u)"
        sprintf
        wiped constraint>> [
            " under " append
            wiped constraint>> name>> append
        ] when
        lines push
        wiped context>> assoc-empty? not [
            "  with fixed: " wiped context>> >alist
            [ first2 "%u=%u" sprintf ] map
            ", " join append lines push
        ] when
    ] when
    explanation checks>>
    "satisfiability checks: %d (deletion-based; subset-minimal, not smallest)"
    sprintf lines push
    lines >array ;

! clp-explanation.: print the explanation lines.
: clp-explanation. ( explanation -- )
    clp-explanation-lines [ print ] each ;
