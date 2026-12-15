USING: help.markup help.syntax kernel music.notation.parts
       sequences ;
IN: music.notation.parts

HELP: extract-part
{ $values { "score" "a score" } { "index" "part index (score-parts order)" }
    { "score'" "the standalone part score" } }
{ $description "Extracts one part -- a staff or a plain staff-group such as a piano grand staff, ensemble groups flattened into their parts -- into a standalone score. Header (title, composer, opus, paper), tonic/mode (the written key), tuning, reference, meter and pickup carry over; the part name (declared with named) becomes the subtitle, and rest compression is switched on so consecutive whole-bar rests print as counted multi-measure rests (R1*4) in LilyPond. A transposing part stays at written pitch with its transposition declared; sounding and MIDI apply the interval, so the part sounds at concert pitch like its voices did in the score. Score-wide declarations survive even when another part declared them: meter changes and jump signs (bar attributes), tempo marks and rehearsal marks merge into the part's first voice at their bars (a rehearsal mark on the same event index of its bar when that event can carry it, else the bar's first note/chord/rest; it breaks multi-measure rest compression there), and voices pad with whole-bar rests to the score's bar count so a final jump sign lands. Extracting a whole group keeps cross-staff voices and their staff-change markers; extracting a single staff drops the markers and engraves the whole voice on its origin staff. For cue notes from another part, see extract-part-with-cues." } ;

HELP: extract-part-with-cues
{ $values { "score" "a score" } { "index" "part index (score-parts order)" }
    { "cue-index" "part index of the cue part" }
    { "score'" "the standalone part score with cue notes" } }
{ $description "Extracts a part like extract-part, then fills its longer rests with cue notes from another part: a rest span of at least a quarter note in the part's first voice is replaced when the cue part's first voice tiles exactly that span (boundaries aligned, at least one note or chord, no repeat-section). Cue copies keep only tie and grace marks, gain the cue mark, and the first cue note of a run is labeled with the cue part's name; a tie reaching past the span is dropped. Cue notes occupy their written time but do not sound in the part: sounding and MIDI skip them, LilyPond prints them small, MusicXML marks them <cue/>, ABC prints them as ordinary notes (the distinction is lost). They print at the pitch the part's player reads for the cue line's concert pitch, transposed by the difference of the two parts' transpositions when those differ; a far clef may still need checking by hand. Shorter rests and spans the cue line crosses stay rests." } ;

HELP: extract-part/named-with-cues
{ $values { "score" "a score" } { "name" "part name" }
    { "cue-name" "cue part name" }
    { "score'" "the standalone part score with cue notes" } }
{ $description "The named form of extract-part-with-cues." } ;

HELP: extract-part/named
{ $values { "score" "a score" } { "name" "part name" }
    { "score'" "the standalone part score" } }
{ $description "Extracts a part by name: a part of that name wins; else an ensemble group of that name extracts as a whole section with its grouping kept; else a staff of that name inside a plain group is extracted alone, inheriting the group's transposition and name. No match, or several at the same level, throws." } ;

HELP: extract-staff-part
{ $values { "score" "a score" }
    { "staff-index" "flattened staff index" }
    { "score'" "the standalone part score" } }
{ $description "Extracts the flattened staff at staff-index (groups flattened in score order, as in score-staff-transpositions) as a standalone part, inheriting its group's transposition and name and dropping staff-change markers." } ;

HELP: extract-voice-part
{ $values { "score" "a score" }
    { "staff-index" "flattened staff index" }
    { "voice-index" "voice index within the staff" }
    { "name" "part name, or f" }
    { "score'" "the standalone part score" } }
{ $description "Extracts one voice of one staff as a part -- the hymn-style case, soprano out of a shared treble staff. The name (f keeps the staff or group name) becomes the subtitle and the staff name. The staff's key and clef changes merge in from its sibling voices, lyrics stay with the voice, and stems go neutral when the staff had several voices." } ;

HELP: score-parts
{ $values { "score" "a score" } { "items" "parts" } }
{ $description "The parts of a score: its staves and plain staff-groups in order, ensemble groups flattened into their parts. extract-part indexes this sequence." } ;

HELP: score-part-names
{ $values { "score" "a score" } { "names" "part names, f when unnamed" } }
{ $description "The part name of each part, f when unnamed." } ;

ARTICLE: "music.notation.parts" "Factor Music Words: part extraction"
"The " { $vocab-link "music.notation.parts" } " vocabulary extracts one part from a full score into a standalone score that engraves (written pitch, subtitle, compressed multi-measure rests) and sounds (concert pitch, merged tempo and jump plan) on its own."
{ $subsections extract-part extract-part-with-cues extract-part/named extract-part/named-with-cues extract-staff-part extract-voice-part score-parts score-part-names } ;

ABOUT: "music.notation.parts"
