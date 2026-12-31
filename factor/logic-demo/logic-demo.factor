! Small prototype (2026-12-31): what extra/logic feels like
! for this project's own questions.  Two fact bases share one
! logic database:
!
!   notes        { voice step midi } facts, with parallel
!                fifths/octaves and clean voices as rules;
!   dependencies { vocab dependency } facts, with transitive
!                dependents/dependencies as rules.
!
! This is a demo, not a library: the fact base is global (one
! demo at a time, not thread-safe), loading replaces it, and
! extra/logic has no occurs check and no indexing, so query
! cost grows with the fact count (see factor.logic-demo.bench).
USING: arrays assocs kernel locals logic math math.order
sequences sets sorting ;
IN: factor.logic-demo

LOGIC-PREDS: note-o perfect-motion-o parallel-fifth-o
    parallel-octave-o clean-voice-o depends-o dependent-o ;
LOGIC-VARS: V1 V2 S S1 P1 P2 Q1 Q2 A B C ;

<PRIVATE

! Arithmetic callbacks: invoke* collects the logic variables
! from the quotation text, so every variable a callback reads
! must be named literally in the quotation; hiding one inside
! a helper word leaves it unbound (measured 2026-12-31).
:: interval-class? ( env a b class -- ? )
    a env at b env at - abs 12 mod class env at = ;

:: same-direction? ( env q1 p1 q2 p2 -- ? )
    q1 env at p1 env at - q2 env at p2 env at - * 0 > ;

! Perfect motion: two voices, both moving the same way, in
! interval class C (7 fifth, 0 octave) at step S and S+1.
! V1 before V2 keeps each pair once.
{ perfect-motion-o V1 V2 S C } {
    { note-o V1 S P1 }
    { note-o V2 S P2 }
    [ [ [ V1 of ] [ V2 of ] bi before? ] invoke* ]
    [ [ S of 1 + ] S1 is ]
    { note-o V1 S1 Q1 }
    { note-o V2 S1 Q2 }
    [ [ P1 P2 C interval-class? ] invoke* ]
    [ [ Q1 Q2 C interval-class? ] invoke* ]
    [ [ Q1 P1 Q2 P2 same-direction? ] invoke* ]
} rule

{ parallel-fifth-o V1 V2 S } { perfect-motion-o V1 V2 S 7 } rule
{ parallel-octave-o V1 V2 S } { perfect-motion-o V1 V2 S 0 } rule

! Negation as failure: V1 must be bound by the note fact
! before the negated goals, or the negation is meaningless.
{ clean-voice-o V1 } {
    { note-o V1 __ __ }
    \+ { parallel-fifth-o V1 __ __ }
    \+ { parallel-fifth-o __ V1 __ }
    \+ { parallel-octave-o V1 __ __ }
    \+ { parallel-octave-o __ V1 __ }
} rule

! Transitive dependency.  No tabling in extra/logic, so a
! cyclic fact base does not terminate; duplicates from
! several derivations are removed by the query words below.
{ dependent-o A B } { depends-o A B } rule
{ dependent-o A B } {
    { depends-o A C }
    { dependent-o C B }
} rule

! query answers f when there are no solutions.
: solutions ( goal -- bindings )
    query dup array? [ ] [ drop { } ] if ;

:: binding-values ( bindings var -- values )
    bindings [ var of ] map members sort ;

:: parallels ( pred -- triples )
    pred V1 V2 S 4array solutions
    [ [ V1 of ] [ V2 of ] [ S of ] tri 3array ]
    map members sort ;

PRIVATE>

: load-note-facts ( facts -- )
    note-o clear-pred
    [ note-o prefix fact ] each ;

: parallel-fifths ( -- triples ) parallel-fifth-o parallels ;

: parallel-octaves ( -- triples ) parallel-octave-o parallels ;

: clean-voices ( -- voices )
    { clean-voice-o V1 } solutions V1 binding-values ;

: load-dependency-facts ( pairs -- )
    depends-o clear-pred
    [ depends-o prefix fact ] each ;

! Everything that (transitively) depends on vocab: the
! impact set when vocab changes.
:: dependents-of ( vocab -- vocabs )
    dependent-o A vocab 3array solutions A binding-values ;

:: dependencies-of ( vocab -- vocabs )
    dependent-o vocab B 3array solutions B binding-values ;

: reset-demo-facts ( -- )
    note-o clear-pred depends-o clear-pred ;
