USING: help.markup help.syntax kernel music.notation.from-musicxml
       music.notation.musicxml
       sequences ;
IN: music.notation.from-musicxml

HELP: musicxml>notation-score
{ $values { "string" "score-partwise MusicXML text" }
    { "score" "a notation-model score" } }
{ $description "Reads MusicXML into the notation model, preserving spelling (step/alter/octave, quarter-tones included), parts and staves (a multi-staff part becomes a staff-group, PianoStaff when named Piano or two staves), voices via backup/forward, measures including an implicit pickup, key/time/clef attributes and mid-score changes, chords, rests including invisible spacer rests, ties, grace notes, tuplets from time-modification, repeat barlines and endings as repeat-section, dynamics, hairpins, articulations, ornaments (inverted-mordent reads as prall), arpeggiate, slurs, fermata, fingering, text, pedal and ottava directions, tempo directions (metronome element, bare sound tempo as a quarter-note metronome mark, rit./accel./a tempo words, an empty-words direction closing a span and supplying its target), jump signs, and the header title/composer/opus. It is the inverse of " { $link >musicxml } " in music.notation.musicxml; the event-level importer in music.musicxml discards notation detail instead." }
{ $description "Just-intonation ratios are not in the file: they are re-derived from spelling under the initial key signature's tonic (fifths plus mode element, major when absent or \"none\") with the triadic tuning table, anchored so the tonic spelling keeps its C-anchored ratio (A minor tonic A4 is 5/3). Mid-score key changes are notation events and do not move the tonic context. The score header records tuning-name \"triadic\" and reference 440." }
{ $description "Losses: exact ratios, tuning choice, reference pitch, paper block and staff-group kind beyond PianoStaff/StaffGroup; lyrics, harmony, figured bass, print/layout, credit layout, metronome, glissando and transposition are ignored, as are unknown elements (they never crash the import). Beams import as manual beam marks. A direction attaches to the next event of its voice (offset ignored); words matching a jump instruction read as that instruction. Repeat barlines are part-wide, so every voice of the part gains the repeat-section. Nested tuplets arrive as one combined time-modification and become one group. A forced accidental that would print anyway is indistinguishable from a normal one. An event-level chord tie comes back as per-head ties. Unpitched notes pass time but enter no event. A mid-measure clef attributes element becomes a clef-change marker in the voice stream it appeared in, and a voice number continuing non-overlapping on another staff of the part becomes one cross-staff voice with staff-change markers (an overlapping same-number voice on another staff stays a separate voice). Throws on a non-score-partwise document or one with no parts." } ;

HELP: musicxml-file>notation-score
{ $values { "path" "a MusicXML file path" }
    { "score" "a notation-model score" } }
{ $description "Reads a score-partwise MusicXML file (UTF-8) with " { $link musicxml>notation-score } "." } ;

ARTICLE: "music.notation.from-musicxml" "MusicXML to notation"
"The " { $vocab-link "music.notation.from-musicxml" } " vocabulary reads score-partwise MusicXML back into the notation model, closing the round-trip with the exporter in music.notation.musicxml: the full Turkish March score exports, re-imports, and matches sounding (RH 801, LH 623 events), spelling multisets and LilyPond output exactly (examples/musicxml-import-demo.factor). Spelling, voices, bars and marks are preserved; just-intonation ratios are re-derived under the initial key's tonic with the triadic tuning table, since MusicXML carries spelling only. See " { $link musicxml>notation-score } " for the loss list."
{ $subsections musicxml>notation-score musicxml-file>notation-score } ;

ABOUT: "music.notation.from-musicxml"
