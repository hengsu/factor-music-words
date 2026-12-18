USING: help.markup help.syntax kernel sequences strings ;
IN: factor.lean.decl

HELP: LEAN-TYPES:
{ $syntax "LEAN-TYPES: { { \"slot\" \"LeanType\" } ... } ;" }
{ $description "Registers the Lean bridge type environment for the current vocabulary: an assoc from stack-effect slot names to Lean type strings, in the same format the bridge's translation words take as an argument. Later declarations merge by slot name, later entries winning. The declaration is registered at load time; " { $link "factor.lean" } "'s verify-factor-vocab reads it back, so the type environment lives with the definitions it describes." } ;

HELP: LAWS:
{ $syntax "LAWS: { H{ { \"name\" \"law_name\" } { \"statement\" \"∀ ...\" } } ... } ;" }
{ $description "Registers Lean property statements (layer L1 specs) for the current vocabulary. Each spec is an assoc with " { $snippet "name" } " and " { $snippet "statement" } " and an optional " { $snippet "tactic" } ", exactly as verify-factor-file takes them. Entries replace earlier ones with the same name, so reloading a file is idempotent. Write the declaration after the definitions the statements mention." } ;

HELP: CASES:
{ $syntax "CASES: { H{ { \"name\" \"case\" } { \"lean\" \"expr\" } { \"factor\" [ ... ] } } ... } ;" }
{ $description "Registers differential-test cases (layer L2) for the current vocabulary. Each case is an assoc with " { $snippet "name" } ", a Lean expression under " { $snippet "lean" } ", a Factor quotation under " { $snippet "factor" } " (run on an empty stack, leaving exactly one value), and an optional " { $snippet "shape" } ", exactly as diff-test-file takes them. The quotation resolves word references at parse time, so the declaration must come after the definitions it uses. Entries replace earlier ones with the same name." } ;

HELP: LEAN-PRELUDE-FILE:
{ $syntax "LEAN-PRELUDE-FILE: \"prelude.lean\" ;" }
{ $description "Registers a Lean prelude file for the current vocabulary: text prepended to the generated Lean before typechecking, proving and differential testing, for the type definitions the translation refers to (Note and Phrase for the music vocabulary, for example). A relative path resolves against the directory of the declaring source file." } ;

HELP: lean-declaration-record
{ $values { "vocab-name" string } { "record/f" "an assoc or f" } }
{ $description "The declarations registered for a vocabulary by " { $link POSTPONE: LEAN-TYPES: } ", " { $link POSTPONE: LAWS: } ", " { $link POSTPONE: CASES: } " and " { $link POSTPONE: LEAN-PRELUDE-FILE: } ", or f when the vocabulary has none. The record assoc has " { $snippet "types" } ", " { $snippet "laws" } ", " { $snippet "cases" } ", " { $snippet "prelude-file" } ", " { $snippet "prelude-dir" } " and " { $snippet "source-files" } " keys. It is the live registry entry; do not mutate it." } ;

HELP: clear-lean-declarations
{ $values { "vocab-name" string } }
{ $description "Forgets a vocabulary's registered Lean declarations. verify-factor-vocab clears before reloading the source files, so declarations removed from a file do not linger." } ;

HELP: V:
{ $syntax "V: name ( in -- out ) body ;" }
{ $description "Route B defining word (design §12.4): defines a word with the syntax of : and additionally captures the exact source text from the lexer into the word property lean-source (normalised to start with :), the definition-time search vocabularies into lean-vocabs, and resets the attached laws and cases on redefinition. " { $link POSTPONE: LAW: } " and " { $link POSTPONE: CASE: } " after the definition attach to this word, and the bridge's verify-word checks it. The locals form is " { $link POSTPONE: V:: } ". Auto-verify on definition is opt-in through the " { $link lean-auto-verify } " symbol (default off)." } ;

HELP: V::
{ $syntax "V:: name ( in -- out ) body ;" }
{ $description "The locals form of " { $link POSTPONE: V: } ": defines a word with the syntax of ::, capturing the exact source text into lean-source (normalised to start with ::), the definition-time search vocabularies into lean-vocabs, and resetting the attached laws and cases on redefinition. " { $link POSTPONE: LAW: } " and " { $link POSTPONE: CASE: } " attach as for " { $link POSTPONE: V: } ", and the bridge's verify-word checks the word. The translator's definition splitter recognises V:: lines, so whole-vocabulary translation and type proposals include V::-defined words. Auto-verify on definition is opt-in through " { $link lean-auto-verify } " (default off)." } ;

HELP: LAW:
{ $syntax "LAW: H{ { \"name\" \"law_name\" } { \"statement\" \"∀ ...\" } } ;" }
{ $description "Attaches one L1 spec assoc (name, statement, optional tactic) to the most recent " { $link POSTPONE: V: } " or " { $link POSTPONE: V:: } " definition, replacing an earlier attachment with the same name. An error if the previous word was defined with neither." } ;

HELP: CASE:
{ $syntax "CASE: H{ { \"name\" \"case\" } { \"lean\" \"expr\" } { \"factor\" [ ... ] } } ;" }
{ $description "Attaches one L2 case assoc (name, lean, factor quotation, optional shape) to the most recent " { $link POSTPONE: V: } " or " { $link POSTPONE: V:: } " definition, replacing an earlier attachment with the same name. An error if the previous word was defined with neither." } ;

HELP: lean-auto-verify
{ $description "Symbol, default f. When set true, each " { $link POSTPONE: V: } " or " { $link POSTPONE: V:: } " definition runs the verification hook the bridge installs (lean-verify-hook) and stores the report in the word property lean-report. Default off: a Lean invocation takes seconds and laws are usually written after the definition, so definition-time verification would mostly check L0 alone." } ;

ARTICLE: "factor.lean.decl" "Factor Music Words: Lean bridge declarations"
"The " { $vocab-link "factor.lean.decl" } " vocabulary provides the in-file declaration forms of the Lean bridge's Stage 6 (design §12.3, Route A2): a vocabulary puts factor.lean.decl in its USING: line and writes " { $link POSTPONE: LEAN-TYPES: } ", " { $link POSTPONE: LAWS: } ", " { $link POSTPONE: CASES: } " and " { $link POSTPONE: LEAN-PRELUDE-FILE: } " declarations in its source file. The parsing words register the declarations at load time in a registry keyed by vocabulary name (Factor's vocab tuple has no property slot, measured, so the registry lives in this vocabulary), and the bridge's verify-factor-vocab reads them back, so a vocabulary verifies from its name alone and the type environment, laws and cases are maintained next to the definitions. Declaration contents reuse the bridge's existing type-environment and spec/case assoc formats as data literals; no new format is introduced. CASES: quotations resolve word references at parse time, so LAWS: and CASES: come after the definitions. Registering is idempotent under reload: types merge by slot name, laws and cases replace by name. Route B (design §12.4) adds the " { $link POSTPONE: V: } " and " { $link POSTPONE: V:: } " defining words with " { $link POSTPONE: LAW: } " and " { $link POSTPONE: CASE: } " attachments for word-level verification through the bridge's verify-word, with opt-in auto-verify on definition (lean-auto-verify, default off)."
{ $subsections POSTPONE: LEAN-TYPES: POSTPONE: LAWS: POSTPONE: CASES: POSTPONE: LEAN-PRELUDE-FILE: lean-declaration-record clear-lean-declarations POSTPONE: V: POSTPONE: V:: POSTPONE: LAW: POSTPONE: CASE: lean-auto-verify } ;

ABOUT: "factor.lean.decl"
