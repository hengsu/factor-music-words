USING: help.markup help.syntax kernel sequences ;
IN: factor.logic-demo

HELP: load-note-facts
{ $values { "facts" "{ voice step midi } triples" } }
{ $description "Replace the note fact base. Voice is a string, step a 0-based position, midi a pitch number." } ;

HELP: parallel-fifths
{ $values { "triples" "{ voice voice step } triples, sorted" } }
{ $description "Voice pairs moving in the same direction in fifth class (interval mod 12 = 7) at a step and the next, derived by logic rules over the note facts. Contrary motion between fifth-class intervals is not reported." } ;

HELP: parallel-octaves
{ $values { "triples" "{ voice voice step } triples, sorted" } }
{ $description "As parallel-fifths, for octave class (interval mod 12 = 0)." } ;

HELP: clean-voices
{ $values { "voices" "voice strings, sorted" } }
{ $description "Voices taking part in no parallel fifth or octave, by negation as failure over the parallel rules." } ;

HELP: load-dependency-facts
{ $values { "pairs" "{ vocab dependency } pairs" } }
{ $description "Replace the dependency fact base: the first vocabulary depends on the second." } ;

HELP: dependents-of
{ $values { "vocab" "a vocabulary name" }
  { "vocabs" "vocabulary names, sorted" } }
{ $description "Every vocabulary that transitively depends on vocab: the impact set when vocab changes. A cyclic fact base does not terminate (extra/logic has no tabling)." } ;

HELP: dependencies-of
{ $values { "vocab" "a vocabulary name" }
  { "vocabs" "vocabulary names, sorted" } }
{ $description "Every vocabulary vocab transitively depends on." } ;

HELP: reset-demo-facts
{ $description "Clear both fact bases." } ;

ARTICLE: "factor.logic-demo"
"Logic demo: extra/logic on this project's questions"
"A small prototype (2026-12-31) trying Factor's extra/logic on two questions from this project: parallel fifths and octaves plus clean voices as rules over note facts, and transitive vocabulary dependents as rules over dependency facts. The fact base is global and replaced on load; this is a demo, not a library. extra/logic has no occurs check, no indexing and no tabling, so query cost grows with the fact count and cyclic dependency facts do not terminate; factor.logic-demo.bench measures the growth. Arithmetic callbacks must name every logic variable they read literally in the quotation, because invoke* collects variables from the quotation text."
{ $subsections load-note-facts parallel-fifths parallel-octaves
  clean-voices load-dependency-facts dependents-of
  dependencies-of reset-demo-facts } ;

ABOUT: "factor.logic-demo"
