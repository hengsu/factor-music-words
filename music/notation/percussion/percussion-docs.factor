USING: help.markup help.syntax ;
IN: music.notation.percussion

HELP: percussion
{ $values { "name" "an instrument name string" }
          { "head" "a percussion-head" } }
{ $description "A percussion head for the named instrument of the model's percussion-instruments table (drum kit and orchestral percussion in one table). The per-instrument words (kick, bd, snare, sd, hihat-closed, hh, triangle, tamtam, ...) are this word with the name fixed. Duration and expression modifiers promote the head to a one-head chord-event; simultaneous hits collect with chord. Emit writes the full instrument name." } ;

HELP: staff-position
{ $values { "head" "a percussion-head" }
          { "step" "a staff step, C4 = 28" }
          { "head'" "the head with that printed position" } }
{ $description "Overrides the staff step a percussion head prints on; without it the instrument table's default position is used." } ;

ARTICLE: "music.notation.percussion" "Percussion authoring"
"Unpitched percussion heads: one word per instrument, full name and LilyPond-style short name, over the model's instrument table (default staff position and notehead, General MIDI key or none). Pitched percussion (timpani) is an ordinary pitch carrying the timpani mark."
{ $subsections percussion staff-position } ;

ABOUT: "music.notation.percussion"
