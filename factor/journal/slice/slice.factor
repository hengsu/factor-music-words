! Parser-based source slicing (journal limit 3).
!
! Definitions are located by lexing the source with Factor's
! own lexer (lexer + strings.parser), never by executing or
! fully parsing it: slicing runs inside the journal observer
! during a compilation unit, where re-parsing the file would
! redefine words and recurse, and the parser itself records
! only a definition's starting line (definitions where), no
! end position.  The lexer gives exact token positions and
! already knows comments (! to end of line) and, through
! parse-string, string literals, so a ";" inside a string,
! a quotation or a comment does not end a definition, and
! several definitions on one line slice apart cleanly.
!
! Recognised defining forms, by how they end:
!   ";"-terminated: : :: V: V:: MACRO: SYNTAX: M: TUPLE:
!     ERROR: PREDICATE: UNION: INTERSECTION: BUILTIN:
!     SYMBOLS: SINGLETONS: (one record per name, same range)
!   effect-terminated (no ";"): GENERIC: MATH: GENERIC#:
!     HOOK: -- the form ends at the effect's closing ")".
!   fixed-token: SYMBOL: SINGLETON: MIXIN: DEFER: SLOT:
!     (name only), ALIAS: C: INSTANCE: (name plus one token;
!     the recorded name is the first), CONSTANT: and
!     INITIALIZED-SYMBOL: (name plus one object, where a
!     bracketed literal is consumed to its matching closer).
! A defining token inside a quotation or << >> is recognised
! too, matching the parser, which executes it at parse time;
! the innermost open form owns the next ";".  Tokens after
! CHAR:, \, POSTPONE: (one) and M\ (two) are literal and
! never act as terminators or defining forms.
!
! Limits, honest ones: this is lexical, not a full parse.
! It assumes loadable source.  Raw-text parsing words it
! cannot know about -- multiline's STRING:, [[, /* and
! friends, regexp's R/ -- make the scan fail (the ? words
! return f) so callers fall back to their heuristic instead
! of slicing wrong; an unknown custom raw form (a parsing
! word consuming following raw text other than a "..."
! string, which is consumed via parse-string) can still
! mis-slice.  Comments before a definition are not part of
! its slice; comments inside it are, verbatim.  Lines are
! 1-based, columns 0-based character offsets, the end
! position is exclusive; sliced text joins lines with "\n",
! normalising CRLF.  See slice-docs.factor.
USING: accessors arrays assocs combinators continuations
kernel lexer math sequences sets sorting splitting strings
strings.parser vectors ;
IN: factor.journal.slice

TUPLE: source-definition
    kind name start-line start-column end-line end-column
    text ;

<PRIVATE

TUPLE: lexeme
    text start-line start-column end-line end-column
    literal? ;

CONSTANT: semicolon-kinds
{ ":" "::" "V:" "V::" "MACRO:" "SYNTAX:" "M:" "TUPLE:"
  "ERROR:" "PREDICATE:" "UNION:" "INTERSECTION:" "BUILTIN:"
  "SYMBOLS:" "SINGLETONS:" }

CONSTANT: effect-kinds
{ "GENERIC:" "MATH:" "GENERIC#:" "HOOK:" }

CONSTANT: fixed1-kinds
{ "SYMBOL:" "SINGLETON:" "MIXIN:" "DEFER:" "SLOT:" }

CONSTANT: fixed2-kinds { "ALIAS:" "C:" "INSTANCE:" }

CONSTANT: object-kinds
{ "CONSTANT:" "INITIALIZED-SYMBOL:" }

CONSTANT: bracket-openers
{ "[" "{" "V{" "H{" "IH{" "T{" "W{" "HS{" "B{" "BV{"
  "CS{" "'[" "'{" "'H{" "'HS{" "[|" "[let" "maybe{"
  "not{" "predicate{" "intersection{" "union{" "(" }

CONSTANT: bracket-closers { "]" "}" "|]" ")" }

! Raw-text forms whose extent a lexer cannot know.  Seeing
! one fails the scan; callers fall back rather than guess.
CONSTANT: unsupported-raw-forms
{ "STRING:" "/*" "((" "[[" "[=[" "[==[" "[===[" "[====["
  "[=====[" "[======[" "![[" "![=[" "R/" }

CONSTANT: literal-counts
H{ { "CHAR:" 1 } { "\\" 1 } { "POSTPONE:" 1 }
   { "M\\" 2 } }

: all-kinds ( -- kinds )
    semicolon-kinds effect-kinds append
    fixed1-kinds append fixed2-kinds append
    object-kinds append ;

: scan-fail ( detail -- * )
    "factor.journal.slice: " swap append throw ;

! parse-string leaves the column after the space following
! the closing quote (its check-space); step back over that
! space so the lexeme ends right after the quote.  At end
! of line no space was consumed and nothing steps back.
:: string-end-column ( lexer -- column )
    lexer column>> :> column
    lexer line-text>> :> line-text
    column 2 >=
    column 1 - line-text ?nth CHAR: \s =
    column 2 - line-text ?nth CHAR: \" = and and
    [ column 1 - ] [ column ] if ;

! One lexeme from the lexer, or f at end of input.  A token
! ending in a quote opens a string literal ("..." proper,
! SBUF"..., P"... and custom string syntax alike) and the
! string body is consumed with parse-string, so semicolons
! and comment markers inside it stay inside.  literals is
! how many following tokens are literal (CHAR: and kin).
:: next-lexeme ( lexer literals -- lexeme/f literals' )
    lexer parse-token :> token
    token [
        literals 0 > :> literal?
        ! Start position, before any string body is consumed:
        ! parse-token skips blanks and whole comment lines
        ! before returning, so the token ends on the lexer's
        ! current line at its column and starts its own
        ! length earlier.
        lexer line>> :> start-line
        lexer column>> token length - :> start-column
        literal? not [
            token unsupported-raw-forms member?
            [ "unsupported raw form " token append scan-fail ]
            when
            token "\"" tail? [
                token length 1 > [ lexer skip-blank ] when
                parse-string drop
            ] when
        ] when
        token start-line start-column
        lexer line>>
        token "\"" tail? literal? not and
        [ lexer string-end-column ] [ lexer column>> ] if
        literal? lexeme boa
        literal? [ literals 1 - ]
        [ token literal-counts at 0 or ] if
    ] [ f 0 ] if ;
:: (lexemes) ( lexer literals acc -- lexemes )
    lexer literals next-lexeme :> literals' :> lexeme
    lexeme [
        lexeme acc push
        lexer literals' acc (lexemes)
    ] [ acc ] if ;

:: lexemes-of ( lines -- lexemes )
    lines <lexer> dup [ 0 V{ } clone (lexemes) ] with-lexer ;

! Verbatim text between two positions (1-based lines,
! 0-based columns, end exclusive), lines joined by "\n".
:: extract-text ( lines start-line start-column
                  end-line end-column -- text )
    start-line end-line = [
        start-column end-column
        start-line 1 - lines nth subseq
    ] [
        start-column
        start-line 1 - lines nth length
        start-line 1 - lines nth subseq 1array
        start-line end-line 1 - lines subseq append
        0 end-column end-line 1 - lines nth subseq
        1array append "\n" join
    ] if ;

:: make-definition ( lines kind name start end -- definition )
    kind name
    start start-line>> start start-column>>
    end end-line>> end end-column>>
    lines start start-line>> start start-column>>
    end end-line>> end end-column>> extract-text
    source-definition boa ;

: defining-kind ( lexeme -- kind/f )
    dup literal?>> [ drop f ]
    [ text>> dup all-kinds member? [ ] [ drop f ] if ] if ;

:: lexeme-at ( lexemes i -- lexeme )
    i lexemes ?nth
    [ "unterminated definition" scan-fail ] unless* ;

! The defined name: the token after the defining token,
! except M:, where a class name comes first and the generic
! name is the recorded name.  The name token is taken
! literally, whatever it spells.
:: form-name ( lexemes i kind -- name name-index )
    kind "M:" = [ i 2 + ] [ i 1 + ] if :> name-index
    lexemes name-index lexeme-at text>> name-index ;

DEFER: parse-form

! Scan a ";"-terminated body from i; nested defining forms
! are parsed (and recorded) on the way, so the ";" that
! ends this form is the first one no nested form owns.
:: scan-body ( lines lexemes i acc -- end-index )
    i lexemes ?nth :> lexeme
    lexeme [
        lexeme literal?>> not lexeme text>> ";" = and [ i ] [
            lexeme defining-kind [
                lines lexemes i acc parse-form :> next-index
                lines lexemes next-index acc scan-body
            ] [
                lines lexemes i 1 + acc scan-body
            ] if
        ] if
    ] [ "unterminated definition" scan-fail ] if ;

! Scan a bracketed literal from its opener at i to the
! matching closer; literal tokens (CHAR: ] and kin) do not
! count.  Returns the closer's index.
:: scan-bracket ( lexemes i depth -- end-index )
    i lexemes ?nth :> lexeme
    lexeme [
        lexeme literal?>> [ lexemes i 1 + depth scan-bracket ] [
            lexeme text>> bracket-openers member? [
                lexemes i 1 + depth 1 + scan-bracket
            ] [
                lexeme text>> bracket-closers member? [
                    depth 1 = [ i ]
                    [ lexemes i 1 + depth 1 - scan-bracket ] if
                ] [ lexemes i 1 + depth scan-bracket ] if
            ] if
        ] if
    ] [ "unterminated bracketed literal" scan-fail ] if ;

! Scan an effect from its "(" at i to the matching ")",
! counting nested parentheses (quotation effects).
:: scan-effect ( lexemes i depth -- end-index )
    i lexemes ?nth :> lexeme
    lexeme [
        lexeme literal?>> not lexeme text>> "(" = and [
            lexemes i 1 + depth 1 + scan-effect
        ] [
            lexeme literal?>> not lexeme text>> ")" = and [
                depth 1 = [ i ]
                [ lexemes i 1 + depth 1 - scan-effect ] if
            ] [ lexemes i 1 + depth scan-effect ] if
        ] if
    ] [ "unterminated effect" scan-fail ] if ;

:: scan-range ( lines lexemes i end acc -- )
    i end < [
        i lexemes nth defining-kind [
            lines lexemes i acc parse-form :> next-index
            lines lexemes next-index end acc scan-range
        ] [
            lines lexemes i 1 + end acc scan-range
        ] if
    ] when ;

! Record the definition form starting at i in acc and
! return the index just past it.  Nested definitions are
! recorded too; scan-source-definitions sorts by position.
:: parse-form ( lines lexemes i acc -- next-index )
    i lexemes nth :> start
    start text>> :> kind
    lexemes i kind form-name :> name-index :> name
    {
        { [ kind semicolon-kinds member? ] [
            lines lexemes name-index 1 + acc scan-body
            :> end-index
            kind { "SYMBOLS:" "SINGLETONS:" } member? [
                i 1 + end-index lexemes subseq
                [ text>> ] map
                [ :> symbol-name
                  lines kind symbol-name start
                  end-index lexemes nth make-definition
                  acc push ] each
            ] [
                lines kind name start
                end-index lexemes nth make-definition
                acc push
            ] if
            end-index 1 +
        ] }
        { [ kind effect-kinds member? ] [
            name-index 1 +
            kind { "GENERIC#:" "HOOK:" } member?
            [ 1 + ] when :> effect-index
            lexemes effect-index lexeme-at text>> "(" =
            [ "generic form without an effect" scan-fail ]
            unless
            lexemes effect-index 0 scan-effect :> end-index
            lines kind name start
            end-index lexemes nth make-definition acc push
            end-index 1 +
        ] }
        { [ kind fixed1-kinds member? ] [
            lines kind name start
            name-index lexemes nth make-definition acc push
            name-index 1 +
        ] }
        { [ kind fixed2-kinds member? ] [
            lexemes name-index 1 + lexeme-at :> end
            lines kind name start end make-definition
            acc push
            name-index 2 +
        ] }
        [ ! object-kinds: name plus one object
            name-index 1 + :> object-index
            lexemes object-index lexeme-at :> object
            object literal?>> not
            object text>> bracket-openers member? and [
                lexemes object-index 0 scan-bracket
            ] [ object-index ] if :> end-index
            lines kind name start
            end-index lexemes nth make-definition acc push
            lines lexemes object-index 1 + end-index acc
            scan-range
            end-index 1 +
        ]
    } cond ;

: definition-position ( definition -- position )
    [ start-line>> ] [ start-column>> ] bi 2array ;

: range-key ( definition -- range )
    { [ start-line>> ] [ start-column>> ]
      [ end-line>> ] [ end-column>> ] } cleave 4array ;

! Cut one range out of lines, keeping the rest of its
! first and last lines joined on one line.
:: splice-out ( lines range -- lines' )
    range first4
    :> end-column :> end-line :> start-column :> start-line
    start-line 1 - :> first-index
    end-line 1 - :> last-index
    0 start-column first-index lines nth subseq
    end-column last-index lines nth length
    last-index lines nth subseq append :> merged
    0 first-index lines subseq
    merged 1array append
    last-index 1 + lines length lines subseq append ;

:: remove-ranges ( lines definitions -- text )
    definitions [ range-key ] map members sort reverse
    :> ranges
    lines :> work!
    ranges [ work swap splice-out work! ] each
    work "\n" join ;

PRIVATE>

! Every definition in text, in source order, with exact
! start/end positions and verbatim sliced text.  Throws on
! an unterminated definition, string or bracketed literal,
! and on raw-text forms the lexer cannot bound (STRING:,
! [[, R/ and kin); the ? words below turn that into f.
:: scan-source-definitions ( text -- definitions )
    text split-lines :> lines
    lines lexemes-of :> lexemes
    V{ } clone :> acc
    lines lexemes 0 lexemes length acc scan-range
    acc [ definition-position ] sort-by >array ;

:: scan-source-definitions? ( text -- definitions/f )
    [ text scan-source-definitions ] [ drop f ] recover ;

! The definition of name starting on line (a where line),
! or f when the scan fails or nothing matches.  Several
! definitions may share the line; the name picks between
! them, and a same-name redefinition on one line resolves
! to the last, which is the one in force.
:: source-definition-at? ( text name line -- definition/f )
    text scan-source-definitions? [
        [ dup name>> name =
          swap start-line>> line = and ] filter ?last
    ] [ f ] if* ;

! Names defined by forms of the given kinds, or f when the
! scan fails.
:: source-definition-names? ( text kinds -- names/f )
    text scan-source-definitions? [
        [ kind>> kinds member? ] filter
        [ name>> ] map members
    ] [ f ] if* ;

! Text with every definition of the given kinds whose name
! is in names cut out, everything else -- comments
! included -- preserved.  f when the scan fails; the
! original text unchanged when nothing matches.
:: remove-source-definitions? ( text names kinds -- text/f )
    text scan-source-definitions? [
        [ dup kind>> kinds member?
          swap name>> names member? and ] filter
        dup empty? [ drop text ]
        [ text split-lines swap remove-ranges ] if
    ] [ f ] if* ;

