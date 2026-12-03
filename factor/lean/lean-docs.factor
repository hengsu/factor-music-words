USING: help.markup help.syntax kernel sequences strings ;
IN: factor.lean

HELP: factor>lean
{ $values { "string" string } { "types" sequence } { "vocabs" sequence } { "lean-string" string } }
{ $description "Translates one Factor word definition, given as a string, into a Lean 4 definition. The definition must carry a stack-effect declaration; " { $snippet "types" } " is an assoc from stack-effect slot names to Lean types (a trailing prime on a slot name is ignored), and " { $snippet "vocabs" } " lists the vocabularies the word's body may use, which are added to the parser's search path. Translation works by symbolic stack execution over a typed subset of Factor: literals, quotations, arithmetic and comparisons, shuffle words (exact, on the symbolic stack), sequence words, the map/reduce/filter/curry/call/dip/keep/bi/bi@/cleave/compose combinators, if/when/unless (both branches are executed on the same starting stack and must leave the same stack shape; differing values become if-then-else expressions), and simple :: locals. Words outside the subset raise an error instead of being mistranslated. Each call starts from a fresh word table, so a definition can only use the combinator templates and the type-directed first/second projections; use " { $link factor-file>lean } " to translate interdependent words." }
{ $examples
  { $example "USING: factor.lean prettyprint ;" "\": retro ( phrase -- phrase' ) reverse ;\" { { \"phrase\" \"Phrase\" } } { \"sequences\" } factor>lean ." "\"def retro (phrase : Phrase) : Phrase := List.reverse phrase\"" }
} ;

HELP: factor-file>lean
{ $values { "path" string } { "types" sequence } { "lean-string" string } }
{ $description "Translates every word definition in a Factor source file into Lean 4 definitions, in file order, so that later words can call the ones already translated. The vocabularies named by the file's USING: line, plus its IN: vocabulary, form the parser's search path; if the IN: vocabulary is not loaded yet, the file is loaded first. The result is the definitions joined by blank lines. It does not emit the Lean prelude (the type definitions the output refers to, such as Note and Phrase for the music vocabulary); prepend it before feeding the result to Lean." } ;

HELP: lean-check
{ $values { "lean-string" string } { "errors" sequence } }
{ $description "Writes a Lean source string to a temporary file, runs Lean on it (the " { $snippet "lean-command" } " symbol in factor.lean.private names the binary; default " { $snippet "lean" } "), and returns the lines of Lean's output that report errors. An empty result means the source typechecked." } ;

HELP: verify-factor-word
{ $values { "string" string } { "types" sequence } { "vocabs" sequence } { "prelude" string } { "specs" sequence } { "report" "an assoc" } }
{ $description "Translates one word definition with " { $link factor>lean } " and verifies Lean property statements about it (layer L1). Each spec is an assoc with " { $snippet "name" } " and " { $snippet "statement" } " (a Lean proposition, usually a ∀-statement over the generated definitions) and an optional " { $snippet "tactic" } ". Without a tactic, a palette is tried: " { $snippet "first | rfl | decide | simp [defs] | simp [defs, Rat.zero_add, Rat.add_zero]" } ". The report assoc has " { $snippet "translation" } ", " { $snippet "source" } " (the full generated Lean file, usable as a skeleton for manual proofs), " { $snippet "proved" } " and " { $snippet "unproved" } " (spec names; a name counts as proved only when its " { $snippet "#print axioms" } " line shows no sorryAx), " { $snippet "errors" } " and the raw " { $snippet "output" } "." } ;

HELP: verify-factor-file
{ $values { "path" string } { "types" sequence } { "prelude" string } { "specs" sequence } { "report" "an assoc" } }
{ $description "Like " { $link verify-factor-word } ", but translates a whole source file with " { $link factor-file>lean } " first, so the specs can state laws about any of its words." } ;

HELP: diff-test-word
{ $values { "string" string } { "types" sequence } { "vocabs" sequence } { "prelude" string } { "cases" sequence } { "report" "an assoc" } }
{ $description "Differential testing (layer L2): translates one word definition with " { $link factor>lean } ", then runs each case on both sides — the Factor quotation in the case's " { $snippet "factor" } " slot (run on an empty stack; it must leave exactly one value) and the Lean expression in its " { $snippet "lean" } " slot (evaluated with #eval in a file built from the prelude and the translation) — and compares the two values in a canonical text form. The report assoc has " { $snippet "passed" } " and " { $snippet "failed" } " (case names) and " { $snippet "details" } " (per case: name, both renderings, and whether they matched). Canonical form: rationals as n/d, lists as [a, b], a two-number array as a note ⟨r, d⟩; a case whose value is a two-number list rather than a note should carry " { $snippet "\"shape\" \"list\"" } ". Floats (from words that pass through >float, like freq-of) are rendered through their decimal print, so they match the exact rational only when the decimal is exact. Values are compared as one line of #eval output, so cases should stay small." } ;

HELP: diff-test-file
{ $values { "path" string } { "types" sequence } { "prelude" string } { "cases" sequence } { "report" "an assoc" } }
{ $description "Like " { $link diff-test-word } ", but translates a whole source file with " { $link factor-file>lean } " first." } ;

ARTICLE: "factor.lean" "Factor Music Words: Lean translation"
"The " { $vocab-link "factor.lean" } " vocabulary is a prototype translator from Factor to Lean 4, built as Stage 1 of the design in LEAN-BRIDGE-DESIGN.md. It takes word definitions as strings and produces Lean definitions by symbolic stack execution: the stack is a list of Lean expressions, shuffle words rearrange it for free, quotations become lambda expressions, and combinators such as map, reduce and curry have dedicated rules. Stack-effect declarations supply the shape of each definition and a type environment supplies the types the effects do not carry."
{ $heading "What it covers" }
"Literals (integers and rationals), the arithmetic words and comparisons (mod, min, max, zero?), append and reverse, length/rest/nth/cons/empty?, first/second (a Note projection or a list head, chosen by the argument's type), map/reduce/filter/curry/call/dip/keep/bi/bi@/cleave/compose, if/when/unless, 2array (as a Note construction or a two-element list, chosen by the declared result type), >float (dropped, keeping rational arithmetic exact), the shuffle words dup/drop/swap/over/nip/tuck/rot/-rot/pick/2dup/2drop/2swap, array literals of quotations (for cleave), and simple :: locals whose names are bound by the effect declaration. Element types propagate through List types, so map over a List Phrase needs no per-word annotation. Anything else — recursion, generic words, IO, ffi — is reported as an error naming the word."
{ $heading "Status and verification" }
"Stages 1–2 translate the whole " { $vocab-link "music" } " vocabulary plus a synthetic Stage 2 word set exercising every construct above. The generated definitions were checked with Lean itself: with the Note/Phrase prelude prepended, the output typechecks, and evaluating examples through the generated words reproduces the hand-computed values (and, for the music words, the values of the hand-written Lean port) exactly. Stage 3 adds layer L1: " { $link verify-factor-file } " generates theorems from stated laws and tries a tactic palette (or a spec-supplied tactic), counting a law as proved only when its #print axioms line is free of sorryAx. On the music vocabulary, retro_retro, transposeNote_one and stretchNote_one fall to the palette, totalDur_singleton and the totalDur append law need spec-supplied tactics, and the totalDur/up invariance law is honestly reported unproved by the palette. Stage 4 adds layer L2: " { $link diff-test-file } " runs the same inputs through the Factor originals and the generated Lean definitions and compares canonical renderings of the results; all 8 music cases and 4 synthetic Stage 2 cases agree, including the freqs cases, whose Factor side passes through floats."
{ $subsections factor>lean factor-file>lean lean-check verify-factor-word verify-factor-file diff-test-word diff-test-file } ;

ABOUT: "factor.lean"
