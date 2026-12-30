USING: help.markup help.syntax kernel
       music.notation.from-kern sequences ;
IN: music.notation.from-kern

HELP: kern>notation-score/report
{ $values { "string" "**kern score text" }
    { "score" "a notation-model score" }
    { "report" "an assoc of import counts" } }
{ $description "Reads a Humdrum **kern score (with optional **dynam spines) into the notation model: spelling with letter-repetition octaves, sharps/flats/naturals including doubles and forced accidentals, reciprocal and %-fraction durations, chords, rests (yy invisible rests as spacers), grace notes (a grace chord splits into successive grace notes), ties, beams, slurs, phrases, articulations and ornaments with a model mark, spine splits and merges as voices (a multi-staff score becomes one PianoStaff group, staff 1 on top), pickup and dashed barlines (merged), key signature and designation, meter, clef, tempo (*MM), ottava spans, and **dynam dynamics and hairpins (parentheses are continuations; a dynamic closes an open hairpin). Non-standard durations group into tuplet-groups (1/24 as triplet sixteenths, 9/40 as a dotted-quarter quintuplet); non-standard dyadic rests split into standard rests." }
{ $description "Kern carries spelling, not ratios: ratios are re-derived with the triadic table anchored at the key designation's tonic (C when absent or empty), the from-musicxml convention. Retune with score-retune for equal, septimal or another table." }
{ $description "The report counts what was carried and what was not: note-heads, rests, chord-events, grace-notes, bars, staves, voices, dynamics, hairpin starts/ends/continuations, and the losses -- tremolo spans (their notes are written out and sound), stem directions, partial beams, hidden signifiers, rest positions, generic ornaments/articulations, unknown interpretations and spine types, reference records other than COM/OTL/OPS, stray span ends, ties whose pitch is absent from the next slot (cross-voice ties; tie ends absorbed into the tie mark are counted separately), and padding spacers. Pedal and tempo words are not invented." } ;

HELP: kern>notation-score
{ $values { "string" "**kern score text" }
    { "score" "a notation-model score" } }
{ $description "kern>notation-score/report without the report." } ;

HELP: kern-file>notation-score/report
{ $values { "path" "a .krn file path" }
    { "score" "a notation-model score" }
    { "report" "an assoc of import counts" } }
{ $description "Reads a .krn file (UTF-8) with " { $link kern>notation-score/report } "." } ;

HELP: kern-file>notation-score
{ $values { "path" "a .krn file path" }
    { "score" "a notation-model score" } }
{ $description "kern-file>notation-score/report without the report." } ;

ARTICLE: "music.notation.from-kern" "Humdrum kern to notation"
"The " { $vocab-link "music.notation.from-kern" } " vocabulary reads **kern/**dynam scores into the notation model, so corpus encodings (for example the Mysterium Scriabin corpus) can be validated, retuned to another tuning table, engraved through LilyPond and performed through the MIDI layer. Spelling, voices, bars and marks are preserved; ratios are re-derived under the key tonic with the triadic table, since kern carries spelling only. Everything not carried is counted in the import report."
{ $subsections kern>notation-score/report kern>notation-score
  kern-file>notation-score/report kern-file>notation-score } ;

ABOUT: "music.notation.from-kern"
