USING: help.markup help.syntax kernel music.notation
       music.notation.model sequences ;
IN: music.notation

HELP: cmn
{ $values { "quot" "an authoring quotation" }
    { "events" "normalized events" } }
{ $description "Collects comma-separated events from quot and normalizes: bare pitches become notes, and events without an explicit duration inherit the most recent one (initially a quarter), scoped through nested groups." } ;

HELP: cmn-raw
{ $values { "quot" "an authoring quotation" } { "seq" "raw items" } }
{ $description "Collects comma-separated items without normalization, for chord contents and tuplet bodies that an outer cmn or voice will normalize." } ;

HELP: normalize
{ $values { "events" "raw events" } { "events'" "normalized events" } }
{ $description "Duration inheritance and bare-pitch promotion over an event sequence." } ;

HELP: voice
{ $values { "quot" "an authoring quotation" }
    { "voice-part" "a voice of bars" } }
{ $description "Collects and normalizes like cmn, then folds barline markers into bars." } ;

HELP: chord
{ $values { "seq" "pitches or marked notes" }
    { "chord-event" "a chord sharing one duration" } }
{ $description "Builds a chord from collected pitches; marks such as tie stay on the individual note-head." } ;

HELP: triplet
{ $values { "seq" "events" } { "tuplet-group" "a 3/2 tuplet" } }
{ $description "Wraps events as a triplet: notated durations unchanged, real time scaled by 2/3." } ;

HELP: repeat-volta
{ $values { "body" "body quotation" } { "alt1" "first ending" }
    { "alt2" "second ending" } { "repeat-section" "a repeat" } }
{ $description "A repeat with two volta endings. Engraving emits the repeat sign; sounding expands body+ending twice." } ;

HELP: barline
{ $values { "barline-marker" "a marker" } }
{ $description "Marks a barline in the flat authoring stream; voice folds markers into bar containers. Duration inheritance does not reset here." } ;

HELP: fingering
{ $values { "event" "an event" } { "n" "finger number" }
    { "event'" "the marked event" } }
{ $description "Attaches a fingering mark." } ;

HELP: <score>
{ $values { "staves" "a sequence of staves" } { "score" "a score" } }
{ $description "A score with defaults: C major, triadic tuning, A4 = 440, 4/4. Adjust with the score slot writers >>tonic, >>mode, >>tuning-name, >>reference, >>time." } ;

ARTICLE: "music.notation" "Factor Music Words: notation authoring"
"The " { $vocab-link "music.notation" } " vocabulary is the CMN-style authoring DSL. Pitch words from " { $vocab-link "music.notation.pitches" } " return pitches; modifier words promote them to events; commas collect events in a quotation. Durations are w h q e s with dotted forms w. h. q. e. s.; r is a rest. Expression modifiers include tenuto, staccato, accent, marcato, fermata, tie, slur-start/slur-end, cresc-start, dim-start, grace, forced-accidental, cautionary-accidental, and dynamics pp, piano, mp, mf, forte, ff. Modifier order is free."
{ $subsections cmn cmn-raw normalize voice chord triplet repeat-volta barline fingering <score> } ;

ABOUT: "music.notation"
