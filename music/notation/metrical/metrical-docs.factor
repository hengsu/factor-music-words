USING: help.markup help.syntax kernel
       music.notation.metrical sequences ;
IN: music.notation.metrical

HELP: metrical-layer
{ $class-description "One inferred pulse layer: voice the score-voices index (-1 for the notated meter), period and phase in quarter-note beats, start and end of the arithmetic onset run it was inferred from." } ;

HELP: metrical-dissonance
{ $class-description "One Krebs finding: kind grouping (periods in a non-integer ratio) or displacement (equal periods, phases shifted); voices, periods and phases of the two layers; realign the exact beat where the periods coincide again." } ;

HELP: realign-period
{ $values { "period1" "beats" } { "period2" "beats" }
    { "beats" "least common multiple" } }
{ $description "Exact rational LCM of two periods: 1 and 3/2 realign at 3 beats, 3 and 4 at 12." } ;

HELP: displacement-index
{ $values { "phase" "beats" } { "index" "phase mod 1" } }
{ $description "Phase against the beat grid in [0,1): 0 on the beat, 1/2 the offbeat displacement of a dotted rhythm." } ;

HELP: metrical-layers
{ $values { "score" "a score" } { "layers" "metrical-layer tuples" } }
{ $description "Infer one pulse layer per voice from the longest arithmetic run of at least four onsets. Varied rhythms form no layer." } ;

HELP: metrical-dissonances
{ $values { "score" "a score" } { "findings" "metrical-dissonance tuples" } }
{ $description "Pairwise layer findings plus each layer of period at least two beats against the notated meter. Integer period ratios are consonant subdivision and are not reported. Inference is narrow by design: no perceived grouping is guessed from varied rhythm." } ;

HELP: metrical-summary
{ $values { "score" "a score" } { "summary" "Japanese summary" } }
{ $description "One-line Japanese summary of the findings, or none." } ;

ARTICLE: "music.notation.metrical" "Metrical dissonance"
"Grouping and displacement dissonance after Krebs (Open Music Theory v2), detected over inferred pulse layers. See examples/metrical-dissonance.md." ;

ABOUT: "music.notation.metrical"
