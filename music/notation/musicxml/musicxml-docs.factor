USING: help.markup help.syntax kernel music.notation.musicxml
       sequences ;
IN: music.notation.musicxml

HELP: >musicxml
{ $values { "score" "a score" }
    { "string" "score-partwise MusicXML 4.0 text" } }
{ $description "Renders a score as MusicXML for interchange with engraving software, the counterpart of the LilyPond projection. A staff group such as a piano grand staff becomes one part with several staves; an ungrouped staff becomes its own part. Voices are written measure by measure with backup between them, divisions are 1920 per quarter note, and key fifths derive from the score tonic and mode, and a bar key change emits an attributes/key element in that measure, resetting the accidental-display defaults to the new signature (forced and cautionary accidentals still print). Spelling drives pitch step, alter and octave, with accidental display computed from the key signature and bar memory; the exact just-intonation ratio is not representable and stays in the model. Spacer rests are invisible timed rests, grace notes carry no duration, ottava spans write the displayed pitch plus an octave-shift direction, and repeat-sections become repeat and ending barlines. Dynamics, hairpins, articulations, slurs, fingering, fermata, pedal and text marks become directions and notations. Repeat-sections should start at a bar boundary and align across the voices of a part." } ;

ARTICLE: "music.notation.musicxml" "Factor Music Words: MusicXML projection"
"The " { $vocab-link "music.notation.musicxml" } " vocabulary is the interchange projection of the notation model. It is the reverse direction of the " { $vocab-link "music.musicxml" } " input layer, and the two are verified against each other by round-trip tests and the musicxml-roundtrip demo. The importer does not expand repeats and skips grace notes, so those are the documented round-trip losses."
{ $subsections >musicxml } ;

ABOUT: "music.notation.musicxml"
