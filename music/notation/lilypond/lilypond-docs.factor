USING: help.markup help.syntax kernel music.notation.lilypond
       music.notation.model sequences ;
IN: music.notation.lilypond

HELP: >lilypond
{ $values { "x" "score, staff-group, staff, voice, bar, event, or events" }
    { "string" "LilyPond text" } }
{ $description "Renders the notation model as LilyPond text with absolute Dutch pitch names. Accidental display is LilyPond's job via \\key; forced and cautionary marks emit ! and ?. Staff groups emit \\new PianoStaff << ... >>, a score pickup emits \\partial in every staff, and spacer rests emit s, and ottava marks emit \\ottava #n before the start event and \\ottava #0 before the end event (which is outside the span), notes entered at sounding pitch. A bar key change emits \\key at that bar, once per staff (the earliest voice reaching the bar emits it, other voices stay silent; conflicting signatures in one staff are an error), and a change repeating the signature in force is suppressed. A repeat-section whose alternatives are all empty renders as a plain \\repeat volta k with k the number of alternatives; non-empty alternatives render \\alternative. Exact ratios stay in the model and the sounding projection." } ;

HELP: pitch>lilypond
{ $values { "pitch" "a pitch" } { "string" "absolute LilyPond name" } }
{ $description "Absolute Dutch pitch name with octave marks: fis', ees', bes, cisis', geses'." } ;

ARTICLE: "music.notation.lilypond" "Factor Music Words: LilyPond projection"
"The " { $vocab-link "music.notation.lilypond" } " vocabulary is the engraving projection of the notation model. Output is text, so it diffs and string-compares in tests; compiling it needs a LilyPond installation, which this project does not bundle."
{ $subsections >lilypond pitch>lilypond } ;

ABOUT: "music.notation.lilypond"
