USING: help.markup help.syntax kernel music.notation.abc
       sequences ;
IN: music.notation.abc

HELP: >abc
{ $values { "score" "a score" } { "string" "ABC notation text" } }
{ $description "Renders a score as ABC text, the reverse direction of the music.abc importer and verified against it by round-trip tests. The header (X/T/C/M/L/V/K) comes from the score: title and composer only when set, L: fixed at 1/8 (quarter = length 2, eighth = 1, sixteenth = /2), every voice of every staff one V: voice in staff order declared with its staff clef, K: from the tonic and mode. Accidentals follow the key signature plus bar-local memory per exact step, reset at barlines; forced accidentals always print and cautionary ones print in parentheses. Chords, tuplets (nested tuplets flattened to runs of equal combined scale), rests (spacer = x), ties (a tie on some chord heads is written inside the chord), grace notes ({..}, {/..} for an acciaccatura), volta and plain repeats, mid-score key/meter/clef changes ([K:..], [M:..], [V:n clef=..], emitted in every voice they govern), jump signs (!segno!/!coda! and quoted annotations), dynamics, articulations, slurs, text and fingering all render. Documented losses: ABC has no just-intonation ratio, tuning, reference pitch, opus, paper, pickup declaration, stem direction or staff grouping (voices flatten to V:1..n); a quarter-tone alter throws rather than rounding; a plain repeat played other than twice, a volta with other than two endings or an empty ending, and a nested repeat are written out textually with sounding events preserved; pedal, ottava and beam marks are dropped. The music.abc importer additionally skips grace notes, decorations, annotations and jump signs, ignores meter and clef changes, does not read ties inside chords, and reads a cautionary accidental's following length as unit length, so those do not survive a round trip through it; pitches, durations, bars and repeat expansion do." } ;

ARTICLE: "music.notation.abc" "Factor Music Words: ABC projection"
"The " { $vocab-link "music.notation.abc" } " vocabulary is the ABC-text projection of the notation model, counterpart of the music.abc input layer. The two are verified against each other by round-trip tests and the abc-roundtrip demo (Turkish March first phrase, 46 + 46 events); the losses are the ones ABC itself cannot carry (exact ratios above all) plus the importer's documented skips."
{ $subsections >abc } ;

ABOUT: "music.notation.abc"
