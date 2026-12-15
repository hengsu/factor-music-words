USING: help.markup help.syntax kernel music.notation.analysis
       sequences ;
IN: music.notation.analysis

HELP: sonority
{ $class-description "One simultaneity: onset and duration in beats (the sounding projection's unit), and ratios, the distinct pitch-class ratios in [1,2) sorted ascending. Octave doublings collapse into one pitch class." } ;

HELP: tuning-analysis
{ $class-description "The per-table summary analyze-tuning returns. name is the tuning table name; sonorities the sliced sonority sequence; triads and sevenths count sonorities with exactly three and four pitch classes, exact-triads and exact-sevenths how many of those are exact; mean-deviation is the duration-weighted mean deviation in cents, max-deviation the largest pairwise deviation; worst holds up to five sonorities ordered by max deviation descending, ties by onset." } ;

HELP: score-retune
{ $values { "score" "a score" }
    { "name" "a tuning table name, as tuning-names lists" }
    { "score'" "a retuned deep copy" } }
{ $description "Re-resolves every pitch ratio in score from its spelling (step/semi) under the score tonic and the named tuning table: note and chord-head pitches, the score tonic, key-change marker tonics and bar key-signature tonics keep their spelling and take the table ratio, the tonic's own ratio being the preserved anchor. This is pure table resolution, so an explicit comma deviation (comma-up / comma-down) is dropped; the analysis measures the table, not the performer's adjustments. A transposing staff resolves under its written tonic (the concert tonic shifted back by the interval), so a written degree keeps its degree meaning at concert pitch under every table. Transposition intervals, marks, durations and structure are copied unchanged, the tuning-name slot is set to name, and the original score is neither mutated nor shared with the copy. An unknown name throws, as does a score without a tonic pitch." } ;

HELP: score-retune/anchored
{ $values { "score" "a score" }
    { "name" "a tuning table name, as tuning-names lists" }
    { "anchors" "an assoc of bar index to anchor pitch" }
    { "score'" "a retuned deep copy" } }
{ $description "score-retune with anchor segments: from each anchor bar (0-based, the pickup bar is 0) on, ratios resolve under the anchor pitch as tonic, its own ratio preserved, until the next entry; before the first entry the score tonic rules. This closes a dominant seventh on the dominant degree in the septimal table, where the home anchor leaves its seventh at the minor seventh: anchored at the dominant, the same spelling is the harmonic seventh 7/4 above the root and the chord is exactly 4:5:6:7. The score tonic slot keeps the home tonic. Anchor bar indices must be non-negative integers and values pitches; anything else throws." } ;

HELP: analyze-tuning/anchored
{ $values { "score" "a score" }
    { "name" "a tuning table name, as tuning-names lists" }
    { "anchors" "an assoc of bar index to anchor pitch" }
    { "analysis" "a tuning-analysis tuple" } }
{ $description "analyze-tuning over score-retune/anchored: measures the score under one table with the anchor moving at the given bars, for a modulation or a dominant-seventh passage that tonicizes another degree." } ;

HELP: score-sonorities
{ $values { "score" "a score" }
    { "seq" "a sequence of sonority tuples" } }
{ $description "Slices the sounding projection (repeats and D.C./D.S. jumps expanded, transposing staves at concert pitch, grace notes already excluded) at each onset where at least two pitch classes sound. A sonority's duration runs in beats to the next onset or end among the sounding events, whichever comes first. A pitch set that merely persists past an end, with no new onset, is not re-sliced, so sustained harmony after a voice drops out contributes only its first slice." } ;

HELP: sonority-deviations
{ $values { "sonority" "a sonority" }
    { "seq" "pairwise deviations in cents" } }
{ $description "For each unordered pair of pitch classes, the interval between them measured against the nearest just interval of {1, 16/15, 10/9, 9/8, 7/6, 6/5, 5/4, 4/3, 7/5, 3/2, 8/5, 5/3, 7/4, 9/5, 15/8}, absolute, in cents. The set is 5-limit plus the septimal 7/6, 7/5 and 7/4, so a harmonic seventh counts as just. A sonority of fewer than two pitch classes has no deviations." } ;

HELP: sonority-max-deviation
{ $values { "sonority" "a sonority" }
    { "cents" "the largest pairwise deviation" } }
{ $description "The largest of sonority-deviations, in cents; 0 when there are no pairs. One syntonic comma of misplacement shows up here as 21.506 cents." } ;

HELP: sonority-mean-deviation
{ $values { "sonority" "a sonority" }
    { "cents" "the mean pairwise deviation" } }
{ $description "The mean of sonority-deviations, in cents; 0 when there are no pairs." } ;

HELP: comma-units
{ $values { "cents" "a deviation in cents" }
    { "x" "the deviation in syntonic commas" } }
{ $description "Expresses cents in syntonic commas (81/80, 21.506 cents), the unit comma placement is argued in: a fifth-chain D-F-A triad's max deviation is one comma-unit." } ;

HELP: exact-triad?
{ $values { "sonority" "a sonority" } { "?" "a boolean" } }
{ $description "True when the sonority has exactly three pitch classes forming a just major {1, 5/4, 3/2} or minor {1, 6/5, 3/2} triad under some rotation, by exact rational equality after normalizing by the candidate root and octave-reducing. Inversions count; meantone's hair-off third does not." } ;

HELP: exact-septimal-seventh?
{ $values { "sonority" "a sonority" } { "?" "a boolean" } }
{ $description "True when the sonority has exactly four pitch classes forming the harmonic seventh chord {1, 5/4, 3/2, 7/4} (4:5:6:7) under some rotation, by exact rational equality." } ;

HELP: analyze-tuning
{ $values { "score" "a score" }
    { "name" "a tuning table name, as tuning-names lists" }
    { "analysis" "a tuning-analysis tuple" } }
{ $description "Retunes score to the named table (score-retune), slices its sonorities, and summarizes them as a tuning-analysis: exact-triad and exact-septimal-seventh counts among the three- and four-pitch-class sonorities, the duration-weighted mean deviation, the largest deviation anywhere, and the five most-deviant sonorities. Comparing tables for one score is comparing these tuples, one per name in tuning-names. The original score is not mutated." } ;

ARTICLE: "music.notation.analysis"
"Factor Music Words: comma / sonority analysis"
"The " { $vocab-link "music.notation.analysis" }
" vocabulary measures how just a spelled score's simultaneities come out under a tuning table. score-retune re-voices the same notation under another table by re-resolving every ratio from its spelling (explicit comma deviations are dropped, so the table itself is what is measured), score-sonorities slices the sounding projection at each onset, and the deviation words report each pair of pitch classes against the nearest just interval, in cents or syntonic commas. analyze-tuning bundles the exact-triad and septimal-seventh counts, the duration-weighted mean deviation and the worst sonorities for one table."
{ $subsections score-retune score-retune/anchored score-sonorities
    sonority-deviations sonority-max-deviation
    sonority-mean-deviation comma-units exact-triad?
    exact-septimal-seventh? analyze-tuning
    analyze-tuning/anchored } ;

ABOUT: "music.notation.analysis"
