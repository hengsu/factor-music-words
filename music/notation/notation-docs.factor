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

HELP: key-change
{ $values { "tonic" "tonic pitch (spelling only)" }
    { "mode" "mode name string" } { "marker" "a marker" } }
{ $description "Declares a new key signature from the bar it heads: a3 \"major\" key-change , at a bar boundary (start of the stream or right after barline; mid-bar is an error). voice folds it into that bar's attributes. Engraving and accidental display follow the new signature from that bar on; pitch ratios and the tonic/tuning context are untouched, since a key-signature change is a notation event, not a tonic shift. key-change-at sets the same on an already-built voice by bar index." } ;

HELP: barline
{ $values { "barline-marker" "a marker" } }
{ $description "Marks a barline in the flat authoring stream; voice folds markers into bar containers. Duration inheritance does not reset here." } ;

HELP: fingering
{ $values { "event" "an event" } { "n" "finger number" }
    { "event'" "the marked event" } }
{ $description "Attaches a fingering mark." } ;

HELP: spacer
{ $values { "rest-event" "an invisible rest" } }
{ $description "A spacer rest: occupies time, prints nothing (LilyPond s). Duration modifiers and inheritance apply as for r. Put one after end-of-bar grace notes to repay the time they stole, so the bar is full and sounding onsets do not drift; delayed canon voices use spacers so printed rests do not collide." } ;

HELP: piano-staff
{ $values { "staves" "a sequence of staves" }
    { "staff-group" "a grand-staff group" } }
{ $description "Groups staves into a piano grand staff, engraved as one unit with a brace. A score's staves sequence may mix staff and staff-group values; make-staff-group builds other group kinds." } ;

HELP: pickup
{ $values { "score" "a score" }
    { "duration" "pickup length, fraction of a whole note" }
    { "score'" "the score with an anacrusis" } }
{ $description "Declares a pickup (anacrusis): the first bar lasts duration instead of a full bar. Engraving emits \\partial in every staff, so bar numbering starts at the first full bar." } ;

HELP: ottava-start
{ $values { "event" "an event" } { "n" "ottava level: 1 = 8va, -1 = 8vb, 2 = 15ma" }
    { "event'" "the marked event" } }
{ $description "Starts an ottava span on this event. The model pitch stays the sounding pitch; engraving shifts the display (8va is written an octave lower). ottava-up and ottava-down are levels 1 and -1. A second ottava-start inside an open span changes the level; each start needs its own ottava-end." } ;

HELP: ottava-end
{ $values { "event" "an event" } { "event'" "the marked event" } }
{ $description "Ends an ottava span: this event is outside the span, engraved at pitch. Sounding is unaffected by ottava marks either way." } ;

HELP: <score>
{ $values { "staves" "a sequence of staves and staff-groups" } { "score" "a score" } }
{ $description "A score with defaults: C major, triadic tuning, A4 = 440, 4/4, no pickup. Adjust with the score slot writers >>tonic, >>mode, >>tuning-name, >>reference, >>time, >>partial, or declare a pickup with pickup." } ;

ARTICLE: "music.notation" "Factor Music Words: notation authoring"
"The " { $vocab-link "music.notation" } " vocabulary is the CMN-style authoring DSL. Pitch words from " { $vocab-link "music.notation.pitches" } " return pitches; modifier words promote them to events; commas collect events in a quotation. Durations are w h q e s with dotted forms w. h. q. e. s.; r is a rest and spacer an invisible rest. Expression modifiers include tenuto, staccato, accent, marcato, fermata, tie, slur-start/slur-end, cresc-start, dim-start, ottava-up/ottava-down/ottava-start/ottava-end, grace, forced-accidental, cautionary-accidental, and dynamics pp, piano, mp, mf, forte, ff. Modifier order is free."
{ $subsections cmn cmn-raw normalize voice chord triplet repeat-volta barline key-change fingering ottava-start ottava-end spacer piano-staff pickup <score> } ;

ABOUT: "music.notation"
