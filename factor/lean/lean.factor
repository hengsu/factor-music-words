! Factor Music Words -- factor.lean: translate Factor word definitions,
! given as strings, into Lean 4 definitions by symbolic stack execution.
!
! The translator covers a typed subset of Factor (see
! LEAN-BRIDGE-DESIGN.md): literals, quotation syntax, arithmetic and
! comparisons, sequence words, shuffle words (handled exactly by the
! symbolic stack), the map/reduce/filter/curry/call/dip/keep/bi/bi@/
! cleave/compose and if/when/unless combinators, and simple ::
! locals. Words outside the subset are reported as errors, never
! silently mistranslated. Stack-effect declarations are required:
! they give the input and output slots, and a type environment (an
! assoc from slot names to Lean types) gives the types.
!
! Stage 7a (design §13.2 items 1-3) widens the pure-computation
! subset: map-index/any?/all?/count/zip/head/tail/take-while/
! drop-while/group/sort/inv-sort/sort-by/find, association lists
! (type-environment pseudo-type "Assoc K V", modelled as
! List (K × V); at gives an Option, at* gives a defaulted value
! plus a presence flag), and numeric ceiling/floor/round/abs/
! signum/numerator/denominator/>integer/integer?/rational?//i/mod
! with measured Factor semantics (round half away from zero, mod
! truncated).  Helpers core Lean lacks live in the canonical
! prelude asset factor/lean/prelude/bridge-prelude.lean, which the
! bridge embeds verbatim at the top of generated Lean (with a
! content-hash comment), keeping generated files self-contained.
! set-nth is deliberately not translated: it mutates in place and
! leaves no value, which a value translation cannot model.
USING: accessors arrays ascii assocs combinators compiler.units
continuations effects hashtables io io.encodings.utf8 io.files
io.files.info io.files.temp io.launcher io.pipes kernel locals math
math.bitwise math.functions math.order math.parser namespaces parser quotations
regexp sequences sequences.extras sequences.generalizations splitting
strings vectors
vocabs vocabs.loader vocabs.parser words ;
IN: factor.lean

<PRIVATE

! ---------- type strings ----------
! Types are strings.  Canonical internal forms: "List Note" is
! "Phrase"; the pseudo-type "Assoc K V" is "List (K × V)";
! nested applications are written without inner parentheses
! ("List List Rat", "Option List Rat") and (render-type) puts
! the parentheses back for Lean output.

DEFER: (normalize-type)

:: (assoc>list-type) ( type -- type )
    type 6 tail :> rest
    rest "(" head?
    [ "Assoc key type must be a simple type name: " type append throw ]
    when
    rest " " split1 :> v :> k
    "List (" k (normalize-type) " × " v (normalize-type) ")"
    5 narray concat ;

:: (normalize-type) ( type -- type )
    type {
        { [ dup "List Note" = ] [ drop "Phrase" ] }
        { [ dup "List (List Note)" = ] [ drop "List Phrase" ] }
        { [ dup "Assoc " head? ] [ drop type (assoc>list-type) ] }
        { [ dup "List (List " head? over ")" tail? and ]
          [ drop "List List " type 11 tail but-last append
            (normalize-type) ] }
        { [ dup "Option (List " head? over ")" tail? and ]
          [ drop "Option List " type 13 tail but-last append
            (normalize-type) ] }
        { [ dup "List (Option " head? over ")" tail? and ]
          [ drop "List Option " type 13 tail but-last append
            (normalize-type) ] }
        [ ]
    } cond ;

:: (render-type) ( type -- string )
    type "List List " head?
    [ "List (" type 5 tail (render-type) ")" 3append ] [
    type "Option List " head?
    [ "Option (" type 7 tail (render-type) ")" 3append ] [
    type "List Option " head?
    [ "List (" type 5 tail (render-type) ")" 3append ] [
    type ] if ] if ] if ;

:: (elem-type) ( type -- elem-type )
    type "Phrase" = [ "Note" ] [
        type "List " head? [
            type 5 tail :> rest
            rest "(" head? rest ")" tail? and
            [ rest 1 tail but-last ] [ rest ] if
        ] [ "no element type for: " type append throw ] if
    ] if ;

:: (assoc-kv) ( type -- k v )
    type "List (" head? type " × " subseq-of? and [
        type 6 tail but-last " × " split1
    ] [ "not an association-list type (declare Assoc K V): "
        type append throw ] if ;

! The List type of an element type, parenthesised when needed.
:: (list-type) ( etype -- type )
    etype " × " subseq-of? etype " → " subseq-of? or
    [ "List (" etype ")" 3append ]
    [ "List " etype append ] if (normalize-type) ;

! Numeric coercion between Nat / Int / Rat.  Factor numbers are
! one tower; the bridge types are three, so operands and known-word
! arguments are coerced to a common type.  Downward coercions
! follow Factor's own conversions: Rat -> Int is >integer
! (truncation), Int -> Nat is Int.toNat (negative counts, which
! error in Factor, become 0; see lean-docs).
: (numeric-rank) ( type -- rank/f )
    { { "Nat" 0 } { "Int" 1 } { "Rat" 2 } } at ;

DEFER: cast-expr
DEFER: app-expr
DEFER: (etype)
DEFER: (ekind)
DEFER: lit-expr
DEFER: (epart)

:: (coerce) ( expr target -- expr )
    expr (etype) target = [ expr ] [
        ! An integer literal just changes type (1 : Rat) -> (1 : Nat).
        expr (ekind) "lit" =
        expr 2 (epart) [ digit? ] all? and
        target { "Nat" "Int" } member? and
        [ expr 2 (epart) target lit-expr ] [
        expr (etype) (numeric-rank)
        target (numeric-rank) and [
            expr (etype) "Int" = target "Nat" = and
            [ { expr } "Int.toNat" "Nat" app-expr ] [
            expr (etype) "Rat" = target "Int" = and
            [ { expr } "ratTrunc" "Int" app-expr ] [
            expr (etype) "Rat" = target "Nat" = and
            [ { expr } "ratTrunc" "Int" app-expr :> trunc
              { trunc } "Int.toNat" "Nat" app-expr ] [
            expr (etype) "Nat" = target "Int" = and
            [ { expr } "Int.ofNat" "Int" app-expr ] [
            expr target cast-expr ] if ] if ] if ] if
        ] [ "type mismatch: got " expr (etype) append ", want " append
            target append throw ] if
        ] if
    ] if ;

:: (unify-numeric) ( a b -- a' b' type )
    a (etype) (numeric-rank) :> ra
    b (etype) (numeric-rank) :> rb
    ra [ rb ] [ f ] if [
        ra rb max { "Nat" "Int" "Rat" } nth :> t
        a t (coerce) b t (coerce) t
    ] [ a b a (etype) ] if ;

: (ensure-nat) ( expr -- expr ) "Nat" (coerce) ;

! ---------- expressions ----------
! An expression is an array { kind type ... }:
!   { "var"   type name }
!   { "lit"   type text }
!   { "app"   type head args }
!   { "binop" type op a b }
!   { "lam"   type params body }   params: { { name type } ... }
!   { "pair"  type a b }            Note construction (from 2array)
!   { "list2" type a b }            two-element list (from 2array)
!   { "quot"  "Quot" tokens captured }
!   { "cast"  type expr }           numeric cast (expr : type)
!   { "matchopt" type cond t f }    match on an Option condition

:: var-expr ( name type -- expr ) "var" type name 3array ;
:: lit-expr ( text type -- expr ) "lit" type text 3array ;
:: app-expr ( args head type -- expr ) "app" type head args 4array ;
:: binop-expr ( a b op type -- expr ) "binop" type op a b 5 narray ;
:: lam-expr ( params body type -- expr ) "lam" type params body 4array ;
:: pair-expr ( a b type -- expr ) "pair" type a b 4array ;
:: list2-expr ( a b type -- expr ) "list2" type a b 4array ;
:: list1-expr ( a type -- expr ) "list1" type a 3array ;
:: quot-expr ( tokens captured -- expr ) "quot" "Quot" tokens captured 4array ;
:: ite-expr ( cond t f type -- expr ) "ite" type cond t f 5 narray ;
:: arr-expr ( elements type -- expr ) "arr" type elements 3array ;
:: cast-expr ( expr type -- expr ) "cast" type expr 3array ;
:: matchopt-expr ( cond t f type -- expr )
    "matchopt" type cond t f 5 narray ;

: (ekind) ( expr -- kind ) 0 swap nth ;
: (etype) ( expr -- type ) 1 swap nth ;
: (epart) ( expr n -- part ) swap nth ;

: (atomic?) ( expr -- ? )
    (ekind) { "var" "lit" } member? ;

DEFER: (render-arg)

:: (render) ( expr -- string )
    expr (ekind) {
        { "var" [ expr 2 (epart) ] }
        { "lit" [ expr 2 (epart) ] }
        { "app" [
            expr 2 (epart)
            expr 3 (epart) [ (render-arg) ] map " " join
            " " swap 3append ] }
        { "binop" [
            "(" expr 3 (epart) (render) " " expr 2 (epart) " "
            expr 4 (epart) (render) ")" 7 narray concat ] }
        { "lam" [
            "fun "
            expr 2 (epart) [ first ] map " " join append
            " => " expr 3 (epart) (render) 3append ] }
        { "pair" [
            "⟨ " expr 2 (epart) (render) ", "
            expr 3 (epart) (render) " ⟩" 5 narray concat ] }
        { "list2" [
            "[ " expr 2 (epart) (render) ", "
            expr 3 (epart) (render) " ]" 5 narray concat ] }
        { "list1" [
            "[ " expr 2 (epart) (render) " ]" 3append ] }
        { "ite" [
            "(if " expr 2 (epart) (render) " then "
            expr 3 (epart) (render) " else "
            expr 4 (epart) (render) ")" 7 narray concat ] }
        { "arr" [
            "[ " expr 2 (epart) [ (render) ] map ", " join
            " ]" 3append ] }
        { "cast" [
            "(" expr 2 (epart) (render) " : "
            expr (etype) (render-type) ")" 5 narray concat ] }
        { "matchopt" [
            "(match " expr 2 (epart) (render)
            " with | some _ => " expr 3 (epart) (render)
            " | none => " expr 4 (epart) (render) ")"
            7 narray concat ] }
        [ drop "cannot render a raw quotation" throw ]
    } case ;

:: (render-arg) ( expr -- string )
    expr (atomic?) [ expr (render) ]
    [ expr (render) "(" ")" surround ] if ;

! ---------- names and types ----------

:: (lean-name) ( name -- lean-name )
    name "-" split :> parts
    parts first
    parts rest [ capitalize ] map [ append ] each
    "(" "" replace ")" "" replace "^" "Pow" replace ;

:: (slot-type) ( types slot -- type )
    slot dup "'" tail? [ but-last ] when :> base
    base types at* [ (normalize-type) ]
    [ drop "no Lean type for slot: " base append throw ] if ;

:: (var-names) ( slots -- names )
    H{ } clone :> totals
    H{ } clone :> seen
    slots [ :> s s totals at 0 or 1 + :> c c s totals set-at ] each
    slots [
        :> s
        s seen at 0 or 1 + :> n
        n s seen set-at
        s totals at 1 >
        [ s n number>string append ] [ s ] if
    ] map ;

! ---------- the translator state ----------

TUPLE: translator
    exprs table types vocabs counter used out-type locals ;

:: (new-translator) ( types vocabs table out-type -- tr )
    translator new
    V{ } clone >>exprs
    table >>table
    types >>types
    vocabs >>vocabs
    0 >>counter
    { } clone >>used
    out-type >>out-type
    { } clone >>locals ;

:: (push!) ( tr expr -- tr ) tr expr tr exprs>> push ;
:: (pop!) ( tr -- tr expr ) tr tr exprs>> pop ;

:: (mark-used) ( tr name -- tr )
    tr dup used>> name suffix >>used ;

:: (fresh-name) ( tr base -- tr name )
    base tr used>> member? [
        tr counter>> 1 + :> n
        tr n >>counter drop
        base n number>string append :> cand
        tr cand (mark-used) cand
    ] [ tr base (mark-used) base ] if ;

:: (pop-n) ( tr n -- tr args )
    V{ } clone :> acc
    n [ tr (pop!) acc push drop ] times
    tr acc >array reverse ;

! ---------- parsing the definition header ----------

:: (parse-header) ( text -- name locals? in-slots out-slots body )
    text "\n" " " replace [ blank? ] trim :> t
    t "::" head? :> locals?
    t locals? [ 2 tail ] [ 1 tail ] if [ blank? ] trim :> rest1
    rest1 split-words harvest first :> name
    rest1 name length tail [ blank? ] trim :> rest2
    CHAR: ( rest2 index :> oi
    CHAR: ) rest2 index :> ci
    oi 1 + ci rest2 subseq [ blank? ] trim :> effect
    effect "--" split-subseq :> halves
    halves first split-words harvest :> in-slots
    halves second split-words harvest :> out-slots
    ci 1 + rest2 length rest2 subseq [ blank? ] trim :> after
    after dup ";" tail? [ but-last [ blank? ] trim ] when :> body
    name locals? in-slots out-slots body ;

:: (word-known?) ( tr name -- ? )
    name search [ drop t ]
    [ tr vocabs>> "factor.lean.locals" suffix
      [ lookup-vocab ] map [ ] filter
      [ name swap lookup-word ] any? ]
    if* ;

:: (ensure-local-words) ( tr names -- )
    [
        "factor.lean.locals" create-vocab drop
        names [ dup tr swap (word-known?)
            [ drop ] [ "factor.lean.locals" create-word drop ] if
        ] each
    ] with-compilation-unit ;

:: (body>tokens) ( tr body -- tr tokens )
    tr tr locals>> keys (ensure-local-words)
    "factor.lean.locals" use-vocab
    tr vocabs>> [ use-vocab ] each
    tr vocabs>> [ ".private" append dup lookup-vocab
        [ use-vocab ] [ drop ] if ] each
    tr body string-lines parse-lines array>> ;

! ---------- symbolic execution ----------

DEFER: (exec-tokens)
DEFER: (exec-word)

:: (exec-number) ( tr n -- tr )
    tr
    n integer? [ n number>string ]
    [ "( " n numerator number>string "/" n denominator number>string
      " : Rat)" 5 narray concat ] if
    "Rat" lit-expr (push!) ;

: (exec-string) ( tr string -- tr )
    "\"" swap append "\"" append "String" lit-expr (push!) ;

:: (exec-quotation) ( tr quot -- tr )
    tr quot array>> { } quot-expr (push!) ;

:: (quot>lambda) ( tr quot inputs -- tr lam )
    tr exprs>> :> saved
    tr V{ } clone >>exprs drop
    inputs [ first2 var-expr tr swap (push!) drop ] each
    quot 3 (epart) [ tr swap (push!) drop ] each
    tr quot 2 (epart) (exec-tokens) :> tr2
    tr2 exprs>> :> result
    result length 1 =
    [ "quotation must leave exactly one value" throw ] unless
    tr2 saved >>exprs drop
    inputs result first dup (etype) lam-expr tr2 swap ;

! Like (quot>lambda), but the quotation leaves two values, which
! become a pair (for assoc-map, whose quotation leaves key' value').
:: (quot>lambda2) ( tr quot inputs -- tr lam )
    tr exprs>> :> saved
    tr V{ } clone >>exprs drop
    inputs [ first2 var-expr tr swap (push!) drop ] each
    quot 3 (epart) [ tr swap (push!) drop ] each
    tr quot 2 (epart) (exec-tokens) :> tr2
    tr2 exprs>> :> result
    result length 2 =
    [ "quotation must leave exactly two values" throw ] unless
    tr2 saved >>exprs drop
    result first result second
    result first (etype) " × " result second (etype) 3append
    pair-expr :> body
    inputs body body (etype) lam-expr tr2 swap ;

:: (exec-binop) ( tr op -- tr )
    tr (pop!) :> b (pop!) :> a
    op "/" = [
        ! Factor / is rational division even on integers.
        a "Rat" (coerce) b "Rat" (coerce) op "Rat" binop-expr (push!)
    ] [
        op "++" = a (etype) (numeric-rank) or [
            a b (unify-numeric) :> t :> b2 :> a2
            a2 (etype) b2 (etype) = [
                a2 b2 op t binop-expr (push!)
            ] [ "operands have different types: " a (etype) append
                " and " append b (etype) append throw ] if
        ] [ "arithmetic on non-numeric type: " a (etype) append
            throw ] if
    ] if ;

:: (exec-map) ( tr -- tr )
    tr (pop!) :> q (pop!) :> seq
    seq (etype) (elem-type) :> etype
    etype "Note" = [ "n" ] [ "x" ] if (fresh-name) :> vname
    q vname etype 2array 1array (quot>lambda) :> lam
    { lam seq } "List.map"
    lam (etype) (list-type) app-expr (push!) ;

:: (exec-reduce) ( tr -- tr )
    tr (pop!) :> q (pop!) :> init (pop!) :> seq
    seq (etype) (elem-type) :> etype
    init (ekind) "nil" =
    [ "[]" "List " etype append (normalize-type) lit-expr ]
    [ init ] if :> init2
    etype "Note" = [ "n" ] [ "x" ] if (fresh-name) :> vname
    "acc" init2 (etype) 2array vname etype 2array 2array :> inputs
    q inputs (quot>lambda) :> lam
    { lam init2 seq } "List.foldl" init2 (etype) app-expr (push!) ;

:: (exec-curry) ( tr -- tr )
    tr (pop!) :> q (pop!) :> obj
    q 2 (epart) q 3 (epart) obj suffix quot-expr (push!) ;

:: (exec-quot-inline) ( tr q -- tr )
    q 3 (epart) [ tr swap (push!) drop ] each
    tr q 2 (epart) (exec-tokens) ;

:: (exec-call) ( tr -- tr )
    tr (pop!) :> q
    q (ekind) "quot" = [ q (exec-quot-inline) ]
    [ q (etype) " → " subseq-of?
      [ q (ekind) "var" =
        [ (pop!) :> arg
          arg 1array q (render)
          q (etype) " → " split-subseq second app-expr (push!) ]
        [ "untranslatable: call on a computed function value" throw ]
        if ]
      [ "untranslatable: call on a non-quotation" throw ]
      if ]
    if ;

:: (exec-dip) ( tr -- tr )
    tr (pop!) :> q (pop!) :> x
    q (exec-quot-inline) x (push!) ;

:: (exec-keep) ( tr -- tr )
    tr (pop!) :> q (pop!) :> x
    x (push!) q (exec-quot-inline) x (push!) ;

:: (exec-2array) ( tr -- tr )
    tr (pop!) :> b (pop!) :> a
    tr out-type>> {
        { "Note" [ a b "Note" pair-expr (push!) ] }
        { "List Phrase" [ a b "List Phrase" list2-expr (push!) ] }
        [ drop a b a (etype) " × " b (etype) 3append
          pair-expr (push!) ]
    } case ;

:: (exec-known) ( tr name -- tr )
    name tr table>> at* :> found :> entry
    found [ "untranslatable word: " name append throw ] unless
    entry 1 swap nth :> in-types
    tr in-types length (pop-n) :> args
    args in-types zip [ first2 (coerce) ] map :> args2
    args2 entry 0 swap nth entry 2 swap nth app-expr (push!) ;

! ---------- Stage 2: shuffles (exact, on the symbolic stack) ----------

:: (exec-dup) ( tr -- tr ) tr (pop!) :> a a (push!) a (push!) ;
:: (exec-drop) ( tr -- tr ) tr (pop!) drop ;
:: (exec-swap) ( tr -- tr )
    tr (pop!) :> b (pop!) :> a b (push!) a (push!) ;
:: (exec-over) ( tr -- tr )
    tr (pop!) :> b (pop!) :> a a (push!) b (push!) a (push!) ;
:: (exec-nip) ( tr -- tr ) tr (pop!) :> b (pop!) drop b (push!) ;
:: (exec-tuck) ( tr -- tr )
    tr (pop!) :> b (pop!) :> a b (push!) a (push!) b (push!) ;
:: (exec-rot) ( tr -- tr )
    tr (pop!) :> c (pop!) :> b (pop!) :> a
    b (push!) c (push!) a (push!) ;
:: (exec--rot) ( tr -- tr )
    tr (pop!) :> c (pop!) :> b (pop!) :> a
    c (push!) a (push!) b (push!) ;
:: (exec-pick) ( tr -- tr )
    tr (pop!) :> c (pop!) :> b (pop!) :> a
    a (push!) b (push!) c (push!) a (push!) ;
:: (exec-2dup) ( tr -- tr )
    tr 2 (pop-n) :> ab
    ab ab append [ tr swap (push!) drop ] each ;
:: (exec-2drop) ( tr -- tr ) tr 2 (pop-n) drop ;
:: (exec-2swap) ( tr -- tr )
    tr 4 (pop-n) :> abcd
    2 abcd length abcd subseq 0 2 abcd subseq append
    [ tr swap (push!) drop ] each ;

! ---------- Stage 2: comparisons, min/max, zero? ----------

:: (exec-cmp) ( tr lean-op -- tr )
    tr (pop!) :> b (pop!) :> a
    a b (unify-numeric) :> t :> b2 :> a2
    a2 (etype) b2 (etype) = [
        a2 b2 lean-op "Prop" binop-expr (push!)
    ] [ "comparison of different types: " a (etype) append
        " and " append b (etype) append throw ] if ;

:: (exec-minmax) ( tr name -- tr )
    tr (pop!) :> b (pop!) :> a
    a b (unify-numeric) :> t :> b2 :> a2
    { a2 b2 } name t app-expr (push!) ;

:: (exec-zero?) ( tr -- tr )
    tr (pop!) :> e
    e "0" "Rat" lit-expr "=" "Prop" binop-expr (push!) ;

! ---------- Stage 2: branches (if / when / unless) ----------

:: (run-branch) ( tr q base -- tr results )
    tr exprs>> :> saved
    tr base clone >>exprs drop
    q 3 (epart) [ tr swap (push!) drop ] each
    tr q 2 (epart) (exec-tokens) :> tr2
    tr2 exprs>> :> results
    tr2 saved >>exprs drop
    tr2 results ;

:: (branch-result) ( cond t f -- expr )
    t f = [ t ] [
        t (etype) f (etype) =
        [ "if branches disagree on a value's type" throw ] unless
        ! An Option condition (from at/find) matches on some/none;
        ! the value inside is not bound in the branch, so the
        ! dup-and-use idiom does not translate (see lean-docs).
        cond (etype) "Option " head?
        [ cond t f t (etype) matchopt-expr ]
        [ cond t f t (etype) ite-expr ] if
    ] if ;

:: (zip-branches) ( tr cond tres fres -- tr )
    tres length fres length =
    [ "if branches leave different stack shapes" throw ] unless
    tr V{ } clone >>exprs drop
    tres >array fres >array [
        :> f :> t cond t f (branch-result) tr swap (push!) drop
    ] 2each
    tr ;

:: (exec-conditional) ( tr tq fq cond -- tr )
    tr exprs>> clone :> base
    tr tq base (run-branch) :> tres
    fq base (run-branch) :> fres
    cond tres fres (zip-branches) ;

:: (exec-if) ( tr -- tr )
    tr (pop!) :> fq (pop!) :> tq (pop!) :> cond
    tq fq cond (exec-conditional) ;

:: (exec-when) ( tr -- tr )
    tr (pop!) :> q (pop!) :> cond
    q { } { } quot-expr cond (exec-conditional) ;

:: (exec-unless) ( tr -- tr )
    tr (pop!) :> q (pop!) :> cond
    { } { } quot-expr q cond (exec-conditional) ;

! ---------- Stage 2: bi / bi@ / cleave / compose ----------

:: (branch-extras) ( base full -- extras )
    base length full length full subseq ;

:: (exec-bi) ( tr -- tr )
    tr (pop!) :> q2 (pop!) :> q1 (pop!) :> x
    tr exprs>> clone :> base
    base x suffix :> basex
    q1 basex (run-branch) :> full1
    q2 basex (run-branch) :> full2
    base full1 (branch-extras) :> r1
    base full2 (branch-extras) :> r2
    base >>exprs
    r1 [ tr swap (push!) drop ] each
    r2 [ tr swap (push!) drop ] each ;

:: (exec-bi@) ( tr -- tr )
    tr (pop!) :> q (pop!) :> y (pop!) :> x
    tr exprs>> clone :> base
    q base x suffix (run-branch) :> full1
    q base y suffix (run-branch) :> full2
    base full1 (branch-extras) :> r1
    base full2 (branch-extras) :> r2
    base >>exprs
    r1 [ tr swap (push!) drop ] each
    r2 [ tr swap (push!) drop ] each ;

:: (cleave-extras) ( tr base basex quots -- tr extras )
    quots empty? [ tr { } ] [
        tr quots first basex (run-branch) :> full
        base full (branch-extras) :> e1
        base basex quots rest (cleave-extras) :> rest-extras
        e1 rest-extras append
    ] if ;

:: (exec-cleave) ( tr -- tr )
    tr (pop!) :> arr (pop!) :> x
    tr exprs>> clone :> base
    base x suffix :> basex
    base basex arr 2 (epart) (cleave-extras) :> extras
    base >>exprs
    extras [ tr swap (push!) drop ] each ;

:: (quot-tokens*) ( q -- tokens )
    q 3 (epart) [ "factor.lean.push" swap 2array ] map
    q 2 (epart) append ;

:: (exec-compose) ( tr -- tr )
    tr (pop!) :> q2 (pop!) :> q1
    q1 (quot-tokens*) q2 (quot-tokens*) append { } quot-expr (push!) ;

:: (push-token?) ( token -- ? )
    token array? [
        token length 0 >
        [ token first "factor.lean.push" = ] [ f ] if
    ] [ f ] if ;

! ---------- Stage 2: more sequence words ----------

! A predicate quotation as a Bool-valued lambda: a Prop-valued
! body (from comparisons) is wrapped in decide.
:: (pred-lambda) ( tr q etype -- tr lam )
    tr etype "Note" = [ "n" ] [ "x" ] if (fresh-name) :> vname
    q vname etype 2array 1array (quot>lambda) :> lam
    lam 3 (epart) (etype) "Prop" = [
        lam 3 (epart) 1array "decide" "Bool" app-expr :> dbody
        lam 2 (epart) dbody "Bool" lam-expr
    ] [ lam ] if ;

:: (exec-filter) ( tr -- tr )
    tr (pop!) :> q (pop!) :> seq
    q seq (etype) (elem-type) (pred-lambda) :> lam
    { lam seq } "List.filter"
    seq (etype) (normalize-type) app-expr (push!) ;

:: (exec-length) ( tr -- tr )
    tr (pop!) :> seq
    { seq } "List.length" "Nat" app-expr (push!) ;

:: (exec-rest) ( tr -- tr )
    tr (pop!) :> seq
    { seq } "List.tail" seq (etype) app-expr (push!) ;

:: (pair-type?) ( type -- ? )
    type " × " subseq-of?
    type "List " head? not and
    type "Option " head? not and ;

:: (exec-first) ( tr -- tr )
    tr (pop!) :> e
    e (etype) "Note" = [
        { e } "Note.pitch" "Rat" app-expr (push!)
    ] [
        e (etype) (pair-type?) [
            { e } "Prod.fst"
            e (etype) " × " split1 drop app-expr (push!)
        ] [
            { e } "List.head!" e (etype) (elem-type)
            app-expr (push!)
        ] if
    ] if ;

:: (exec-second) ( tr -- tr )
    tr (pop!) :> e
    e (etype) "Note" = [
        { e } "Note.dur" "Rat" app-expr (push!)
    ] [
        e (etype) (pair-type?) [
            { e } "Prod.snd"
            e (etype) " × " split1 nip app-expr (push!)
        ] [
            { e } "List.tail" e (etype) app-expr
            1array "List.head!" e (etype) (elem-type)
            app-expr (push!)
        ] if
    ] if ;

! A default value of the given type, for getD-style modelling
! (nth, at*): where Factor would error or give f, the translation
! gives this default; correct code never observes it.
:: (default-text) ( type -- text )
    type {
        { "Note" [ "⟨1, 1⟩" ] }
        { "Bool" [ "false" ] }
        { "Phrase" [ "[]" ] }
        { "String" [ "\"\"" ] }
        [ drop
            type "List " head? [ "[]" ] [
            type "Option " head? [ "none" ] [
            type (pair-type?) [
                type " × " split1 :> v :> k
                "⟨" k (default-text) ", " v (default-text) "⟩"
                5 narray concat
            ] [ "0" ] if ] if ] if ]
    } case ;

:: (exec-nth) ( tr -- tr )
    tr (pop!) :> seq (pop!) :> idx
    seq (etype) (elem-type) :> etype
    etype (default-text) etype lit-expr :> dflt
    idx (ensure-nat) :> idx2
    { seq idx2 dflt } "List.getD" etype app-expr (push!) ;

:: (exec-cons) ( tr -- tr )
    tr (pop!) :> seq (pop!) :> elt
    elt seq "::" seq (etype) binop-expr (push!) ;

:: (exec-empty?) ( tr -- tr )
    tr (pop!) :> seq
    { seq } "List.isEmpty" "Bool" app-expr (push!) ;

! ---------- array literals (for cleave and data) ----------

:: (token>expr) ( tr token -- tr expr )
    tr exprs>> :> saved
    tr V{ } clone >>exprs drop
    tr token 1array (exec-tokens) :> tr2
    tr2 exprs>> :> result
    result length 1 =
    [ "array element must leave exactly one value" throw ] unless
    tr2 saved >>exprs drop
    tr2 result first ;

:: (exec-array) ( tr token -- tr )
    tr token [
        dup quotation? [ array>> { } quot-expr ]
        [ tr swap (token>expr) nip ] if
    ] map :> elts
    elts empty?
    [ { "nil" "List ?" } (push!) ]
    [ elts [ (ekind) "quot" = ] all?
      [ elts "List Quot" arr-expr (push!) ]
      [ elts [ (etype) ] map :> tys
        tys [ tys first = ] all?
        [ elts tys first (list-type) arr-expr (push!) ]
        [ elts length 2 = [
            elts first elts second
            tys first " × " tys second 3append pair-expr (push!)
          ] [ "array literal elements have different types" throw ] if ]
        if ]
      if ]
    if ;

:: (exec-bool) ( tr token -- tr )
    tr token "true" "false" ? "Bool" lit-expr (push!) ;

:: (exec-1array) ( tr -- tr )
    tr (pop!) :> e
    e e (etype) (list-type) list1-expr (push!) ;

:: (exec-replicate) ( tr -- tr )
    tr (pop!) :> q (pop!) :> n
    q V{ } clone (run-branch) :> results
    results length 1 =
    [ "replicate quotation must leave exactly one value" throw ] unless
    results first :> e
    n (ensure-nat) :> n2
    { n2 e } "List.replicate" e (etype) (list-type)
    app-expr (push!) ;

:: (exec-concat) ( tr -- tr )
    tr (pop!) :> s
    { s } "List.flatten" s (etype) (elem-type) app-expr (push!) ;

:: (exec-iota) ( tr -- tr )
    tr (pop!) :> n
    n (ensure-nat) 1array "List.range" "List Nat" app-expr (push!) ;

:: (exec-fill) ( tr -- tr )
    tr (pop!) :> elt (pop!) :> n
    n (ensure-nat) :> n2
    { n2 elt } "List.replicate" elt (etype) (list-type)
    app-expr (push!) ;

:: (exec-member?) ( tr -- tr )
    tr (pop!) :> seq (pop!) :> elt
    { seq elt } "List.contains" "Bool" app-expr (push!) ;

:: (exec-suffix) ( tr -- tr )
    tr (pop!) :> elt (pop!) :> seq
    { seq elt } "List.concat" seq (etype) app-expr (push!) ;

:: (exec-index) ( tr -- tr )
    tr (pop!) :> seq (pop!) :> obj
    { obj seq } "List.idxOf" "Nat" app-expr (push!) ;

:: (exec-not) ( tr -- tr )
    tr (pop!) :> e
    e (etype) {
        { "Bool" [ { e } "not" "Bool" app-expr (push!) ] }
        { "Prop" [ { e } "Not" "Prop" app-expr (push!) ] }
        [ drop "untranslatable: not on " e (etype) append throw ]
    } case ;

! ---------- Stage 7a: sequence combinators ----------
! Each rule cites the Factor stack effect and the Lean counterpart.
! Factor head/tail error when n exceeds the length; List.take/drop
! are total and return the whole list / empty list there instead
! (documented divergence, like nth's getD default).

:: (exec-map-index) ( tr -- tr )
    ! map-index ( seq quot -- seq' ), quot ( elt i -- elt' );
    ! List.mapIdx takes the index first, so binders swap.
    tr (pop!) :> q (pop!) :> seq
    seq (etype) (elem-type) :> etype
    etype "Note" = [ "n" ] [ "x" ] if (fresh-name) :> vname
    "i" (fresh-name) :> iname
    q vname etype 2array iname "Nat" 2array 2array
    (quot>lambda) :> lam
    lam 2 (epart) reverse lam 3 (epart) lam (etype) lam-expr :> lam2
    { lam2 seq } "List.mapIdx"
    lam (etype) (list-type) app-expr (push!) ;

:: (exec-any?) ( tr -- tr )
    ! any? ( seq quot -- ? ) -> List.any
    tr (pop!) :> q (pop!) :> seq
    q seq (etype) (elem-type) (pred-lambda) :> lam
    { seq lam } "List.any" "Bool" app-expr (push!) ;

:: (exec-all?) ( tr -- tr )
    ! all? ( seq quot -- ? ) -> List.all
    tr (pop!) :> q (pop!) :> seq
    q seq (etype) (elem-type) (pred-lambda) :> lam
    { seq lam } "List.all" "Bool" app-expr (push!) ;

:: (exec-count) ( tr -- tr )
    ! count ( seq quot -- n ) -> List.countP
    tr (pop!) :> q (pop!) :> seq
    q seq (etype) (elem-type) (pred-lambda) :> lam
    { lam seq } "List.countP" "Nat" app-expr (push!) ;

:: (exec-zip) ( tr -- tr )
    ! zip ( seq1 seq2 -- pairs ) -> List.zip; pairs are Prod.
    tr (pop!) :> b (pop!) :> a
    { a b } "List.zip"
    "List (" a (etype) (elem-type) " × " b (etype) (elem-type) ")"
    5 narray concat (normalize-type) app-expr (push!) ;

:: (exec-head) ( tr -- tr )
    ! head ( seq n -- headseq ) -> List.take
    tr (pop!) :> n (pop!) :> seq
    n (ensure-nat) :> n2
    { n2 seq } "List.take" seq (etype) app-expr (push!) ;

:: (exec-tail) ( tr -- tr )
    ! tail ( seq n -- tailseq ) -> List.drop
    tr (pop!) :> n (pop!) :> seq
    n (ensure-nat) :> n2
    { n2 seq } "List.drop" seq (etype) app-expr (push!) ;

:: (exec-take-while) ( tr -- tr )
    ! take-while ( seq quot -- headseq ) -> List.takeWhile
    tr (pop!) :> q (pop!) :> seq
    q seq (etype) (elem-type) (pred-lambda) :> lam
    { lam seq } "List.takeWhile" seq (etype) app-expr (push!) ;

:: (exec-drop-while) ( tr -- tr )
    ! drop-while ( seq quot -- tailseq ) -> List.dropWhile
    tr (pop!) :> q (pop!) :> seq
    q seq (etype) (elem-type) (pred-lambda) :> lam
    { lam seq } "List.dropWhile" seq (etype) app-expr (push!) ;

:: (exec-group) ( tr -- tr )
    ! group ( seq n -- groups ) -> prelude chunk (Factor errors
    ! for n = 0; chunk 0 xs = [] there, see prelude).
    tr (pop!) :> n (pop!) :> seq
    n (ensure-nat) :> n2
    { n2 seq } "chunk"
    "List " seq (etype) append (normalize-type) app-expr (push!) ;

! The comparator table: element type -> Bool-valued ≤ expression.
! Numeric/String/Bool use decide (≤); lists (including strings in
! the future List Nat model, and Phrase) use prelude lexLe
! recursively.  Anything else (Note, pairs, Option) has no order
! here and is reported.
:: (comparator) ( tr type -- tr expr )
    type { "Rat" "Nat" "Int" "String" "Bool" } member? [
        tr "a" (fresh-name) :> an "b" (fresh-name) :> bn
        an type var-expr bn type var-expr "≤" "Prop" binop-expr
        1array "decide" "Bool" app-expr :> body
        an type 2array bn type 2array 2array body "Bool" lam-expr
    ] [
        type "Phrase" = [ "List Note" ] [ type ] if :> t2
        t2 "List " head? [
            tr t2 (elem-type) (comparator) :> inner
            { inner } "lexLe" "Bool" app-expr
        ] [ "no order for element type: " type append throw ] if
    ] if ;

:: (flip-comparator) ( tr cmp etype -- tr expr )
    tr "a" (fresh-name) :> an "b" (fresh-name) :> bn
    bn etype var-expr :> bv an etype var-expr :> av
    { bv av } "(" cmp (render) ")" 3append "Bool" app-expr :> body
    an etype 2array bn etype 2array 2array body "Bool" lam-expr ;

:: (exec-sort) ( tr inv? -- tr )
    ! sort / inv-sort ( seq -- sorted ) -> List.mergeSort with the
    ! comparator for the element type (both stable, measured).
    tr (pop!) :> seq
    seq (etype) (elem-type) (comparator) :> cmp
    inv? [ cmp seq (etype) (elem-type) (flip-comparator) ]
    [ cmp ] if :> cmp2
    { seq cmp2 } "List.mergeSort" seq (etype) app-expr (push!) ;

:: (exec-sort-by) ( tr -- tr )
    ! sort-by ( seq quot -- sorted ), quot ( elt -- key ) extracts
    ! the key; comparator chosen by the key expression's type.
    tr (pop!) :> q (pop!) :> seq
    seq (etype) (elem-type) :> etype
    etype "Note" = [ "n" ] [ "x" ] if (fresh-name) :> vname
    q vname etype 2array 1array (quot>lambda) :> keylam
    keylam (etype) (comparator) :> cmp
    "a" (fresh-name) :> an "b" (fresh-name) :> bn
    "(" keylam (render) ")" 3append :> keyhead
    an etype var-expr 1array keyhead keylam (etype) app-expr :> ka
    bn etype var-expr 1array keyhead keylam (etype) app-expr :> kb
    { ka kb } "(" cmp (render) ")" 3append "Bool" app-expr :> body
    an etype 2array bn etype 2array 2array body "Bool" lam-expr
    :> cmp2
    { seq cmp2 } "List.mergeSort" seq (etype) app-expr (push!) ;

:: (exec-find) ( tr -- tr )
    ! find ( seq quot -- i elt/f ): modelled honestly as two
    ! Options, Option Nat and Option elt (Factor gives f f when
    ! nothing matches).  Use with if/when/unless on either.
    tr (pop!) :> q (pop!) :> seq
    seq (etype) (elem-type) :> etype
    q etype (pred-lambda) :> lam
    { lam seq } "findOpt"
    "Option (Nat × " etype append ")" append app-expr :> found
    "Prod.fst" "Nat" lit-expr :> fst-lit
    { fst-lit found } "Option.map" "Option Nat" app-expr (push!)
    "Prod.snd" etype lit-expr :> snd-lit
    { snd-lit found } "Option.map"
    "Option " etype append (normalize-type) app-expr (push!) ;

! ---------- Stage 7a: association lists ----------
! Declared as "Assoc K V", modelled as List (K × V); prelude
! assocAt/assocKey/assocKeys/assocValues/assocMap/assocFilter.
! Key types need a BEq instance in Lean (Rat/Nat/Int/String/Bool
! and lists of those have one; Note does not).

:: (exec-at) ( tr -- tr )
    ! at ( key assoc -- value/f ) -> Option V
    tr (pop!) :> assoc (pop!) :> key
    assoc (etype) (assoc-kv) :> v :> k
    key k (coerce) :> key2
    { key2 assoc } "assocAt"
    "Option " v append (normalize-type) app-expr (push!) ;

:: (exec-at*) ( tr -- tr )
    ! at* ( key assoc -- value/f ? ): value slot is the stored
    ! value, or a type default when absent (getD modelling, as
    ! with nth); the flag says whether the key was present.
    ! Correct code checks the flag before using the value.
    tr (pop!) :> assoc (pop!) :> key
    assoc (etype) (assoc-kv) :> v :> k
    key k (coerce) :> key2
    { key2 assoc } "assocAt"
    "Option " v append (normalize-type) app-expr :> opt
    v (default-text) v lit-expr :> dflt
    { opt dflt } "Option.getD" v app-expr (push!)
    { opt } "Option.isSome" "Bool" app-expr (push!) ;

:: (exec-key?) ( tr -- tr )
    ! key? ( key assoc -- ? ) -> assocKey
    tr (pop!) :> assoc (pop!) :> key
    assoc (etype) (assoc-kv) :> v :> k
    key k (coerce) :> key2
    { key2 assoc } "assocKey" "Bool" app-expr (push!) ;

:: (exec-keys) ( tr -- tr )
    ! keys ( assoc -- keys ) -> assocKeys
    tr (pop!) :> assoc
    assoc (etype) (assoc-kv) :> v :> k
    { assoc } "assocKeys" k (list-type) app-expr (push!) ;

:: (exec-values) ( tr -- tr )
    ! values ( assoc -- values ) -> assocValues
    tr (pop!) :> assoc
    assoc (etype) (assoc-kv) :> v :> k
    { assoc } "assocValues" v (list-type) app-expr (push!) ;

:: (exec-assoc-map) ( tr -- tr )
    ! assoc-map ( assoc quot -- assoc' ), quot ( k v -- k' v' )
    tr (pop!) :> q (pop!) :> assoc
    assoc (etype) (assoc-kv) :> v :> k
    "k" (fresh-name) :> kn "v" (fresh-name) :> vn
    q kn k 2array vn v 2array 2array (quot>lambda2) :> lam
    { lam assoc } "assocMap"
    "List (" lam (etype) append ")" append (normalize-type)
    app-expr (push!) ;

:: (exec-assoc-filter) ( tr -- tr )
    ! assoc-filter ( assoc quot -- assoc' ), quot ( k v -- ? )
    tr (pop!) :> q (pop!) :> assoc
    assoc (etype) (assoc-kv) :> v :> k
    "k" (fresh-name) :> kn "v" (fresh-name) :> vn
    q kn k 2array vn v 2array 2array (quot>lambda) :> lam
    lam 3 (epart) (etype) "Prop" = [
        lam 3 (epart) 1array "decide" "Bool" app-expr :> dbody
        lam 2 (epart) dbody "Bool" lam-expr :> lam
    ] when
    { lam assoc } "assocFilter" assoc (etype) app-expr (push!) ;

! ---------- Stage 7a: numeric ----------
! Measured Factor semantics: ceiling/floor are the usual bounds,
! round is half away from zero, >integer truncates toward zero,
! /i and mod are truncated (sign of the dividend).  Division by
! zero errors in Factor; the Lean counterparts are total
! (Int.tdiv x 0 = 0, ratMod x 0 = x), a documented divergence.

:: (exec-ceil-floor-round) ( tr head -- tr )
    tr (pop!) :> e
    e "Rat" (coerce) 1array head "Int" app-expr (push!) ;

:: (exec-abs) ( tr -- tr )
    tr (pop!) :> e
    e (etype) {
        { "Rat" [ { e } "ratAbs" "Rat" app-expr (push!) ] }
        { "Int" [ { e } "intAbs" "Int" app-expr (push!) ] }
        { "Nat" [ e (push!) ] }
        [ drop "abs on non-numeric type: " e (etype) append throw ]
    } case ;

:: (exec-signum) ( tr -- tr )
    tr (pop!) :> e
    e (etype) {
        { "Rat" [ { e } "ratSignum" "Int" app-expr (push!) ] }
        { "Int" [ { e } "intSignum" "Int" app-expr (push!) ] }
        { "Nat" [ { e } "natSignum" "Int" app-expr (push!) ] }
        [ drop "signum on non-numeric type: " e (etype) append throw ]
    } case ;

:: (exec-numerator) ( tr -- tr )
    tr (pop!) :> e
    e (etype) {
        { "Rat" [ { e } "Rat.num" "Int" app-expr (push!) ] }
        { "Int" [ e (push!) ] }
        { "Nat" [ { e } "Int.ofNat" "Int" app-expr (push!) ] }
        [ drop "numerator on non-numeric type: " e (etype) append
          throw ]
    } case ;

:: (exec-denominator) ( tr -- tr )
    tr (pop!) :> e
    e (etype) {
        { "Rat" [ { e } "Rat.den" "Nat" app-expr (push!) ] }
        { "Int" [ "1" "Nat" lit-expr (push!) ] }
        { "Nat" [ "1" "Nat" lit-expr (push!) ] }
        [ drop "denominator on non-numeric type: " e (etype) append
          throw ]
    } case ;

:: (exec->integer) ( tr -- tr )
    tr (pop!) :> e
    e "Int" (coerce) (push!) ;

:: (exec-integer?) ( tr -- tr )
    ! Static folding where the type decides; a Rat value is an
    ! integer exactly when its denominator is 1.
    tr (pop!) :> e
    e (etype) {
        { "Rat" [ { e } "ratIsInteger" "Bool" app-expr (push!) ] }
        { "Int" [ "true" "Bool" lit-expr (push!) ] }
        { "Nat" [ "true" "Bool" lit-expr (push!) ] }
        [ drop "false" "Bool" lit-expr (push!) ]
    } case ;

:: (exec-rational?) ( tr -- tr )
    tr (pop!) :> e
    e (etype) (numeric-rank)
    [ "true" ] [ "false" ] if "Bool" lit-expr (push!) ;

:: (exec-mod) ( tr -- tr )
    ! mod ( a b -- r ): truncated remainder (measured -7 mod 2 = -1)
    tr (pop!) :> b (pop!) :> a
    a b (unify-numeric) :> t :> b2 :> a2
    t {
        { "Nat" [ a2 b2 "%" "Nat" binop-expr (push!) ] }
        { "Int" [ { a2 b2 } "Int.tmod" "Int" app-expr (push!) ] }
        { "Rat" [ { a2 b2 } "ratMod" "Rat" app-expr (push!) ] }
        [ drop "mod on non-numeric type: " t append throw ]
    } case ;

:: (exec-idiv) ( tr -- tr )
    ! /i ( a b -- q ): truncated integer division
    tr (pop!) :> b (pop!) :> a
    a b (unify-numeric) :> t :> b2 :> a2
    t {
        { "Nat" [ a2 b2 "/" "Nat" binop-expr (push!) ] }
        { "Int" [ { a2 b2 } "Int.tdiv" "Int" app-expr (push!) ] }
        { "Rat" [
            a2 b2 "/" "Rat" binop-expr 1array "ratTrunc" "Int"
            app-expr (push!) ] }
        [ drop "/i on non-numeric type: " t append throw ]
    } case ;

:: (exec-divmod) ( tr -- tr )
    ! /mod ( a b -- q r ): truncated quotient and remainder
    tr (pop!) :> b (pop!) :> a
    a b (unify-numeric) :> t :> b2 :> a2
    t {
        { "Nat" [
            a2 b2 "/" "Nat" binop-expr (push!)
            a2 b2 "%" "Nat" binop-expr (push!) ] }
        { "Int" [
            { a2 b2 } "Int.tdiv" "Int" app-expr (push!)
            { a2 b2 } "Int.tmod" "Int" app-expr (push!) ] }
        { "Rat" [
            a2 b2 "/" "Rat" binop-expr 1array "ratTrunc" "Int"
            app-expr (push!)
            { a2 b2 } "ratMod" "Rat" app-expr (push!) ] }
        [ drop "/mod on non-numeric type: " t append throw ]
    } case ;


: (templates) ( -- table )
    H{
        { "+" [ "+" (exec-binop) ] }
        { "-" [ "-" (exec-binop) ] }
        { "*" [ "*" (exec-binop) ] }
        { "/" [ "/" (exec-binop) ] }
        { "mod" [ (exec-mod) ] }
        { "/i" [ (exec-idiv) ] }
        { "/mod" [ (exec-divmod) ] }
        { "<" [ "<" (exec-cmp) ] }
        { "<=" [ "≤" (exec-cmp) ] }
        { ">" [ ">" (exec-cmp) ] }
        { ">=" [ "≥" (exec-cmp) ] }
        { "=" [ "=" (exec-cmp) ] }
        { "/=" [ "≠" (exec-cmp) ] }
        { "min" [ "min" (exec-minmax) ] }
        { "max" [ "max" (exec-minmax) ] }
        { "zero?" [ (exec-zero?) ] }
        { "append" [ "++" (exec-binop) ] }
        { "reverse" [
            (pop!) 1array "List.reverse" over first (etype)
            app-expr (push!) ] }
        { "map" [ (exec-map) ] }
        { "reduce" [ (exec-reduce) ] }
        { "filter" [ (exec-filter) ] }
        { "length" [ (exec-length) ] }
        { "rest" [ (exec-rest) ] }
        { "first" [ (exec-first) ] }
        { "second" [ (exec-second) ] }
        { "nth" [ (exec-nth) ] }
        { "cons" [ (exec-cons) ] }
        { "empty?" [ (exec-empty?) ] }
        { "1array" [ (exec-1array) ] }
        { "replicate" [ (exec-replicate) ] }
        { "concat" [ (exec-concat) ] }
        { "<iota>" [ (exec-iota) ] }
        { "<array>" [ (exec-fill) ] }
        { "member?" [ (exec-member?) ] }
        { "suffix" [ (exec-suffix) ] }
        { "index" [ (exec-index) ] }
        { "not" [ (exec-not) ] }
        { "curry" [ (exec-curry) ] }
        { "call" [ (exec-call) ] }
        { "call-effect" [ (exec-call) ] }
        { "dip" [ (exec-dip) ] }
        { "keep" [ (exec-keep) ] }
        { "if" [ (exec-if) ] }
        { "when" [ (exec-when) ] }
        { "unless" [ (exec-unless) ] }
        { "bi" [ (exec-bi) ] }
        { "bi@" [ (exec-bi@) ] }
        { "cleave" [ (exec-cleave) ] }
        { "compose" [ (exec-compose) ] }
        { "dup" [ (exec-dup) ] }
        { "drop" [ (exec-drop) ] }
        { "swap" [ (exec-swap) ] }
        { "over" [ (exec-over) ] }
        { "nip" [ (exec-nip) ] }
        { "tuck" [ (exec-tuck) ] }
        { "rot" [ (exec-rot) ] }
        { "-rot" [ (exec--rot) ] }
        { "pick" [ (exec-pick) ] }
        { "2dup" [ (exec-2dup) ] }
        { "2drop" [ (exec-2drop) ] }
        { "2swap" [ (exec-2swap) ] }
        { "2array" [ (exec-2array) ] }
        { ">float" [ ] }
        { "map-index" [ (exec-map-index) ] }
        { "any?" [ (exec-any?) ] }
        { "all?" [ (exec-all?) ] }
        { "count" [ (exec-count) ] }
        { "zip" [ (exec-zip) ] }
        { "head" [ (exec-head) ] }
        { "tail" [ (exec-tail) ] }
        { "take-while" [ (exec-take-while) ] }
        { "drop-while" [ (exec-drop-while) ] }
        { "group" [ (exec-group) ] }
        { "sort" [ f (exec-sort) ] }
        { "inv-sort" [ t (exec-sort) ] }
        { "sort-by" [ (exec-sort-by) ] }
        { "find" [ (exec-find) ] }
        { "at" [ (exec-at) ] }
        { "at*" [ (exec-at*) ] }
        { "key?" [ (exec-key?) ] }
        { "keys" [ (exec-keys) ] }
        { "values" [ (exec-values) ] }
        { "assoc-map" [ (exec-assoc-map) ] }
        { "assoc-filter" [ (exec-assoc-filter) ] }
        { "ceiling" [ "ratCeil" (exec-ceil-floor-round) ] }
        { "floor" [ "ratFloor" (exec-ceil-floor-round) ] }
        { "round" [ "ratRound" (exec-ceil-floor-round) ] }
        { "abs" [ (exec-abs) ] }
        { "signum" [ (exec-signum) ] }
        { "numerator" [ (exec-numerator) ] }
        { "denominator" [ (exec-denominator) ] }
        { ">integer" [ (exec->integer) ] }
        { "integer?" [ (exec-integer?) ] }
        { "rational?" [ (exec-rational?) ] }
    } ;

! Words that are known but deliberately not translated, with the
! reason reported instead of a bare "untranslatable word".
: (unsupported) ( -- table )
    H{
        { "set-nth"
          "untranslatable: set-nth mutates its sequence in place and leaves no value; a value translation cannot model the aliasing (Stage 7a deferral)" }
        { "sort-with"
          "untranslatable: sort-with needs an ordering-symbol model (+lt+/+eq+/+gt+), deferred in Stage 7a" }
        { "natural-sort"
          "untranslatable: natural-sort is outside the Stage 7a sort scope" }
        { "sort-keys"
          "untranslatable: sort-keys is deferred in Stage 7a (assoc stage)" }
        { "sort-values"
          "untranslatable: sort-values is deferred in Stage 7a (assoc stage)" }
    } ;

:: (exec-word-dispatch) ( tr name -- tr )
    name (templates) at* :> found :> tmpl
    found [ tr tmpl call( tr -- tr ) ] [
        name (unsupported) at* :> known :> reason
        known [ reason throw ] [ tr name (exec-known) ] if
    ] if ;

:: (exec-word) ( tr name -- tr )
    name tr locals>> at* :> found :> ltype
    found [ tr name ltype var-expr (push!) ]
    [ tr name (exec-word-dispatch) ] if ;

:: (exec-token) ( tr token -- tr )
    token {
        { [ dup quotation? ] [ drop tr token (exec-quotation) ] }
        { [ dup boolean? ] [ drop tr token (exec-bool) ] }
        { [ dup effect? ] [ drop tr ] }
        { [ dup word? ] [ drop tr token name>> (exec-word) ] }
        { [ dup number? ] [ drop tr token (exec-number) ] }
        { [ dup string? ] [ drop tr token (exec-string) ] }
        { [ dup (push-token?) ] [ drop tr token 1 swap nth (push!) ] }
        { [ dup array? ] [ drop tr token (exec-array) ] }
        [ drop "unsupported token in word body" throw ]
    } cond ;

: (exec-tokens) ( tr tokens -- tr )
    swap [ (exec-token) ] reduce ;

! ---------- translating one definition ----------

:: (binder) ( pair -- string )
    pair first2 :> ty :> vn
    "(" vn " : " ty (render-type) ")" 5 narray concat ;

:: (translate-definition) ( text types vocabs table -- lean-text )
    text (parse-header) :> body :> out-slots :> in-slots
    :> locals? :> name
    in-slots [ types swap (slot-type) ] map :> in-types
    out-slots length 1 =
    [ "exactly one output slot is supported" throw ] unless
    types out-slots first (slot-type) :> out-type
    name (lean-name) :> lname
    in-slots (var-names) :> vnames
    types vocabs table out-type (new-translator) :> tr
    locals? [
        in-slots in-types zip tr swap >>locals drop
        vnames [ tr swap (mark-used) drop ] each
    ] [
        vnames in-types zip
        [ tr swap first2 var-expr (push!) drop ] each
        vnames [ tr swap (mark-used) drop ] each
    ] if
    tr body (body>tokens) (exec-tokens) :> tr2
    tr2 exprs>> :> result
    result length 1 =
    [ "word body must leave exactly one value" throw ] unless
    result first :> body-expr
    body-expr (etype) :> actual
    actual out-type =
    [ "output type mismatch in word: " name " (got " actual
      ", want " out-type ")" 7 narray concat throw ] unless
    lname in-types out-type 3array name table set-at
    "def " lname append :> head
    vnames in-types zip [ (binder) ] map :> binders
    binders empty? [ head ]
    [ head " " binders " " join 3append ] if
    " : " out-type (render-type) " := " 3array concat append
    body-expr (render) append ;

! ---------- Stage 3: L1 verification (run Lean, check axioms) ----------

SYMBOL: lean-command

: (lean-command-value) ( -- path )
    lean-command get "lean" or ;

:: (run-lean) ( source -- output )
    "factor-lean-check.lean" temp-file :> path
    source path utf8 set-file-contents
    (lean-command-value) path 2array utf8 <process-reader>
    stream-contents ;

: (error-lines) ( output -- lines )
    string-lines [ "error:" subseq-of? ] filter ;

:: (def-names) ( defs-string -- names )
    defs-string string-lines [ "def " head? ] filter
    [ " " split harvest second ] map ;

:: (palette) ( def-names -- tactic )
    def-names ", " join :> names
    "first | rfl | decide | simp [" names "] | simp [" names
    ", Rat.zero_add, Rat.add_zero]" 5 narray concat ;

:: (theorem-block) ( spec def-names -- string )
    spec "name" of :> name
    spec "statement" of :> stmt
    spec "tactic" of [ def-names (palette) ] unless* :> tactic
    "theorem " name " : " stmt " := by\n  " tactic
    "\n#print axioms " name 8 narray concat ;

:: (axiom-line?) ( line name -- ? )
    "'" name "'" 3array concat :> quoted
    line quoted subseq-of?
    line "axioms" subseq-of? and
    line "sorryAx" subseq-of? not and ;

:: (proved-names) ( output names -- proved )
    output string-lines :> lines
    names [ :> name lines [ name (axiom-line?) ] any? ] filter ;

DEFER: (strip-bridge-prelude)

:: (verify-source) ( defs prelude specs -- report )
    defs (strip-bridge-prelude) (def-names) :> dnames
    specs [ "name" of ] map :> snames
    prelude "\n\n" defs "\n\n"
    "set_option linter.unusedSimpArgs false\nset_option linter.unusedVariables false\n\n"
    specs [ dnames (theorem-block) ] map "\n\n" join
    6 narray concat :> source
    source (run-lean) :> output
    output snames (proved-names) :> proved
    snames [ proved member? not ] filter :> unproved
    output (error-lines) :> elines
    H{
        { "translation" defs }
        { "source" source }
        { "proved" proved }
        { "unproved" unproved }
        { "errors" elines }
        { "output" output }
    } ;

! ---------- Stage 4: L2 differential testing ----------

:: (float>rat) ( f -- r )
    f number>string :> s
    s "-" head? :> neg?
    neg? [ s 1 tail ] [ s ] if :> s2
    s2 "." split-subseq :> parts
    parts length 1 = [ parts first string>number ]
    [ parts second :> frac
      parts first string>number
      frac string>number 10 frac length ^ / + ] if :> r
    neg? [ r neg ] [ r ] if ;

:: (rat>string) ( n -- string )
    n float? [ n (float>rat) ] [ n ] if :> r
    r integer? [ r number>string ]
    [ r numerator number>string "/" r denominator number>string
      3append ] if ;

:: (value>string) ( value -- string )
    value {
        { [ dup number? ] [ drop value (rat>string) ] }
        { [ dup boolean? ] [ "true" "false" ? ] }
        { [ dup string? ] [ drop "\"" value append "\"" append ] }
        { [ dup sequence? ] [ drop
            ! A two-element sequence renders as a pair ⟨x, y⟩
            ! (notes, zip pairs, assoc entries), unless both
            ! elements are themselves sequences, in which case it
            ! is a two-element list (a phrase of two notes, an
            ! assoc of two entries).  A pair of two lists is the
            ! known casualty of this rule.
            value length 2 =
            value [ dup sequence? swap string? not and ] any? not and
            [ "⟨" value first (value>string) ", "
              value second (value>string) "⟩" 5 narray concat ]
            [ "[" value [ (value>string) ] map ", " join "]"
              3append ] if ] }
        [ drop "cannot render this Factor value for a diff test" throw ]
    } cond ;

:: (value>string-top) ( value shape -- string )
    shape "list" = value sequence? and
    [ "[" value [ (value>string) ] map ", " join "]" 3append ]
    [ value (value>string) ] if ;

:: (factor-side) ( case -- string )
    { } case "factor" of with-datastack :> stack
    stack length 1 =
    [ "a diff case quotation must leave exactly one value" throw ]
    unless stack first case "shape" of (value>string-top) ;

:: (rat-slice>string) ( slice -- string )
    slice >string 1 tail " : Rat)/" split-subseq :> parts
    parts first "/" parts second 3append ;

: (normalize-rats) ( string -- string )
    R/ \((-?[0-9]+) : Rat\)\/([0-9]+)/
    [ (rat-slice>string) ] re-replace-with ;

:: (record-slice>string) ( slice -- string )
    slice >string "pitch := " split-subseq second
    ", dur := " split-subseq :> parts
    parts second :> tail2
    "⟨" parts first ", " tail2 tail2 length 2 - head "⟩"
    5 narray concat ;

: (normalize-records) ( string -- string )
    R/ \{ pitch := ([^,]+), dur := ([^}]+) \}/
    [ (record-slice>string) ] re-replace-with ;

:: (pair-slice>string) ( slice -- string )
    slice >string 1 tail but-last ", " split1 :> b :> a
    "⟨" a ", " b "⟩" 5 narray concat ;

! Lean prints pairs as (a, b); Factor side renders ⟨a, b⟩.
! Flat pairs only (a component containing ", " or parentheses,
! e.g. a string key with a comma, is not handled); applied a
! few times for nested pairs.
: (normalize-pairs) ( string -- string )
    R/ \(([^,()]+), ([^()]+)\)/
    [ (pair-slice>string) ] re-replace-with ;

:: (nested-list-slice>string) ( slice -- string )
    slice >string :> m
    m 1 tail "[" subseq-index 1 + :> i
    m i head :> prefix
    i 1 + m length 1 - m subseq ", " split1 :> b :> a
    prefix "⟨" a ", " b "⟩" 6 narray concat ;

! A nested two-element list prints as [a, b] in Lean but renders
! as the pair ⟨a, b⟩ on the Factor side (chunks, inner lists);
! canonicalise the Lean side the same way.  Only nested lists
! (preceded by [ or ,) are rewritten, so a top-level [1, 2]
! with "shape" "list" is untouched.
: (normalize-nested-lists) ( string -- string )
    R/ ([\[,]) ?\[([^,\[\]⟨⟩]+), ([^\[\]⟨⟩]+)\]/
    [ (nested-list-slice>string) ] re-replace-with ;

! Top-level Option only: some v renders as v, none as false
! (Factor at/find give f).  Options nested in lists are not
! normalized.
: (normalize-option) ( string -- string )
    dup "none" = [ drop "false" ] [
        dup "some " head? [ 5 tail ] when
    ] if ;

: (normalize-lean) ( string -- string )
    (normalize-rats) (normalize-records)
    (normalize-pairs) (normalize-pairs) (normalize-pairs)
    (normalize-nested-lists) (normalize-nested-lists)
    (normalize-nested-lists)
    (normalize-option) ;

:: (eval-line) ( case -- string )
    "#eval (\"" case "name" of "\", " case "lean" of ")"
    5 narray concat ;

:: (scan-value) ( output i depth -- j )
    i output nth :> c
    c "( [{" member? [ depth 1 + ] [ depth ] if :> d2
    c ") ]}" member? [ d2 1 - ] [ d2 ] if :> d3
    d3 0 = [ i ] [ output i 1 + d3 (scan-value) ] if ;

:: (extract-value) ( output start -- value )
    output start 1 (scan-value) :> j
    start j output subseq "\n" split " " join
    " " split harvest " " join ;

:: (lean-values) ( output cases -- values )
    cases [ :> case
        "(\"" case "name" of "\"," 3array concat :> prefix
        output prefix subseq-index
        [ prefix length + output swap (extract-value) (normalize-lean) ]
        [ "no Lean output for diff case: " case "name" of append throw ]
        if*
    ] map ;

:: (diff-report) ( defs prelude cases -- report )
    prelude "\n\n" defs "\n\n" cases [ (eval-line) ] map "\n" join
    5 narray concat :> source
    source (run-lean) :> output
    output cases (lean-values) :> lvals
    cases [ (factor-side) ] map :> fvals
    cases fvals lvals [| case fv lv |
        case "name" of :> nm fv lv = :> m
        H{ { "name" nm } { "factor" fv } { "lean" lv } { "match" m } }
    ] 3map :> details
    details [ "match" of ] filter [ "name" of ] map :> passed
    details [ "match" of not ] filter [ "name" of ] map :> failed
    output (error-lines) :> elines
    H{
        { "passed" passed }
        { "failed" failed }
        { "details" details }
        { "errors" elines }
        { "output" output }
    } ;

: (seed-table) ( -- table )
    ! first/second used to be seeded here as Note projections; since
    ! Stage 2 they are templates that dispatch on the argument type
    ! (Note projection vs List.head!), so the seed starts empty.
    H{ } clone ;

! ---------- Stage 7a: bridge prelude embedding ----------
! The canonical prelude asset is embedded verbatim at the top of
! generated Lean, with a content-hash comment and a separator, so
! generated files are self-contained (design §13.3).  It is located
! relative to the factor.lean vocabulary directory, falling back to
! the repository-relative path; if neither exists, generation
! fails naming the expected path instead of silently omitting it.

:: (fnv1a) ( string -- hexstring )
    14695981039346656037 1array >vector :> box
    string [ :> ch
        box first ch bitxor 1099511628211 *
        18446744073709551616 mod 0 box set-nth
    ] each
    box first 16 >base ;

: (prelude-candidates) ( -- paths )
    "factor.lean" lookup-vocab
    [ vocab-dir "/prelude/bridge-prelude.lean" append ]
    [ f ] if*
    "factor/lean/prelude/bridge-prelude.lean" 2array harvest ;

:: (bridge-prelude-path) ( -- path )
    (prelude-candidates) [ file-exists? ] find nip
    [ "bridge prelude not found; expected factor/lean/prelude/bridge-prelude.lean relative to the factor.lean vocabulary directory"
      throw ] unless* ;

:: (bridge-prelude-text) ( -- string )
    (bridge-prelude-path) utf8 file-contents :> text
    "/- factor.lean bridge prelude (embedded verbatim)\n   source: factor/lean/prelude/bridge-prelude.lean\n   hash: fnv1a64:"
    text (fnv1a) append " -/\n\n" append
    text append
    "\n/- ===== end of bridge prelude; generated definitions follow ===== -/\n\n"
    append ;

: (with-bridge-prelude) ( defs -- string )
    (bridge-prelude-text) swap append ;

: (strip-bridge-prelude) ( string -- defs )
    dup "===== end of bridge prelude; generated definitions follow ===== -/\n\n"
    subseq-of?
    [ "===== end of bridge prelude; generated definitions follow ===== -/\n\n"
      split1 nip ]
    when ;

PRIVATE>

! ---------- public words ----------

: factor>lean ( string types vocabs -- lean-string )
    (seed-table) (translate-definition) (with-bridge-prelude) ;

:: (using-vocabs) ( text -- vocabs )
    ! The USING: form may wrap over several lines; collect lines
    ! from USING: through the line containing the closing ;.
    text string-lines :> lines
    lines [ "USING:" head? ] find :> uline :> uidx
    uidx [
        uidx lines length lines subseq :> from-using
        from-using [ ";" subseq-of? not ] take-while :> before
        before before length from-using nth suffix
        " " join " " split harvest rest but-last
    ] [ { } ] if :> vocabs
    text string-lines [ "IN:" head? ] find :> iline drop
    iline [ " " split harvest second vocabs swap suffix ]
    [ vocabs ] if* ;

TUPLE: def-splitter defs current ;

:: (split-step) ( sp line -- sp )
    line [ blank? ] trim :> t
    t ": " head? t ":: " head? or [
        sp current>> [ sp defs>> push ] when*
        sp V{ } clone >>current drop
    ] when
    sp current>> [
        line swap push
        t ";" tail? [
            sp current>> sp defs>> push
            sp f >>current drop
        ] when
    ] when*
    sp ;

:: (split-definitions) ( text -- defs )
    def-splitter new V{ } clone >>defs f >>current :> sp
    text string-lines sp [ (split-step) ] reduce :> sp2
    sp2 current>> [ sp2 defs>> push ] when*
    sp2 defs>> [ "\n" join ] map ;

: (load-source-vocab) ( path vocabs -- )
    last lookup-vocab [ drop ] [ run-file ] if ;

:: factor-files>lean ( paths types -- lean-string )
    (seed-table) :> table
    paths [ :> path
        path utf8 file-contents :> text
        text (using-vocabs) :> vocabs
        path vocabs (load-source-vocab)
        text (split-definitions)
        [ types vocabs table (translate-definition) ] map
    ] map concat "\n\n" join (with-bridge-prelude) ;

:: factor-file>lean ( path types -- lean-string )
    path 1array types factor-files>lean ;

! ---------- Stage 3 public words: L1 verification ----------

: lean-check ( lean-string -- errors )
    (run-lean) (error-lines) ;

:: verify-factor-word ( string types vocabs prelude specs -- report )
    string types vocabs factor>lean prelude specs (verify-source) ;

:: verify-factor-file ( path types prelude specs -- report )
    path types factor-file>lean prelude specs (verify-source) ;

! ---------- Stage 4 public words: L2 differential testing ----------

:: diff-test-word ( string types vocabs prelude cases -- report )
    string types vocabs factor>lean prelude cases (diff-report) ;

:: diff-test-file ( path types prelude cases -- report )
    path types factor-file>lean prelude cases (diff-report) ;

:: diff-test-files ( paths types prelude cases -- report )
    paths types factor-files>lean prelude cases (diff-report) ;
