USING: help.markup help.syntax kernel sequences
strings ;
IN: factor.caps

HELP: CAPS:
{ $syntax "CAPS: word needs cap ... fails failure ... ;" }
{ $description "Declares what a word needs from the world (file, network, randomness, mutation, clock, environment, process, ffi, io) and how it can fail (division-by-zero, not-found, parse-error, index-error, type-error, io-error, invalid-argument, overflow). Either section may be omitted. A word in another vocabulary is named vocab:word. Names are checked against a known list; extend it with " { $link register-cap } " or " { $link register-failure } " before the declaration. The declaration sits after the definition, one line per word, beside the stack effect it complements." } ;

HELP: VOCAB-CAPS:
{ $syntax "VOCAB-CAPS: needs cap ... ;" }
{ $description "Sets a needs ceiling for the current vocabulary: no annotated word in it may need more than the listed capabilities, directly or through callees. Breaches are reported by " { $link caps-violations } " as over-ceiling, even when the word is honestly declared." } ;

HELP: VOCAB-CAPS-FOR:
{ $syntax "VOCAB-CAPS-FOR: vocab needs cap ... ;" }
{ $description "Sets a needs ceiling for another vocabulary, so one annotation vocabulary can cap a whole project in one place. " { $vocab-link "factor.caps.project" } " uses it for every main vocabulary." } ;

HELP: caps-coverage
{ $values { "vocab-name" string } { "assoc" "annotated/public assoc" } }
{ $description "How many of a vocabulary's public words carry a CAPS: declaration. The vocabulary must be loaded first; an unloaded vocabulary reports zero of zero." } ;

HELP: inferred-caps
{ $values { "word" "a word" } { "assoc" "needs/fails assoc" } }
{ $description "The union of the annotations of every annotated word reachable from word through its call graph, itself included, walking nested quotations and passing through unannotated intermediates. Unannotated leaves contribute nothing: this is a declared-contract checker, not effect inference, and its soundness is the honesty of the leaf annotations." } ;

HELP: caps-violations
{ $values { "vocab-name" string } { "violations" "sequence of assocs" } }
{ $description "Under-declared contracts (declared needs/fails not covering reachable callees) and ceiling breaches among the annotated words of a vocabulary. Each violation names the word, the kind, the missing needs and fails, and the callees that require them." } ;

HELP: caps-report.
{ $values { "vocab-name" string } }
{ $description "Prints " { $link caps-violations } " for a vocabulary, or ok when there are none." } ;

ARTICLE: "factor.caps" "Factor Music Words: needs/fails annotations"
"The " { $vocab-link "factor.caps" } " vocabulary is a prototype (2026-12-31) of capability and failure annotations for words, suggested by a study of the Blood language; ownership and linear types were rejected for Factor, but declaring what a word needs and how it can fail complements the stack effect. Syntax is a declaration vocabulary in the style of factor.lean.decl rather than a redefinition of the defining words, which would fight every other defining form and break reload. " { $link POSTPONE: CAPS: } " annotates one word in one line; " { $link POSTPONE: VOCAB-CAPS: } " caps a whole vocabulary. Checking propagates annotations through the call graph, so a word must declare everything its callees need or can fail with. See factor.caps.demo for annotated real music words, a deliberate under-declaration, and factor.caps.demo.ceiling for a ceiling breach. Since 2027-01-02 the standard-library leaves are annotated in factor.caps.leaves and generated declarations cover every public word of the main vocabularies in factor.caps.project."
{ $subsections POSTPONE: CAPS: POSTPONE: VOCAB-CAPS: POSTPONE: VOCAB-CAPS-FOR: inferred-caps caps-violations caps-coverage caps-report. } ;

ABOUT: "factor.caps"
