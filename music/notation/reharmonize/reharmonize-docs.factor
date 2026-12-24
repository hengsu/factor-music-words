USING: help.markup help.syntax kernel
       music.notation.reharmonize sequences ;
IN: music.notation.reharmonize

HELP: insert-secondary-dominant
{ $values { "skeleton" "harmony-chord sequence" }
    { "index" "target chord" }
    { "skeleton'" "transformed skeleton" } }
{ $description "Insert V7 of the chord at index before it, on half its beats; the target keeps the other half. Roots are spelled in the current tonic/tuning context." } ;

HELP: ii-v-ize
{ $values { "skeleton" "harmony-chord sequence" }
    { "index" "target chord" }
    { "skeleton'" "transformed skeleton" } }
{ $description "Insert ii7-V7 of the chord at index before it, a quarter of its beats each; the target keeps half. Before a tonic this is ii-V-I." } ;

HELP: tritone-substitute
{ $values { "skeleton" "harmony-chord sequence" }
    { "index" "dominant chord" }
    { "skeleton'" "transformed skeleton" } }
{ $description "Replace a dominant-quality chord by the dominant a diminished fifth below (V7 to flat-II7), same quality and beats. Spelling moves with the root." } ;

HELP: substitution-cost
{ $values { "chord" "dominant harmony-chord" }
    { "cents" "largest enharmonic-pair distance" } }
{ $description "The price of the tritone symmetry in just intonation: enharmonically paired tones of the chord and its substitute, largest cents distance under the current tonic/tuning context. About 41 cents for G7 under a C anchor; zero only in equal temperament." } ;

HELP: borrow-substitute
{ $values { "skeleton" "harmony-chord sequence" }
    { "index" "chord" }
    { "skeleton'" "transformed skeleton" } }
{ $description "Modal interchange in narrow form: same root, parallel mode's quality (IV to iv, I to i, and back). Other qualities throw." } ;

HELP: shuttle
{ $values { "tonic" "pitch" } { "mode" "shuttle mode" }
    { "beats" "beats per chord" }
    { "skeleton" "two-chord skeleton" } }
{ $description "A two-chord modal shuttle: dorian i-IV, mixolydian I-flat-VII, aeolian i-flat-VI, lydian I-II. The colour degree's ratio is the tuning table's choice (flat-VII is 7/4 septimal, 9/5 fifth-chain)." } ;

HELP: shuttle-modes
{ $values { "modes" "mode names" } }
{ $description "The shuttle modes shuttle accepts." } ;

ARTICLE: "music.notation.reharmonize" "Reharmonization"
"Jazz/popular chord addition and substitution (Open Music Theory v2) as skeleton transformations: secondary dominants, ii-V insertion, tritone substitution with its just-intonation cost, modal borrowing, and modal shuttles. Tension qualities live in music.notation.accompaniment. See examples/reharmonize.md." ;

ABOUT: "music.notation.reharmonize"
