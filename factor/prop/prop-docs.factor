USING: help.markup help.syntax kernel sequences
strings ;
IN: factor.prop

HELP: prop-seed!
{ $values { "seed" "an integer" } }
{ $description "Seeds the deterministic xorshift64* generator. The same seed always produces the same inputs, so a property failure is reproducible from the seed alone. Seed 0 is replaced by a fixed nonzero constant." } ;

HELP: gen-phrase
{ $values { "phrase" "an array of notes" } }
{ $description "Generates a phrase of 0 to 6 notes; about one note in six is a rest (pitch f). Ratios and durations come from small just-intonation sets, so generated phrases stay musical and exact." } ;

HELP: check-property
{ $values { "name" string } { "gen" "a quotation ( -- input )" }
  { "prop" "a quotation ( input -- ? )" }
  { "trials" "an integer" } { "seed" "an integer" }
  { "assoc" "a report assoc" } }
{ $description "Runs one property, stopping at the first counterexample and shrinking it greedily: array elements are removed or shrunk, numbers move toward 0 and 1, and a candidate counts only while the property still fails cleanly (an erroring candidate is malformed, not smaller). The report carries name, trials run, failures, the original counterexample, the shrunk input, and shrink steps. Shrinking is generic, without a schema, so a shrunk note can be an empty array when the property only cares about phrase length." } ;

HELP: law-properties
{ $values { "properties" "an array of { name gen prop }" } }
{ $description "The 22 Lean bridge laws of music (7) and music.forms (15), restated as random properties against the real Factor words, under their LAWS: names. On 2027-01-02 six of them failed whenever a generated phrase contained a rest: transpose-note multiplied f by the ratio and raised, while the Lean model (pitch as Option Rat) defines a rest transposing to itself. transpose-note now matches the model; freq-of likewise returns f on a rest (law_freqOf_rest, 2027-01-02)." } ;

HELP: extra-properties
{ $values { "properties" "an array of { name gen prop }" } }
{ $description "Four value properties added after mutation testing left six survivors: freqs values, canon voice totals, steps last pitch, and ostinato coverage. The length-only laws could not see a wrong transposition ratio, a wrong canon delay, or floor in place of ceiling." } ;

HELP: run-properties
{ $values { "trials" "an integer" } { "seed" "an integer" }
  { "reports" "an array of report assocs" } }
{ $description "Runs every property in all-properties (26) for the given trials each, under one seed for the whole run." } ;

HELP: properties.
{ $values { "trials" "an integer" } { "seed" "an integer" } }
{ $description "Prints one line per property and the failure count, with counterexamples and their shrunk forms." } ;

ARTICLE: "factor.prop" "Factor Music Words: property testing"
"The " { $vocab-link "factor.prop" } " vocabulary is a prototype (2027-01-02) of property testing with shrinking, the second mechanism borrowed from the Blood language study after factor.caps. The Lean bridge proves laws about translated definitions; this runs the same laws as seeded random properties against the real Factor words, which is how the rest-transposition gap between model and words was found. Generation is deterministic (xorshift64*), inputs are phrases with rests, and failures shrink to a small counterexample. See " { $vocab-link "factor.prop.mutate" } " for the mutation half."
{ $subsections prop-seed! gen-phrase check-property law-properties extra-properties run-properties properties. } ;

ABOUT: "factor.prop"
