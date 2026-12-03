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
USING: accessors arrays ascii assocs combinators compiler.units
continuations effects hashtables io io.encodings.utf8 io.files io.files.temp
io.launcher io.pipes kernel locals math math.functions math.parser
namespaces parser quotations regexp sequences
sequences.generalizations splitting strings vectors vocabs
vocabs.parser words ;
IN: factor.lean

<PRIVATE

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
    base types at* [ ]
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

: (normalize-type) ( type -- type )
    dup "List Note" = [ drop "Phrase" ] when ;

:: (elem-type) ( type -- elem-type )
    type "Phrase" = [ "Note" ] [
        type "List " head? [ type 5 tail ]
        [ "no element type for: " type append throw ] if
    ] if ;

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

:: (exec-binop) ( tr op -- tr )
    tr (pop!) :> b (pop!) :> a
    a b op a (etype) binop-expr (push!) ;

:: (exec-map) ( tr -- tr )
    tr (pop!) :> q (pop!) :> seq
    seq (etype) (elem-type) :> etype
    etype "Note" = [ "n" ] [ "x" ] if (fresh-name) :> vname
    q vname etype 2array 1array (quot>lambda) :> lam
    { lam seq } "List.map"
    "List " lam (etype) append (normalize-type) app-expr (push!) ;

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
        [ drop "2array with unsupported result type: "
          tr out-type>> append throw ]
    } case ;

:: (exec-known) ( tr name -- tr )
    name tr table>> at* :> found :> entry
    found [ "untranslatable word: " name append throw ] unless
    entry 1 swap nth :> in-types
    tr in-types length (pop-n) :> args
    args entry 0 swap nth entry 2 swap nth app-expr (push!) ;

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
    a b lean-op "Prop" binop-expr (push!) ;

:: (exec-minmax) ( tr name -- tr )
    tr (pop!) :> b (pop!) :> a
    { a b } name a (etype) app-expr (push!) ;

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
        cond t f t (etype) ite-expr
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

:: (exec-filter) ( tr -- tr )
    tr (pop!) :> q (pop!) :> seq
    seq (etype) (elem-type) :> etype
    etype "Note" = [ "n" ] [ "x" ] if (fresh-name) :> vname
    q vname etype 2array 1array (quot>lambda) :> lam
    lam 3 (epart) :> lbody
    lbody (etype) "Prop" = [
        lam 2 (epart)
        { lbody } "decide" "Bool" app-expr "Bool" lam-expr :> lam2
        { lam2 seq } "List.filter"
        seq (etype) (normalize-type) app-expr (push!)
    ] [
        { lam seq } "List.filter"
        seq (etype) (normalize-type) app-expr (push!)
    ] if ;

:: (exec-length) ( tr -- tr )
    tr (pop!) :> seq
    { seq } "List.length" "Nat" app-expr (push!) ;

:: (exec-rest) ( tr -- tr )
    tr (pop!) :> seq
    { seq } "List.tail" seq (etype) app-expr (push!) ;

:: (exec-first) ( tr -- tr )
    tr (pop!) :> e
    e (etype) {
        { "Note" [ { e } "Note.pitch" "Rat" app-expr (push!) ] }
        [ drop { e } "List.head!" e (etype) (elem-type)
          app-expr (push!) ]
    } case ;

:: (exec-second) ( tr -- tr )
    tr (pop!) :> e
    e (etype) {
        { "Note" [ { e } "Note.dur" "Rat" app-expr (push!) ] }
        [ drop { e } "List.tail" e (etype) app-expr
          1array "List.head!" e (etype) (elem-type) app-expr (push!) ]
    } case ;

:: (default-text) ( type -- text )
    type {
        { "Note" [ "⟨1, 1⟩" ] }
        { "Bool" [ "false" ] }
        { "Phrase" [ "[]" ] }
        [ drop "0" ]
    } case ;

:: (exec-nth) ( tr -- tr )
    tr (pop!) :> seq (pop!) :> idx
    seq (etype) (elem-type) :> etype
    etype (default-text) etype lit-expr :> dflt
    { seq idx dflt } "List.getD" etype app-expr (push!) ;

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
        [ elts "List " tys first append (normalize-type) arr-expr (push!) ]
        [ "array literal elements have different types" throw ] if ]
      if ]
    if ;

:: (exec-bool) ( tr token -- tr )
    tr token "true" "false" ? "Bool" lit-expr (push!) ;

:: (exec-1array) ( tr -- tr )
    tr (pop!) :> e
    e "List " e (etype) append (normalize-type) list1-expr (push!) ;

:: (exec-replicate) ( tr -- tr )
    tr (pop!) :> q (pop!) :> n
    q V{ } clone (run-branch) :> results
    results length 1 =
    [ "replicate quotation must leave exactly one value" throw ] unless
    results first :> e
    { n e } "List.replicate" "List " e (etype) append (normalize-type)
    app-expr (push!) ;

:: (exec-concat) ( tr -- tr )
    tr (pop!) :> s
    { s } "List.flatten" s (etype) (elem-type) app-expr (push!) ;

:: (exec-iota) ( tr -- tr )
    tr (pop!) :> n
    { n } "List.range" "List Nat" app-expr (push!) ;

:: (exec-fill) ( tr -- tr )
    tr (pop!) :> elt (pop!) :> n
    { n elt } "List.replicate" "List " elt (etype) append (normalize-type)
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

: (templates) ( -- table )
    H{
        { "+" [ "+" (exec-binop) ] }
        { "-" [ "-" (exec-binop) ] }
        { "*" [ "*" (exec-binop) ] }
        { "/" [ "/" (exec-binop) ] }
        { "mod" [ "%" (exec-binop) ] }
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
    } ;

:: (exec-word-dispatch) ( tr name -- tr )
    name (templates) at* :> found :> tmpl
    found [ tr tmpl call( tr -- tr ) ]
    [ tr name (exec-known) ] if ;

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
    "(" vn " : " ty ")" 5 narray concat ;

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
    " : " out-type " := " 3array concat append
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

:: (verify-source) ( defs prelude specs -- report )
    defs (def-names) :> dnames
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
        { [ dup sequence? ] [ drop
            value length 2 = value [ number? ] all? and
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

: (normalize-lean) ( string -- string )
    (normalize-rats) (normalize-records) ;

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

PRIVATE>

! ---------- public words ----------

: factor>lean ( string types vocabs -- lean-string )
    (seed-table) (translate-definition) ;

:: (using-vocabs) ( text -- vocabs )
    text string-lines [ "USING:" head? ] find :> uline drop
    uline [ " " split harvest rest but-last ] [ { } ] if* :> vocabs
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
    ] map concat "\n\n" join ;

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
