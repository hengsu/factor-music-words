USING: help.markup help.syntax kernel
       music.notation.orchestrate sequences ;
IN: music.notation.orchestrate

HELP: part-range
{ $class-description "Practical sounding range of a part in spelling coordinates (step C4=28, semi C4=0), not extremes and not written pitch for transposing instruments." } ;

HELP: instrument-names
{ $values { "names" "instrument names" } }
{ $description "The minimal range table: winds, brass, strings, and four voice types. Extend with instruments actually used." } ;

HELP: instrument-range
{ $values { "name" "instrument name" }
    { "range" "part-range" } }
{ $description "The practical sounding range; throws on an unknown instrument." } ;

HELP: pitch-in-range?
{ $values { "pitch" "pitch" } { "range" "part-range" }
    { "?" "boolean" } }
{ $description "Whether the pitch's sounding semi lies in the range. Tuning-table independent." } ;

HELP: dovetail-plan
{ $values { "voice" "voice-part" }
    { "parts" "instrument names" }
    { "plan" "part index or f per bar" } }
{ $description "Assign each bar to a part whose range covers it, preferring continuity so handovers happen only where the range forces them. f marks a bar no part covers." } ;

HELP: dovetail-voice
{ $values { "voice" "voice-part" }
    { "parts" "instrument names" }
    { "voices" "one voice-part per part" } }
{ $description "Realize the plan: the outgoing part also plays the handover bar (one bar of overlap), silent bars are whole-bar rests keeping bar attributes, unassigned bars rest everywhere." } ;

HELP: dovetail-summary
{ $values { "voice" "voice-part" }
    { "parts" "instrument names" }
    { "summary" "part names joined by arrows" } }
{ $description "The plan as part names per bar, an em dash where unassigned." } ;

HELP: distribute-chord
{ $values { "pitches" "chord pitches" }
    { "parts" "instrument names, low to high" }
    { "assignment" "pitch or f per part" } }
{ $description "Greedy distribution, lowest pitch first, each to the earliest free part whose range covers it." } ;

HELP: chord-complete?
{ $values { "pitches" "chord pitches" }
    { "assignment" "distribute-chord result" }
    { "?" "boolean" } }
{ $description "Whether every chord pitch (by spelling) is covered by the assignment: the section is self-complete." } ;

HELP: attack-sustain
{ $values { "voice" "voice-part" }
    { "attack" "first event of each bar" }
    { "sustain" "rest of each bar" } }
{ $description "Split a line into attack and sustain layers. Ties crossing the split are not rewritten." } ;

ARTICLE: "music.notation.orchestrate" "Orchestration"
"Dovetailing and part distribution (Open Music Theory v2): hand a line over between parts with an overlap bar, distribute a chord over a section with a completeness check, split attack and sustain layers. Ranges are practical sounding ranges from a minimal table. See examples/orchestrate.md." ;

ABOUT: "music.notation.orchestrate"
