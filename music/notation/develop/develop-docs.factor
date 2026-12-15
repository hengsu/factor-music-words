USING: help.markup help.syntax kernel
       music.notation.develop sequences ;
IN: music.notation.develop

HELP: develop-candidate
{ $class-description "One motive-development candidate: label for display, kind the move family (transposition, inversion, retrograde, augmentation, rhythm, sequence, imitation, fragment, ornament, original), voice the developed voice (for imitation, the answering voice), score a ready-to-engrave score holding the voice (both voices for imitation), and metrics the measurements the ranking used." } ;

HELP: develop-metrics
{ $class-description "The measurements behind a candidate's rank. penalty is the ranking key, lower first: ji-mean-cents + 2*range-excess + mean-leap + 10*(1-contour) + 4*|beats/original-beats - 1| - 5*exact-fraction. ji-mean-cents is the duration-weighted mean deviation in cents of each candidate pitch class sounded against the harmony pitch classes; exact-fraction is the share of those sonorities that are an exact just triad or septimal seventh; range-semitones and range-excess measure the candidate range and its excess over the original; mean-leap is the mean absolute melodic interval in semitones; contour is the share of melodic direction signs matching the original; beats is the candidate length; errors and warnings are validate-score counts on the candidate score." } ;

HELP: develop-candidates
{ $values { "voice" "a motive voice" }
    { "harmony" "a sequence of pitches, or empty" }
    { "candidates" "ranked develop-candidate tuples" } }
{ $description "Applies every standard development move to voice and ranks the results by penalty, ties by label: the original; diatonic transposition by -3..+4 steps except 0; strict transposition by fourth and fifth; strict and diatonic inversion about the first pitch; retrograde; strict and diatonic retrograde inversion; augmentation x2 and diminution /2; dotted and reverse-dotted rhythm; sequence up and down a step over three statements; imitation at the fifth and at the octave entering one bar later; head and tail fragments; and a prall ornament on the first note. Each candidate is measured against harmony (empty means no harmonic reference, so the JI terms are 0) and against the original; see develop-metrics for the formula. Candidates whose score fails validation with an error are dropped. A motive with no pitched note throws. The ranking is a sorting aid for the revision loop, not a judgment: every component is exposed in the metrics." } ;

HELP: motive-candidates
{ $values { "voice" "a motive voice" }
    { "candidates" "ranked develop-candidate tuples" } }
{ $description "develop-candidates against the tonic triad built on the motive's first pitch (root, major third and fifth by strict interval), the quick authoring form when no harmony is at hand." } ;

HELP: develop-top
{ $values { "voice" "a motive voice" }
    { "harmony" "a sequence of pitches, or empty" }
    { "n" "how many candidates" }
    { "candidates" "the n best-ranked candidates" } }
{ $description "The n best-ranked development candidates against harmony, for feeding the revision loop's variant blocks in a Markdown composition notebook." } ;

HELP: candidate-penalty
{ $values { "candidate" "a develop-candidate" }
    { "penalty" "the ranking key, lower first" } }
{ $description "The penalty a candidate was ranked by; see develop-metrics for its components." } ;

ARTICLE: "music.notation.develop"
"Factor Music Words: motive development"
"The " { $vocab-link "music.notation.develop" }
" vocabulary generates labeled development candidates for a motive voice -- transpositions, inversions, retrograde, augmentation, rhythm variants, sequences, imitation, fragments, ornament -- measures each against a stated harmony in just-intonation terms and against the original's range, leap, contour and length, and ranks them by a transparent penalty whose components are all exposed. It feeds the Markdown revision loop: develop-top picks the candidates worth engraving as variant blocks to hear side by side."
{ $subsections develop-candidates motive-candidates
    develop-top candidate-penalty } ;

ABOUT: "music.notation.develop"
