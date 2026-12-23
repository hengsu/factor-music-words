! FFI inventory: every alien boundary declared in project
! source, as data.  Stage A item 5 (FFI inventory) for the
! verification journal / Lean bridge: a FUNCTION: word is
! an unverified boundary -- the declaration is a claim about
! a C signature, not a check of it, and the Lean bridge has
! no translation for an alien call, so any word using one
! sits outside the proved subset unless the boundary is
! separately assumed.  This vocabulary makes the set of
! such boundaries enumerable instead of folklore.
!
! Why source lexing, not the runtime image: measured
! against Factor 0.102's alien.syntax/alien.parser, a
! FUNCTION: word's definition is a quotation holding
! alien-invoke with library/name/type literals, and no
! word property records the declaration (CALLBACK: alone
! sets callback-library/callback-effect).  A runtime scan
! would therefore have to load every project vocabulary
! first -- side effects, platform libraries, and any
! vocabulary that fails to load here silently missing --
! and then guess declarations back out of quotations.
! Lexing the source sees unloaded vocabularies, keeps the
! signature as written, and tracks LIBRARY: state in file
! order.  The lexer is Factor's own (lexer +
! strings.parser), the same route factor.journal.slice
! takes; slice's scan-source-definitions is not reused
! because its recognised-forms table has no FFI forms and
! widening it is that vocabulary's change, not this one's.
! Comments and string bodies never produce entries, a
! POSTPONE:/CHAR:/\ literal never acts as a declaration,
! and a declaration inside << >> or a quotation is seen,
! matching the parser, which executes it at parse time.
!
! Recognised forms: LIBRARY: and C-LIBRARY: (recorded
! under "libraries"; only LIBRARY: sets the current
! library), FUNCTION:, FUNCTION-ALIAS:, CALLBACK:,
! C-GLOBAL:, &:, DLL"..." and INITIALIZE-ALIEN: (recorded
! under "entries", each lean-boundary "unverified").
! C type declarations (TYPEDEF:, C-TYPE:, STRUCT:,
! UNION:, ENUM:) define no callable boundary and are not
! inventoried.  A malformed declaration throws from
! ffi-scan-text; ffi-inventory records it under "errors"
! for that file and keeps scanning the rest, so a bad file
! is reported, never silently dropped or half-counted.
! See ffi-docs.factor.
USING: accessors arrays assocs combinators continuations
io io.directories io.encodings.utf8 io.files io.pathnames
kernel lexer locals math math.parser prettyprint
sequences sorting splitting
strings strings.parser summary vectors ;
IN: factor.journal.ffi

<PRIVATE

TUPLE: lexeme text line literal? string ;

CONSTANT: literal-counts
H{ { "CHAR:" 1 } { "\\" 1 } { "POSTPONE:" 1 }
   { "M\\" 2 } }

CONSTANT: boundary-note
"alien boundary: declaration is a claim, not a check; no Lean bridge translation"

: scan-fail ( detail -- * )
    "factor.journal.ffi: " swap append throw ;

! One lexeme from the lexer, or f at end of input.  A
! token ending in a quote opens a string literal and the
! body is consumed with parse-string (kept in the string
! slot, which is how DLL"..." gets its library name), so
! declaration-shaped text inside a string stays inside.
:: next-lexeme ( lexer literals -- lexeme/f literals' )
    lexer parse-token :> token
    token [
        literals 0 > :> literal?
        lexer line>> :> line
        literal? not token "\"" tail? and [
            token length 1 > [ lexer skip-blank ] when
            parse-string
        ] [ f ] if :> string
        token line literal? string lexeme boa
        literal? [ literals 1 - ]
        [ token literal-counts at 0 or ] if
    ] [ f 0 ] if ;

:: (lexemes) ( lexer literals acc -- lexemes )
    lexer literals next-lexeme :> literals' :> lexeme
    lexeme [
        lexeme acc push
        lexer literals' acc (lexemes)
    ] [ acc ] if ;

:: lexemes-of ( text -- lexemes )
    text split-lines <lexer>
    dup [ 0 V{ } clone (lexemes) ] with-lexer ;

:: token-at ( lexemes i -- text/f )
    i lexemes ?nth [ text>> ] [ f ] if* ;

:: need-token ( lexemes i what -- text )
    lexemes i token-at
    [ what "missing token after " prepend scan-fail ]
    unless* ;

! Join tokens i..j-1 with single spaces: the normalised
! signature text (source spacing and line breaks gone).
:: lexeme-text ( lexeme -- text )
    lexeme string>> [
        lexeme text>> swap append "\"" append
    ] [ lexeme text>> ] if* ;

:: join-tokens ( lexemes i j -- text )
    i j lexemes subseq [ lexeme-text ] map " " join ;

! Collect a bracketed run starting at the opener i, to
! its matching closer; returns the closer's index.
:: collect-bracket ( lexemes i depth -- end-index )
    i lexemes ?nth :> lexeme
    lexeme [
        lexeme literal?>> [ lexemes i 1 + depth
                           collect-bracket ] [
            lexeme text>> { "[" "{" "H{" "V{" "(" }
            member? [
                lexemes i 1 + depth 1 + collect-bracket
            ] [
                lexeme text>> { "]" "}" ")" } member? [
                    depth 1 = [ i ]
                    [ lexemes i 1 + depth 1 -
                      collect-bracket ] if
                ] [ lexemes i 1 + depth
                    collect-bracket ] if
            ] if
        ] if
    ] [ "unterminated bracketed form" scan-fail ] if ;

! A C type as written: one token, a { ... } struct type,
! or pointer: followed by another type (alien.parser's
! scan-c-type shapes).
:: scan-type ( lexemes i -- type next-index )
    lexemes i "type" need-token :> token
    {
        { [ token "{" = ] [
            lexemes i 0 collect-bracket :> end
            lexemes i end 1 + join-tokens end 1 + ] }
        { [ token "pointer:" = ] [
            lexemes i 1 + scan-type
            "pointer: " prepend ] }
        [ token i 1 + ]
    } cond ;

! Parameter list: i at "(", returns the inside text and
! the index just past ")".  Nested parentheses count.
:: scan-params ( lexemes i -- params next-index )
    lexemes i "(" need-token "(" =
    [ "expected ( in declaration" scan-fail ] unless
    lexemes i 0 collect-bracket :> end
    lexemes i 1 + end join-tokens end 1 + ;

! Leading *s on the C name are pointer stars on the
! return type (alien.parser's parse-pointers).
:: split-stars ( return name -- return' name' )
    name "*" head? [
        return "*" append name 1 tail split-stars
    ] [ return name ] if ;

:: make-entry ( kind name c-name signature return params
                library vocab path line -- entry )
    H{ } clone :> entry
    kind "kind" entry set-at
    name "name" entry set-at
    c-name "c-name" entry set-at
    signature "signature" entry set-at
    return "return-type" entry set-at
    params "parameters" entry set-at
    library "library" entry set-at
    vocab "vocab" entry set-at
    path "path" entry set-at
    line "line" entry set-at
    "unverified" "lean-boundary" entry set-at
    boundary-note "boundary-note" entry set-at
    entry ;

:: make-library ( kind name mapping vocab path line
                  -- library )
    H{ } clone :> entry
    kind "kind" entry set-at
    name "name" entry set-at
    mapping "mapping" entry set-at
    vocab "vocab" entry set-at
    path "path" entry set-at
    line "line" entry set-at
    entry ;

! FUNCTION:/CALLBACK: return c-name ( params );
! FUNCTION-ALIAS: factor-name return c-name ( params ).
:: scan-function ( lexemes i kind library vocab path
                   entries -- next-index )
    kind "FUNCTION-ALIAS:" = [
        lexemes i 1 + kind need-token i 2 +
    ] [ f i 1 + ] if :> type-index :> factor-name
    lexemes type-index scan-type
    :> name-index :> return
    lexemes name-index kind need-token :> raw-name
    return raw-name split-stars :> c-name :> return'
    lexemes name-index 1 + scan-params
    :> next-index :> params
    return' " " append c-name append " ( " append
    params append params empty? [ "" ] [ " " ] if append
    ")" append :> signature
    kind factor-name [ c-name ] unless*
    c-name signature return' params library vocab path
    i lexemes nth line>> make-entry entries push
    next-index ;

:: scan-c-global ( lexemes i library vocab path entries
                   -- next-index )
    lexemes i 1 + scan-type :> name-index :> type
    lexemes name-index "C-GLOBAL:" need-token :> name
    "C-GLOBAL:" name name
    type " " append name append
    type f library vocab path
    i lexemes nth line>> make-entry entries push
    name-index 1 + ;

:: scan-simple ( lexemes i kind library vocab path
                 entries -- next-index )
    lexemes i 1 + kind need-token :> name
    kind name name kind " " append name append
    f f library vocab path
    i lexemes nth line>> make-entry entries push
    i 2 + ;

DEFER: (scan)

! One step of the scan: dispatch on the token at i,
! threading vocab/library state in file order.
:: scan-step ( lexemes i vocab library path entries
               libraries -- vocab' library' next-index )
    i lexemes nth :> lexeme
    lexeme literal?>> [ vocab library i 1 + ] [
        lexeme text>> :> token
        {
            { [ token "IN:" = ] [
                lexemes i 1 + token need-token
                library i 2 + ] }
            { [ token "LIBRARY:" = ] [
                lexemes i 1 + token need-token :> name
                token name f vocab path lexeme line>>
                make-library libraries push
                vocab name i 2 + ] }
            { [ token "C-LIBRARY:" = ] [
                lexemes i 1 + token need-token :> name
                lexemes i 2 + token need-token drop
                lexemes i 2 + 0 collect-bracket :> end
                token name lexemes i 2 + end 1 +
                join-tokens vocab path lexeme line>>
                make-library libraries push
                vocab library end 1 + ] }
            { [ token { "FUNCTION:" "FUNCTION-ALIAS:"
                        "CALLBACK:" } member? ] [
                vocab library
                lexemes i token library vocab path entries
                scan-function ] }
            { [ token "C-GLOBAL:" = ] [
                vocab library
                lexemes i library vocab path entries
                scan-c-global ] }
            { [ token { "&:" "INITIALIZE-ALIEN:" }
                member? ] [
                vocab library
                lexemes i token
                token "&:" = [ library ] [ f ] if
                vocab path entries scan-simple ] }
            { [ token "DLL\"" = ] [
                lexeme string>> :> name
                token name name
                token " " append name append
                f f name vocab path lexeme line>>
                make-entry entries push
                vocab library i 1 + ] }
            [ vocab library i 1 + ]
        } cond
    ] if ;

:: (scan) ( lexemes i vocab library path entries
            libraries -- )
    i lexemes length < [
        lexemes i vocab library path entries libraries
        scan-step :> next-index :> library' :> vocab'
        lexemes next-index vocab' library' path entries
        libraries (scan)
    ] when ;

PRIVATE>

! Scan one source text.  vocab is the vocabulary in force
! before any IN: (f if unknown); path is recorded as
! given.  Returns an assoc with "entries" and "libraries"
! (see the header for the entry keys).  Throws on a
! malformed declaration or unterminated string/bracket.
:: ffi-scan-text ( text vocab path -- assoc )
    V{ } clone :> entries
    V{ } clone :> libraries
    text lexemes-of 0 vocab f path entries libraries
    (scan)
    H{ } clone :> result
    entries >array "entries" result set-at
    libraries >array "libraries" result set-at
    result ;

<PRIVATE

: excluded-path? ( path -- ? )
    dup "/.git/" subseq? swap "/node_modules/" subseq?
    or ;

: factor-files ( root -- paths )
    ".factor" find-files-by-extension
    [ excluded-path? not ] filter sort ;

! Vocabulary guessed from the path under root
! (music/notation/midi/midi.factor -> music.notation.midi);
! an IN: in the file overrides it, as the parser's does.
:: path-vocab ( root path -- vocab )
    root "/" tail? [ root ] [ root "/" append ] if
    path swap ?head drop :> relative
    relative "/" split but-last "." join
    dup empty? [ drop f ] when ;

:: error-text ( error -- text )
    error string? [ error ] [ error summary ] if ;

:: scan-error ( path error -- entries libraries pair )
    { } { } path error error-text 2array ;

:: scan-file ( root path -- entries libraries error/f )
    [ path utf8 file-contents
      root path path-vocab path ffi-scan-text
      dup "entries" of swap "libraries" of f ]
    [ path swap scan-error ] recover ;

:: count-by ( entries key -- assoc )
    H{ } clone :> counts
    entries [| entry |
        entry key of "(none)" or counts inc-at
    ] each counts ;

:: inventory-assoc ( root files entries libraries errors
                    -- assoc )
    H{ } clone :> result
    root "root" result set-at
    files length "files-scanned" result set-at
    entries "entries" result set-at
    libraries "libraries" result set-at
    errors "errors" result set-at
    entries length "count" result set-at
    entries "library" count-by
    "count-by-library" result set-at
    entries "kind" count-by
    "count-by-kind" result set-at
    result ;

: print-entry ( entry -- )
    dup "library" of "(none)" or write " " write
    dup "kind" of write " " write
    dup "name" of write " " write
    dup "signature" of write " -- " write
    dup "vocab" of unparse write " " write
    dup "path" of write ":" write
    "line" of number>string print ;

: print-counts ( assoc -- )
    >alist sort-keys
    [ first2 number>string " " glue print ] each ;

PRIVATE>

! Inventory every .factor file under root (recursively,
! .git and node_modules excluded): an assoc with root,
! files-scanned, entries, libraries, errors, count,
! count-by-library and count-by-kind.  Nothing is loaded
! or executed; files are only read.
:: ffi-inventory ( root -- assoc )
    root factor-files :> files
    V{ } clone :> entries
    V{ } clone :> libraries
    V{ } clone :> errors
    files [
        root swap scan-file :> error :> libs :> found
        found entries push-all
        libs libraries push-all
        error [ errors push ] when*
    ] each
    root files entries >array libraries >array
    errors >array inventory-assoc ;

! Print ffi-inventory: counts by library and kind, then
! one line per entry, then any scan errors.
:: ffi-inventory. ( root -- )
    root ffi-inventory :> inventory
    "FFI inventory: " write
    inventory "count" of number>string write
    " declaration(s) in " write
    inventory "files-scanned" of number>string write
    " file(s) under " write root print
    "by library:" print
    inventory "count-by-library" of print-counts
    "by kind:" print
    inventory "count-by-kind" of print-counts
    inventory "entries" of [ print-entry ] each
    inventory "errors" of [
        first2 "error: " prepend " " glue print
    ] each ;
