USING: help.markup help.syntax kernel
       music.notation.modulation sequences ;
IN: music.notation.modulation

HELP: modulation-path
{ $class-description "One priced reinterpretation road between keys: kind (one of modulation-kinds), label (the reading, Ger+6 = V7, I = IV, a common tone's degrees), from/to key-signatures, tuning table name, pivot (the held before-pitch) and pivot-index, tones (modulation-tone sequence), net-ratio (product of the tone quotients) with net-cents and its comma decomposition (comma-exponent, residual-cents), max-abs-cents (worst single tone), total-abs-cents (summed movement, the ranking figure), and anchor-scale (the factor joining the after side at the pivot). The net can cancel to near zero while the movement is large; read total-abs-cents for the price." } ;

HELP: modulation-tone
{ $class-description "One paired tone: before pitch resolved under the from tonic anchor, after pitch (respelt where the road respells) resolved under the to tonic anchor and scaled so the pivot tone holds its ratio, quotient after/before as an exact ratio, its cents, and the comma decomposition of the quotient." } ;

HELP: modulation-paths
{ $values { "from" "a key-signature" }
    { "to" "a key-signature" }
    { "tuning" "a tuning table name" }
    { "paths" "modulation-path tuples, cheapest first" } }
{ $description "Every enharmonic reinterpretation road this vocabulary knows between the keys, after Open Music Theory v2: pivot-chord (a triad spelled the same in both keys, natural minor plus harmonic V and vii diminished), common-tone (one pitch class diatonic in the new key, spelled the same in the old or respelt from a borrowed degree (flat-3, flat-6, flat-7, sharp-4), the Widmung A-flat to G-sharp road; the priced tones are the held common tone and the implied new tonic), german-sixth-dominant7 (Ger+6 read as V7 a semitone up), dominant7-german-sixth (V7 read as Ger+6 a semitone down) and diminished7 (vii diminished-7 read a minor third, tritone or major sixth away). Each tone's quotient after/before is exact, with the pivot tone held; paths rank by total movement, then worst tone. Spelling is part of the road: Ger+6 in C reaches D-flat, not C-sharp. Candidates outside the tuning table drop out. The same key has no roads. pivot-chord-modulations and common-tone-modulations list one kind; german-sixth-modulation, dominant7-modulation and diminished7-modulation return the single road or f; cheapest-modulation-path is the least-movement road or f." } ;

HELP: comma-decomposition
{ $values { "ratio" "an exact ratio" }
    { "exponent" "nearest syntonic-comma power" }
    { "residual" "leftover cents" } }
{ $description "A ratio as a power of the syntonic comma 81/80 plus a cents residual: 2048/2025 is one comma less 1.96 cents, 128/125 two commas less 1.95. modulation-total-comma-units expresses a path's total movement in comma units; modulation-compose-cost multiplies concatenated roads' net ratios (cents add), and an inverse road's tone quotients are the reciprocals of the forward road's." } ;

HELP: reinterpreted-pitches
{ $values { "path" "a modulation-path" }
    { "disposition" "one of modulation-dispositions" }
    { "pitches" "the after side, sounded" } }
{ $description "How the reinterpreted sonority sounds: hold keeps the before ratios under the after spelling (the deviation from the new table explicit in the pitches), comma moves each tone by the nearest syntonic-comma power (comma-up / comma-down), retune takes the after ideal exactly, anchored re-resolves the after spellings with the table re-anchored at the pivot tone (a dominant seventh then closes 4:5:6:7 in the septimal table), which usually leaves a residual against the tonic-anchored ideal and can worsen a road; in meantone it equals retune. modulation-report-of prices a disposition by per-tone residuals against the after ideal." } ;

HELP: modulate-via
{ $values { "skeleton" "an accompaniment skeleton" }
    { "path" "a modulation-path" }
    { "disposition" "one of modulation-dispositions" }
    { "beats" "length of each appended chord" }
    { "skeleton'" "skeleton with the road appended" }
    { "report" "a modulation-report" } }
{ $description "Append the reinterpreted sonority (under disposition) and the new tonic triad at the after ideal, joined at the pivot, to a skeleton. modulation-skeleton builds the three-chord demonstration (before, reinterpreted, new tonic) as a skeleton and modulation-score as a key-changing block-chord score carrying the tuning-name, each with the report of what the join still costs." } ;

HELP: modulation-summary
{ $values { "path" "a modulation-path" }
    { "string" "one Japanese line" } }
{ $description "The road, keys, table, total movement in cents and comma units, worst tone, net quotient with its comma decomposition, and every tone's movement. modulation-paths-summary renders the ranked roads one line each." } ;

ARTICLE: "music.notation.modulation"
"Factor Music Words: modulation cost in commas"
"The " { $vocab-link "music.notation.modulation" }
" vocabulary enumerates the enharmonic reinterpretation roads between two keys -- pivot chord, common tone, Ger+6 = V7 both ways, diminished seventh -- after Open Music Theory v2, and prices each road in exact quotients, cents and syntonic commas under a named tuning table, the pivot tone held. Equal temperament makes these roads free; just intonation charges for them, differently per table. Generation sounds the reinterpreted sonority under a disposition (hold, comma, retune, anchored) and appends it with the new tonic triad to a skeleton or a key-changing score. See examples/modulation.md."
{ $subsections modulation-paths comma-decomposition
    reinterpreted-pitches modulate-via
    modulation-summary } ;

ABOUT: "music.notation.modulation"
