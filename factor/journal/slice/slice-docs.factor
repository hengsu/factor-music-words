USING: help.markup help.syntax ;
IN: factor.journal.slice

HELP: source-definition
{ $class-description "One definition located in source text: its defining form (kind, for example \":\", \"MACRO:\" or \"GENERIC:\"), defined name (for M:, the generic name; for SYMBOLS:/SINGLETONS:, one record per name over the same range), start and end positions (1-based lines, 0-based character columns, end exclusive), and the verbatim sliced text. Comments before the definition are not part of the slice; comments inside it are." } ;

HELP: scan-source-definitions
{ $values { "text" "Factor source text" } { "definitions" "a sequence of " { $link source-definition } } }
{ $description "Locates every definition in text, in source order, by lexing with Factor's own lexer and string parser. Nothing is executed or fully parsed: the parser records only a definition's starting line, and slicing runs inside the journal observer during a compilation unit, where re-parsing would redefine words. A semicolon inside a string, a quotation's string, a CHAR: literal or a comment does not end a definition, and several definitions on one line slice apart. Recognised forms end at \";\" (: :: V: V:: MACRO: SYNTAX: M: TUPLE: ERROR: PREDICATE: UNION: INTERSECTION: BUILTIN: SYMBOLS: SINGLETONS:), at the effect's closing parenthesis (GENERIC: MATH: GENERIC#: HOOK:, which have no \";\"), after a fixed token count (SYMBOL: SINGLETON: MIXIN: DEFER: SLOT: ALIAS: C: INSTANCE:), or after one object (CONSTANT: INITIALIZED-SYMBOL:). A defining token inside a quotation is recognised, as the parser executes it at parse time." }
{ $notes "Lexical, not a full parse, and assumes loadable source. Raw-text forms the lexer cannot bound (multiline's STRING:, [[, /* and kin, regexp's R/) and unterminated definitions, strings or bracketed literals throw; an unknown custom raw form other than a string literal can still mis-slice. Sliced text joins lines with a newline, normalising CRLF." } ;

HELP: scan-source-definitions?
{ $values { "text" "Factor source text" } { "definitions/f" "a sequence of definitions, or f" } }
{ $description "Like " { $link scan-source-definitions } ", but a scan failure is f instead of an error, so callers can fall back to a heuristic rather than slice wrong." } ;

HELP: source-definition-at?
{ $values { "text" "Factor source text" } { "name" "a definition name" } { "line" "a 1-based starting line" } { "definition/f" "a " { $link source-definition } ", or f" } }
{ $description "The definition of name starting on line, as the journal looks one up from a where location, or f when the scan fails or nothing matches. Several definitions may share the line; the name picks between them, and a same-name redefinition on one line resolves to the last, which is the one in force." } ;

HELP: source-definition-names?
{ $values { "text" "Factor source text" } { "kinds" "a sequence of defining-form strings" } { "names/f" "a sequence of names, or f" } }
{ $description "Names defined by forms of the given kinds, or f when the scan fails. The proposal gate uses this to find what a proposal replaces." } ;

HELP: remove-source-definitions?
{ $values { "text" "Factor source text" } { "names" "a sequence of definition names" } { "kinds" "a sequence of defining-form strings" } { "text/f" "the remaining text, or f" } }
{ $description "Text with every definition of the given kinds whose name is in names cut out by exact range, everything else -- comments included -- preserved. f when the scan fails; the original text unchanged when nothing matches. The proposal gate builds its shadow file this way." } ;

ARTICLE: "factor.journal.slice" "Parser-based source slicing"
"Definitions are located by lexing source text with Factor's own lexer and string parser, giving exact start/end positions and verbatim text without executing anything. See " { $link scan-source-definitions } "." ;

ABOUT: "factor.journal.slice"
