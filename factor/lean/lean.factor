! Factor Music Words -- factor.lean: translate Factor word definitions,
! given as strings, into Lean 4 definitions by symbolic stack execution.
!
! The translator covers a typed subset of Factor (see
! LEAN-BRIDGE-DESIGN.md): literals, quotation syntax, arithmetic,
! sequence words, the map/reduce/curry/call/dip/keep combinators, and
! simple :: locals. Shuffle words are handled by the symbolic stack
! itself. Words outside the subset are reported as errors, never
! silently mistranslated. Stack-effect declarations are required: they
! give the input and output slots, and a type environment (an assoc
! from slot names to Lean types) gives the types.
USING: accessors arrays ascii assocs combinators compiler.units
hashtables io.encodings.utf8 io.files kernel locals math math.parser
namespaces parser quotations sequences sequences.generalizations
splitting strings vectors vocabs vocabs.parser words ;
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
:: quot-expr ( tokens captured -- expr ) "quot" "Quot" tokens captured 4array ;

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
        [ drop "cannot render a raw quotation" throw ]
    } case ;

:: (render-arg) ( expr -- string )
    expr (atomic?) [ expr (render) ]
    [ expr (render) "(" ")" surround ] if ;

! ---------- names and types ----------

:: (lean-name) ( name -- lean-name )
    name "-" split :> parts
    parts first
    parts rest [ capitalize ] map [ append ] each ;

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
    type {
        { "Phrase" [ "Note" ] }
        { "List Rat" [ "Rat" ] }
        { "List Note" [ "Note" ] }
        [ drop "no element type for: " type append throw ]
    } case ;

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
    CHAR: ( t index :> oi
    CHAR: ) t index :> ci
    oi 1 + ci t subseq [ blank? ] trim :> effect
    effect "--" split-subseq :> halves
    halves first split-words harvest :> in-slots
    halves second split-words harvest :> out-slots
    ci 1 + t length t subseq [ blank? ] trim :> after
    after dup ";" tail? [ but-last [ blank? ] trim ] when :> body
    name locals? in-slots out-slots body ;

:: (word-known?) ( tr name -- ? )
    tr vocabs>> "factor.lean.locals" suffix
    [ lookup-vocab ] map [ ] filter
    [ name swap lookup-word ] any? ;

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
    etype "Note" = [ "n" ] [ "x" ] if (fresh-name) :> vname
    "acc" init (etype) 2array vname etype 2array 2array :> inputs
    q inputs (quot>lambda) :> lam
    { lam init seq } "List.foldl" init (etype) app-expr (push!) ;

:: (exec-curry) ( tr -- tr )
    tr (pop!) :> q (pop!) :> obj
    q 2 (epart) q 3 (epart) obj suffix quot-expr (push!) ;

:: (exec-quot-inline) ( tr q -- tr )
    q 3 (epart) [ tr swap (push!) drop ] each
    tr q 2 (epart) (exec-tokens) ;

:: (exec-call) ( tr -- tr )
    tr (pop!) :> q q (exec-quot-inline) ;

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

: (templates) ( -- table )
    H{
        { "+" [ "+" (exec-binop) ] }
        { "-" [ "-" (exec-binop) ] }
        { "*" [ "*" (exec-binop) ] }
        { "/" [ "/" (exec-binop) ] }
        { "append" [ "++" (exec-binop) ] }
        { "reverse" [
            (pop!) 1array "List.reverse" over first (etype)
            app-expr (push!) ] }
        { "map" [ (exec-map) ] }
        { "reduce" [ (exec-reduce) ] }
        { "curry" [ (exec-curry) ] }
        { "call" [ (exec-call) ] }
        { "dip" [ (exec-dip) ] }
        { "keep" [ (exec-keep) ] }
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
        { [ dup word? ] [ drop tr token name>> (exec-word) ] }
        { [ dup number? ] [ drop tr token (exec-number) ] }
        { [ dup string? ] [ drop tr token (exec-string) ] }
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
    body-expr (etype) out-type =
    [ "output type mismatch in word: " name append throw ] unless
    lname in-types out-type 3array name table set-at
    "def " lname append :> head
    vnames in-types zip [ (binder) ] map :> binders
    binders empty? [ head ]
    [ head " " binders " " join 3append ] if
    " : " out-type " := " 3array concat append
    body-expr (render) append ;

: (seed-table) ( -- table )
    H{
        { "first" { "Note.pitch" { "Note" } "Rat" } }
        { "second" { "Note.dur" { "Note" } "Rat" } }
    } clone ;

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

:: factor-file>lean ( path types -- lean-string )
    path utf8 file-contents :> text
    text (using-vocabs) :> vocabs
    path vocabs (load-source-vocab)
    text (split-definitions) :> defs
    (seed-table) :> table
    defs [ types vocabs table (translate-definition) ] map
    "\n\n" join ;
