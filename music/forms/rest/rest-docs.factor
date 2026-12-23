USING: help.markup help.syntax kernel math music sequences ;
IN: music.forms.rest

HELP: rest-note
{ $values { "dur" "a duration in beats (a number)" }
    { "note" "a rest: a note whose pitch is f" } }
{ $description "Builds a rest of the given duration. A rest is a note whose pitch is " { $snippet "f" } "; renderers skip it, but its duration still advances the voice's clock." } ;

HELP: rest-note?
{ $values { "note" "a note" } { "?" "a boolean" } }
{ $description "Tests whether a note is a rest (its pitch is " { $snippet "f" } ")." } ;

HELP: delay-by
{ $values { "phrase" "a phrase" } { "beats" "a duration in beats (a number)" }
    { "phrase'" "the phrase, preceded by a rest" } }
{ $description "Delays a phrase's entry by the given number of beats, by prepending a rest. A delay of zero returns the phrase unchanged." } ;

HELP: canon
{ $values { "phrase" "a phrase" } { "delay" "the entry delay in beats (a number)" }
    { "interval" "the transposition ratio between successive voices" }
    { "n" integer } { "voices" "an array of n phrases" } }
{ $description "Strict imitation: voice k is the phrase transposed by interval^k and delayed by k times the delay. An interval of 1 gives a canon at the unison (a round); 3/2 gives a canon at the fifth; 2 at the octave." }
{ $examples
    { $example "USING: music music.forms.rest prettyprint ;" "{ { 1 1 } } 2 1 2 canon ." "{ { { 1 1 } } { { f 2 } { 1 1 } } }" } } ;

{ canon rest-note rest-note? delay-by } related-words

ARTICLE: "music.forms.rest" "Factor Music Words: rests, delayed entries and canon"
"The " { $vocab-link "music.forms.rest" } " vocabulary holds the formatters that touch rests: a rest is a note whose pitch is " { $snippet "f" } ", which the Lean bridge's Note model represents as none (pitch : Option Rat), so this vocabulary carries its own bridge declarations and verifies as a whole, apart from " { $vocab-link "music.forms" } "."
{ $subsections canon rest-note rest-note? delay-by } ;

ABOUT: "music.forms.rest"
