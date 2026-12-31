USING: accessors arrays assocs factor.clp kernel
       locals math sequences sorting strings
       tools.test ;
IN: factor.clp.tests

:: queens ( n -- problem )
    <clp> :> problem
    n <iota> [| i |
        problem i n <iota> >array clp-var drop
    ] each
    n <iota> [| i |
        n <iota> [ i > ] filter [| j |
            problem i j 2array [| vals |
                vals first vals second = not
                vals first vals second - abs
                j i - = not and
            ] constrain drop
        ] each
    ] each
    problem ;

{ 2 } [ 4 queens clp-solve length ] unit-test
{ 92 } [ 8 queens clp-solve length ] unit-test

! First-fail labeling with propagation visits far fewer
! nodes than the 8! permutations a blind search tries.
{ t } [ 8 queens clp-solve/stats nip 1000 < ] unit-test

:: magic-square ( -- problem )
    <clp> :> problem
    9 <iota> [| i |
        problem i 9 <iota> [ 1 + ] map clp-var drop
    ] each
    problem 9 <iota> >array all-different drop
    { { 0 1 2 } { 3 4 5 } { 6 7 8 }
      { 0 3 6 } { 1 4 7 } { 2 5 8 }
      { 0 4 8 } { 2 4 6 } } [| line |
        problem line [| vals | vals sum 15 = ]
        constrain drop
    ] each
    problem ;

{ 8 } [ magic-square clp-solve length ] unit-test
{ { 2 7 6 9 5 1 4 3 8 } } [
    magic-square clp-solve-first
    9 <iota> [ swap at ] with map
] unit-test

! Arithmetic relation plus element-style table lookup,
! both as plain quotations.
:: table-problem ( -- problem )
    <clp> :> problem
    problem "x" { 0 1 2 } clp-var
    "y" { 10 20 30 } clp-var
    { "x" "y" } [| vals |
        vals second vals first { 10 20 30 } nth =
    ] constrain ;

{ 3 } [ table-problem clp-solve length ] unit-test
{ 20 } [
    table-problem clp-solve
    [ "x" swap at 1 = ] filter first "y" swap at
] unit-test

! Unsatisfiable: no solutions, optimize answers f f.
:: unsat ( -- problem )
    <clp> "x" { 1 } clp-var "y" { 1 } clp-var
    { "x" "y" } all-different ;

{ 0 } [ unsat clp-solve length ] unit-test
{ f } [ unsat clp-solve-first ] unit-test
{ f f } [ unsat [ drop 0 ] clp-optimize drop ] unit-test

! Branch and bound: minimize x + 2y subject to
! x + y >= 7 over 0..9.  The bound counts only fixed
! variables, a valid lower bound as terms are
! nonnegative.
:: cheapest ( -- problem )
    <clp> "x" 10 <iota> >array clp-var
    "y" 10 <iota> >array clp-var
    { "x" "y" } [| vals | vals sum 7 >= ] constrain ;

{ 7 } [
    cheapest [| assignment |
        "x" assignment at [ ] [ 0 ] if*
        "y" assignment at [ 2 * ] [ 0 ] if* +
    ] clp-optimize drop nip
] unit-test
{ 7 0 } [
    cheapest [| assignment |
        "x" assignment at [ ] [ 0 ] if*
        "y" assignment at [ 2 * ] [ 0 ] if* +
    ] clp-optimize drop drop [ "x" swap at ] [ "y" swap at ] bi
] unit-test

! Domain bound: minimize x + 2y over x in 3..9,
! y in 4..9.  Pricing unassigned variables at their
! domain minima is admissible (each term only grows
! as domains shrink) and exact on singletons, so the
! optimum is unchanged while fewer nodes are visited
! than with the fixed-variables-only bound.
:: box ( -- problem )
    <clp> "x" { 3 4 5 6 7 8 9 } clp-var
    "y" { 4 5 6 7 8 9 } clp-var ;

: box-assignment-bound ( assignment -- bound )
    [ "x" swap at [ ] [ 0 ] if* ]
    [ "y" swap at [ 2 * ] [ 0 ] if* ] bi + ;

: box-domain-bound ( domains -- bound )
    [ "x" swap at minimum ]
    [ "y" swap at minimum 2 * ] bi + ;

:: box-optimum ( -- cost x y )
    box [ box-domain-bound ] clp-optimize/domains
    drop :> cost :> solution
    cost "x" solution at "y" solution at ;

{ 11 3 4 } [ box-optimum ] unit-test

{ t } [
    box [ box-domain-bound ] clp-optimize/domains nip nip
    box [ box-assignment-bound ] clp-optimize nip nip <
] unit-test

! Failure explanation: x, y, z over { 1 2 } with
! all-different is unsatisfiable; the core is the
! three pairwise constraints (an irrelevant extra
! constraint is deleted), subset-minimal by
! re-solving with each core constraint removed, and
! propagation empties a domain under one of them.
:: pigeonhole ( -- problem )
    <clp> "x" { 1 2 } clp-var "y" { 1 2 } clp-var
    "z" { 1 2 } clp-var
    { "x" "y" "z" } all-different
    { "x" } [ drop t ] "irrelevant" f constrain/named ;

:: pigeonhole-check ( -- core-size wiped? minimal? )
    pigeonhole :> problem
    problem clp-explain :> explanation
    explanation core>> length
    explanation wiped>> >boolean
    problem explanation clp-core-minimal? ;

{ 3 t t } [ pigeonhole-check ] unit-test

{ t } [
    pigeonhole clp-explain clp-explanation-lines
    [ "all-different" swap subseq? ] any?
] unit-test

! A satisfiable problem explains to f, and an empty
! domain explains with an empty core and the wiped
! variable named.
{ f } [ table-problem clp-explain ] unit-test

{ 0 "x" } [
    <clp> "x" { } clp-var "y" { 1 } clp-var
    { "x" "y" } all-different clp-explain
    [ core>> length ] [ wiped>> var>> ] bi
] unit-test

! Named constraints keep their name and description;
! unnamed ones are numbered.
{ { "mine" "constraint-2" } { "why" f } } [
    <clp> "x" { 1 } clp-var
    { "x" } [ drop t ] "mine" "why" constrain/named
    { "x" } [ drop t ] constrain
    constraints>> dup [ name>> ] map >array
    swap [ description>> ] map >array
] unit-test

! Reification, both directions: fixing the boolean
! prunes x to combinations of that truth value, and
! an x domain that forces the quotation fixes the
! boolean.
:: reified ( b-domain x-domain -- problem )
    <clp> "x" x-domain clp-var "b" b-domain clp-var
    "b" { "x" } [ first 1 > ] reify ;

{ { 2 } } [
    { 1 } { 0 1 2 } reified clp-solve
    [ "x" swap at ] map
] unit-test

{ { 0 1 } } [
    { 0 } { 0 1 2 } reified clp-solve
    [ "x" swap at ] map >array
] unit-test

{ { 1 } } [
    { 0 1 } { 2 } reified clp-solve
    [ "b" swap at ] map
] unit-test

{ { 0 } } [
    { 0 1 } { 0 } reified clp-solve
    [ "b" swap at ] map
] unit-test

! reify-not: b = 1 exactly when the quotation fails.
{ { 0 1 } } [
    <clp> "x" { 0 1 2 } clp-var "b" { 1 } clp-var
    "b" { "x" } [ first 1 > ] reify-not clp-solve
    [ "x" swap at ] map >array
] unit-test

! Counting with reified booleans: exactly two of
! x, y, z (each 0..2) are positive.  Choose the
! positive pair (3 ways), each positive value 1 or
! 2, the third forced to 0: 12 solutions, and in
! every one exactly two booleans are 1.
:: counted ( -- problem )
    <clp> :> problem
    { "x" "y" "z" } [| name |
        problem name { 0 1 2 } clp-var drop
        problem "b" name append { 0 1 } clp-var drop
        problem "b" name append name 1array
        [ first 0 > ] reify drop
    ] each
    problem { "bx" "by" "bz" } 2 exactly-k ;

{ 12 t } [
    counted clp-solve dup length swap
    [ [ "bx" swap at ] [ "by" swap at ]
      [ "bz" swap at ] tri + + 2 = ] all?
] unit-test

{ t } [
    counted clp-solve
    [| s | "bx" s at 1 = "x" s at 0 > = ] all?
] unit-test

! Boolean combination: c = a and b, d = a or b,
! e = not a over free a, b: 4 solutions, each
! satisfying the truth tables.
:: boolean-algebra ( -- problem )
    <clp> "a" { 0 1 } clp-var "b" { 0 1 } clp-var
    "c" { 0 1 } clp-var "d" { 0 1 } clp-var
    "e" { 0 1 } clp-var
    "c" { "a" "b" } bool-and
    "d" { "a" "b" } bool-or
    "e" "a" bool-not ;

{ 4 t } [
    boolean-algebra clp-solve dup length swap
    [| s |
        "c" s at 1 =
        "a" s at 1 = "b" s at 1 = and =
        "d" s at 1 =
        "a" s at 1 = "b" s at 1 = or = and
        "e" s at "a" s at + 1 = and
    ] all?
] unit-test

! at-least-k / at-most-k bound the count.
{ 4 } [
    <clp> "a" { 0 1 } clp-var "b" { 0 1 } clp-var
    "c" { 0 1 } clp-var
    { "a" "b" "c" } 2 at-least-k clp-solve length
] unit-test

{ 4 } [
    <clp> "a" { 0 1 } clp-var "b" { 0 1 } clp-var
    "c" { 0 1 } clp-var
    { "a" "b" "c" } 1 at-most-k clp-solve length
] unit-test

! A named reified constraint appears by name in an
! explanation core, subset-minimal by re-solving:
! b fixed to 1 while x is fixed where the quotation
! fails.
:: reified-unsat ( -- problem )
    <clp> "x" { 0 } clp-var "b" { 1 } clp-var
    "b" { "x" } [ first 1 > ]
    "x-positive" "x is greater than 1" reify/named ;

:: reified-unsat-check ( -- core-names minimal? )
    reified-unsat :> problem
    problem clp-explain :> explanation
    explanation core>> [ name>> ] map
    problem explanation clp-core-minimal? ;

{ { "x-positive" } t } [ reified-unsat-check ] unit-test

! The boolean must be declared, with domain in
! { 0 1 }: errors, not silent coercion.
[ <clp> "x" { 0 1 } clp-var
  "b" { "x" } [ first 0 > ] reify ] must-fail

[ <clp> "x" { 0 1 } clp-var "b" { 0 2 } clp-var
  "b" { "x" } [ first 0 > ] reify ] must-fail
