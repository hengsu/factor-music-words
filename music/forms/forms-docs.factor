USING: help.markup help.syntax kernel math music sequences ;
IN: music.forms

HELP: rep
{ $values { "phrase" "a phrase" } { "n" integer }
    { "phrase'" "the phrase repeated n times" } }
{ $description "Repeats a phrase n times in sequence." } ;

HELP: rondo
{ $values { "refrain" "a phrase" } { "episodes" "an array of phrases" }
    { "phrase" "the assembled rondo" } }
{ $description "Assembles a rondo: the refrain returns after every episode. Episodes { B C } give ABACA; { B C B } give ABACABA (sonata rondo); no episodes give the refrain alone." }
{ $examples
    { $example "USING: music music.forms prettyprint ;" "{ { 1 1 } } { { { 2 1 } } } rondo ." "{ { 1 1 } { 2 1 } { 1 1 } }" } } ;

HELP: ternary
{ $values { "a" "a phrase" } { "b" "a phrase" }
    { "phrase" "the assembled ABA form" } }
{ $description "Ternary form: statement, contrast, return (da capo) — A B A." } ;

HELP: binary
{ $values { "a" "a phrase" } { "b" "a phrase" }
    { "phrase" "the assembled AABB form" } }
{ $description "Binary form: two sections, each repeated — A A B B." } ;

HELP: variations
{ $values { "theme" "a phrase" }
    { "quots" "an array of quotations with stack effect ( phrase -- phrase )" }
    { "phrase" "the theme followed by its variations" } }
{ $description "Theme and variations: the theme, followed by the theme transformed by each quotation in turn. The quotations are typically combinators such as retrograde or transposition." } ;

HELP: ostinato
{ $values { "bass" "a short phrase" } { "melody" "a phrase" }
    { "voices" "an array of two phrases" } }
{ $description "A ground bass, as in a passacaglia or chaconne: the bass is repeated as many times as its length needs to cover the melody, and the two are overlaid as voices with " { $link par } "." } ;

HELP: steps
{ $values { "phrase" "a phrase" } { "step" "a transposition ratio" }
    { "n" integer } { "phrase'" "the assembled sequence" } }
{ $description "A melodic sequence: the phrase repeated n times, the k-th repetition transposed by step^k." } ;

{ rondo ternary binary variations ostinato steps } related-words

ARTICLE: "music.forms" "Factor Music Words: formatters for fixed forms"
"The " { $vocab-link "music.forms" } " vocabulary provides formatters: higher-order combinators that assemble complete pieces in classical fixed forms from thematic material, on top of the phrase model of the " { $vocab-link "music" } " vocabulary. Its words carry Lean bridge declarations, laws and differential cases, and the vocabulary verifies as a whole. The formatters that touch rests -- rests, delayed entries and canon -- live in the " { $vocab-link "music.forms.rest" } " vocabulary."
{ $subsections rondo ternary binary variations ostinato steps rep } ;

ABOUT: "music.forms"
