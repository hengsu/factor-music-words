USING: help.markup help.syntax kernel music.notation.from-events
       sequences ;
IN: music.notation.from-events

HELP: event-config
{ $class-description "Configuration for event-bars>voices: ticks-per-quarter, bar-ticks, pickup-ticks (the first bar's length), a spelling quotation ( midi bar-index -- letter alter ) with letter 0..6 for c..b, and a tonic pitch anchoring the tuning table (or f for the ambient context)." } ;

HELP: <event-config>
{ $values { "spelling" "a quotation ( midi bar-index -- letter alter )" }
    { "tonic" "a pitch, or f" } { "config" "an event-config" } }
{ $description "Builds a config with defaults of 384 ticks per quarter, 768-tick (2/4) bars and a 384-tick pickup bar. Adjust with the slot writers." } ;

HELP: sharp-spelling
{ $values { "midi" "a MIDI note number" } { "bar" "bar index" }
    { "letter" "0..6 for c..b" } { "alter" "-1, 0 or 1" } }
{ $description "Default spelling: sharps, except B flat. Pieces with flat key areas supply their own spelling quotation to <event-config>." } ;

HELP: event-bars>voices
{ $values { "bars" "bars of { start midi dur } tick events" }
    { "config" "an event-config" }
    { "voices" "a sequence of voice-parts for one staff" } }
{ $description "Converts sounding event data back into the notation model. Spelling comes from the config quotation and the ratio from the tuning table under the config tonic, so enharmonic spellings keep distinct just-intonation ratios. Events shorter than a 32nd note are grace-note realizations: they become grace notes before the next main onset and do not sound. A main end off the 32nd grid (time stolen by a grace realization) snaps up to the grid. Simultaneous equal-length events form chords; overlapping lines separate into voices by greedy lane assignment, later voices stemming down with spacer rests in their gaps. Notes crossing barlines or with non-standard lengths split into tied standard values; gaps become rests." } ;

ARTICLE: "music.notation.from-events" "Event bars to notation"
"The " { $vocab-link "music.notation.from-events" } " vocabulary is the reverse projection: bars of sounding tick events (rests as gaps) become notation voices. The direction is not unique, so spelling, voice assignment, tie splitting and ornament reading follow the explicit rules documented on " { $link event-bars>voices } ". The Turkish March full-score example (examples/turkish-march-full-notation.factor) converts all 128 bars per hand this way and verifies the sounding events against the source data."
{ $subsections <event-config> sharp-spelling event-bars>voices } ;

ABOUT: "music.notation.from-events"
