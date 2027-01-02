USING: help.markup help.syntax kernel sequences
strings ;
IN: factor.prop.mutate

HELP: mutants
{ $values { "mutants" "an array of mutant assocs" } }
{ $description "Single-token mutants of the definition regions of music.factor and forms.factor (before LAWS:; comments and declarations are not mutated): operator swaps (* to +, + to -), constant changes (0 to 1, 1 to 0, 2 to 3), first to second, ceiling to floor, and dropping a word (reverse, append, concat, rest, replicate, seq, up, map, reduce, not). Each mutant names its file, line, original line, mutated line, and description. Run from the repository root." } ;

HELP: run-mutation
{ $values { "trials" "an integer" }
  { "reports" "an array of report assocs" } }
{ $description "Runs every mutant in a subprocess against a shadow copy of the one mutated file, the repository as second vocabulary root, so the real tree is never touched. The subprocess runs the music and music.forms unit tests plus the factor.prop properties at the given trials each; a compile error, a unit-test failure, or a property failure kills the mutant, in that priority. Each report adds verdict and reason to the mutant. 39 mutants take about 30 seconds." } ;

HELP: mutation-summary
{ $values { "reports" "an array of report assocs" }
  { "assoc" "a total/killed/survived assoc" } }
{ $description "Counts verdicts in run-mutation reports." } ;

HELP: mutation.
{ $values { "trials" "an integer" } }
{ $description "Prints the mutant summary and every survivor with its file, line, and original and mutated lines. A survivor is a test gap with a name: on 2027-01-02 the first run left 6 of 39 alive (freq-of, freqs, the transposition ratio, the canon delay, ostinato ceiling), and four extra properties in factor.prop killed all of them." } ;

ARTICLE: "factor.prop.mutate" "Factor Music Words: mutation testing"
"The " { $vocab-link "factor.prop.mutate" } " vocabulary is a prototype (2027-01-02) of mutation testing: break the code a little, on purpose, in a shadow copy, and see whether the unit tests and the " { $vocab-link "factor.prop" } " properties notice. It covers music and music.forms only, with single-token mutants; equivalent mutants (changes no test can distinguish) would appear as survivors and need reading, not just counting."
{ $subsections mutants run-mutation mutation-summary mutation. } ;

ABOUT: "factor.prop.mutate"
