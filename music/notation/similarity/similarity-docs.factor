USING: help.markup help.syntax kernel
       music.notation.similarity sequences ;
IN: music.notation.similarity

HELP: similarity-options
{ $description "The analysis specification: sigma (Gaussian width in cents), tuple-size (1 pitches, 2 simultaneous interval pairs), periodic? (wrap at the octave), equivalence-sigma (f, or a width in cents softening octave equivalence the MAET way). Build with <similarity-options> and the similarity-sigma / similarity-tuple-size / similarity-periodic / similarity-equivalence-sigma setters." } ;

HELP: density-points
{ $values { "x" "sonority, voice, staff, staff group or score" }
    { "options" "similarity-options" }
    { "points" "weighted { cents weight } points, aggregated and sorted" } }
{ $description "The points a density is built from. Sonority points weigh 1; voice and score pitches weigh their sounding beats, simultaneous pairs their overlap in beats. Cents come from the exact ratio; spelling is dropped at this layer." } ;

HELP: points-similarity
{ $values { "points1" "weighted cents points" }
    { "points2" "weighted cents points" }
    { "options" "similarity-options" }
    { "cosine" "in [0, 1]" } }
{ $description "Cosine similarity of two Gaussian-smoothed densities, by the closed-form kernel sum. Sigma is the analyst's stated knob, with no perceptual calibration here; similarity-sweep shows its effect." } ;

HELP: points-entropy
{ $values { "points" "weighted cents points" }
    { "options" "similarity-options" }
    { "nats" "Renyi-2 entropy" } }
{ $description "Collision entropy -log <f, f> of the normalized density, the entropy with a closed form. Depends on sigma and the cents unit; compare only at the same options." } ;

HELP: music-similarity
{ $values { "x" "sonority, voice, staff or score" }
    { "y" "sonority, voice, staff or score" }
    { "options" "similarity-options" }
    { "cosine" "in [0, 1]" } }
{ $description "Similarity of two musical objects under options. Major and minor triads are 0.869 at r = 1, sigma 50, and exactly 1 at r = 2: interval pairs alone cannot tell them apart." } ;

HELP: music-entropy
{ $values { "x" "sonority, voice, staff or score" }
    { "options" "similarity-options" }
    { "nats" "Renyi-2 entropy" } }
{ $description "Entropy of one object's density under options." } ;

HELP: similarity-sweep
{ $values { "x" "musical object" } { "y" "musical object" }
    { "options" "similarity-options" }
    { "sigmas" "sequence of widths in cents" }
    { "assoc" "sigma to cosine" } }
{ $description "Music-similarity at each sigma, other options held: the curve, not a single uncalibrated number." } ;

HELP: candidate-similarity
{ $values { "original" "motive voice" }
    { "candidate" "develop-candidate" }
    { "options" "similarity-options" }
    { "cosine" "in [0, 1]" } }
{ $description "Similarity of a develop candidate's voice to the original motive. Rhythm variants and retrograde are 1 at r = 1: the density drops order and rhythm." } ;

HELP: develop-similarity-rows
{ $values { "voice" "motive voice" }
    { "harmony" "sequence of pitches, possibly empty" }
    { "options" "similarity-options" }
    { "rows" "{ label penalty similarity } rows" } }
{ $description "Every develop candidate with its penalty and its similarity to the original, sorted by similarity descending. The two rankings disagree where pitch content and penalty part ways." } ;

ARTICLE: "music.notation.similarity" "Similarity layer"
"Milne's expectation tensor as a comparison layer: Gaussian-smoothed pitch and interval densities, cosine similarity, Renyi-2 entropy, soft octave equivalence. Spelling and order are dropped here by design; the core model keeps them. See examples/similarity.md." ;

ABOUT: "music.notation.similarity"
