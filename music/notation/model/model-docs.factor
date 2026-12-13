USING: help.markup help.syntax kernel math music.notation.model
       sequences ;
IN: music.notation.model

HELP: pitch
{ $class-description "A pitch triple { step, semi, ratio }: diatonic index (C4 = 28), chromatic position relative to C4 = 0, and exact just-intonation ratio relative to C4 = 1. Spelling drives engraving, ratio drives sounding." } ;

HELP: interval
{ $class-description "An interval triple { dstep, dsemi, ratio }, the difference of two pitches. Pitches form an affine space over the interval group." } ;

HELP: transpose
{ $values { "p" "a pitch" } { "iv" "an interval" }
    { "pitch'" "the transposed pitch" } }
{ $description "Transposes a pitch by an interval, componentwise: steps and semis add, ratios multiply. B4 up a fifth is F#5; the alter is derived, never stored." } ;

HELP: compose
{ $values { "iv1" "an interval" } { "iv2" "an interval" }
    { "interval'" "the composed interval" } }
{ $description "Composes two intervals. A major third plus a minor third is a fifth, ratios included." } ;

HELP: pitch-interval
{ $values { "p1" "a pitch" } { "p2" "a pitch" }
    { "interval" "p1 minus p2 as an interval" } }
{ $description "The interval from p2 to p1. Enharmonic spellings differ by a comma in just intonation, so this is not the identity for F# to Gb." } ;

HELP: pitch-alter
{ $values { "pitch" "a pitch" } { "alter" "semitones from the natural" } }
{ $description "Derives the accidental: semi minus the natural chromatic position of the step. Sharp is 1, flat is -1." } ;

HELP: pitch-cents-deviation
{ $values { "p" "a pitch" } { "cents" "deviation from 12-TET spelling" } }
{ $description "How far the exact ratio sits from the equal-tempered pitch the spelling names, in cents. Beyond about 50 cents suggests a spelling/ratio mismatch." } ;

HELP: spans-valid?
{ $values { "events" "a sequence of events" } { "?" "a boolean" } }
{ $description "Checks span marks (slur, hairpin, beam, pedal, ottava) balance by per-kind open counts; slurs and hairpins normally cross, so a single stack would reject correct music. A dynamic mark closes an open hairpin." } ;

HELP: bar-total
{ $values { "bar" "a bar" } { "duration" "real time in whole-note units" } }
{ $description "Total real duration of a bar: tuplet scaling applied, grace notes excluded. Compare against the time signature to validate." } ;

HELP: key-signature
{ $class-description "A key signature: tonic spelling (a pitch, letter and alter only) plus mode name. The score carries the initial one; a mid-score change sits in the attributes of the bar where it takes effect under the \"key\" key (bar-key reads it, bar-with-key sets it). key-fifths derives the sharps/flats count. It does not move the tonic or re-resolve ratios." } ;

HELP: bar-key
{ $values { "bar" "a bar" } { "key/f" "key change at this bar, or f" } }
{ $description "The key-signature change taking effect at this bar, or f." } ;

HELP: staff-group
{ $class-description "A bundle of staves engraving as one unit, e.g. kind PianoStaff for a grand staff. A score's staves sequence may mix staff and staff-group values; its partial slot holds the pickup duration or f." } ;

HELP: spacer-event?
{ $values { "event" "an event" } { "?" "a boolean" } }
{ $description "True for a spacer rest: occupies time, prints nothing. It closes bars that grace notes stole time from and stands in for colliding rests in delayed voices." } ;

HELP: voice-events
{ $values { "voice" "a voice-part" } { "events" "flat event sequence" } }
{ $description "All events of a voice with bars concatenated." } ;

ARTICLE: "music.notation.model" "Factor Music Words: notation model"
"The " { $vocab-link "music.notation.model" } " vocabulary is the canonical score model for the notation DSL: score, staff, staff-group, voice-part, bar, events (note-event, chord-event, rest-event, tuplet-group, repeat-section), note-head, mark, pitch, and interval. Authoring quotations execute into these tuples; " { $vocab-link "music.notation.lilypond" } " and " { $vocab-link "music.notation.sounding" } " are projections out of them. Nothing here knows about a rendering target."
{ $subsections pitch interval transpose compose pitch-interval pitch-alter pitch-cents-deviation spans-valid? bar-total key-signature bar-key staff-group spacer-event? voice-events } ;

ABOUT: "music.notation.model"
