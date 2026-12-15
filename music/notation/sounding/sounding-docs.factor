USING: help.markup help.syntax kernel music.notation.sounding
       sequences ;
IN: music.notation.sounding

HELP: >sounding
{ $values { "x" "score, staff-group, staff, voice, bar, or events" }
    { "sounding" "events { onset-beats ratio beats }" } }
{ $description "Projects notation to sounding events with exact rational onsets and beats. Ties merge per chord head, tuplets scale real time, grace notes are excluded, cue notes advance the clock without sounding, repeats expand with alternatives, a D.C./D.S. instruction expands through the performance plan (jump back once, stop at Fine or jump to the coda at To Coda, internal repeats not re-taken on the jumped-back pass, coda repeats taken, signs declared in any voice governing every voice), rests and spacer rests advance the clock (a spacer after end-of-bar grace notes repays their stolen time, so onsets do not drift), and voices merge sorted by onset. A transposing staff sounds at concert pitch (written ratios multiplied by the interval ratio, group declarations inherited); a bare voice, bar or event sequence has no staff and sounds as written. Dynamics and articulations belong to the MIDI performance layer and are ignored here. Per-feature losses of every projection: CORRESPONDENCE.md at the repository root." } ;

HELP: >phrase
{ $values { "x" "score, staff, voice, bar, or events" }
    { "phrase" "notes { ratio beats }" } }
{ $description "Drops onsets for single-line music, giving the phrase model of the core music vocabulary. Rests are not represented; use >sounding when they matter." } ;

ARTICLE: "music.notation.sounding" "Factor Music Words: sounding projection"
"The " { $vocab-link "music.notation.sounding" } " vocabulary is the sounding projection of the notation model, the deterministic direction of the notation/sounding pair."
{ $subsections >sounding >phrase } ;

ABOUT: "music.notation.sounding"
