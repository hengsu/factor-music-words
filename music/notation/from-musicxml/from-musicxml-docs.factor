USING: help.markup help.syntax kernel music.notation.from-musicxml
       music.notation.musicxml
       sequences ;
IN: music.notation.from-musicxml

HELP: musicxml>notation-score
{ $values { "string" "score-partwise MusicXML text" }
    { "score" "a notation-model score" } }
{ $description "Reads MusicXML into the notation model, preserving spelling (step/alter/octave, quarter-tones included), parts and staves (a multi-staff part becomes a staff-group, PianoStaff when named Piano or two staves; part-group boundaries become ensemble groups with group-name, group-symbol and group-barline read back, square as bracket, line/none/absent symbol as no delimiter, absent group-barline as connected, unclosed groups closing at the end and a group of fewer than two parts dissolving), voices via backup/forward, measures including an implicit pickup, key/time/clef attributes and mid-score changes, chords, rests including invisible spacer rests, ties, grace notes, cue notes (the cue element), tuplets from time-modification, repeat barlines and endings as repeat-section, dynamics, hairpins, articulations, ornaments (inverted-mordent reads as prall), arpeggiate, slurs, fermata, fingering and technical down-bow/up-bow, pizz./arco words as technique marks, text, pedal and ottava directions, rehearsal directions as rehearsal marks (a numeric label as an integer; an automatic mark exported as its letter returns explicit), accidental parentheses/cautionary attributes as the distinct parenthesized-accidental and cautionary-accidental marks, notehead elements as notehead marks (x, diamond, normal, diamond with technical/harmonic as harmonic; other notehead values ignored), tempo directions (metronome element, bare sound tempo as a quarter-note metronome mark, rit./accel./a tempo words, an empty-words direction closing a span and supplying its target), jump signs, lyric elements (number = verse, syllabic, text, extend; a syllable on any chord head moves to the chord event), and the header title/composer/opus. It is the inverse of " { $link >musicxml } " in music.notation.musicxml; the event-level importer in music.musicxml discards notation detail instead." }
{ $description "Just-intonation ratios are not in the file: they are re-derived from spelling under each part's own initial key signature's tonic (its written key; fifths plus mode element, major when absent or \"none\") with the triadic tuning table, anchored so the tonic spelling keeps its C-anchored ratio (A minor tonic A4 is 5/3). Mid-score key changes are notation events and do not move the tonic context. The score header records tuning-name \"triadic\" and reference 440." }
{ $description "Losses are tabulated in CORRESPONDENCE.md at the repository root (MusicXML in column), the single source for every projection: exact ratios and tuning choice above all, harmony/figured-bass/layout/glissando ignored (unknown elements never crash the import), beams as manual marks, directions attaching to the next event of their voice. Throws on a non-score-partwise document or one with no parts." } ;

HELP: musicxml-file>notation-score
{ $values { "path" "a MusicXML file path" }
    { "score" "a notation-model score" } }
{ $description "Reads a score-partwise MusicXML file with " { $link musicxml>notation-score } ": plain .musicxml/.xml text (UTF-8), or a compressed .mxl archive (zip; the score document is the rootfile named by META-INF/container.xml, stored or deflated entries), detected by the zip magic rather than the extension." } ;

ARTICLE: "music.notation.from-musicxml" "MusicXML to notation"
"The " { $vocab-link "music.notation.from-musicxml" } " vocabulary reads score-partwise MusicXML back into the notation model, closing the round-trip with the exporter in music.notation.musicxml: the full Turkish March score exports, re-imports, and matches sounding (RH 801, LH 623 events), spelling multisets and LilyPond output exactly (examples/musicxml-import-demo.factor). Spelling, voices, bars and marks are preserved; just-intonation ratios are re-derived under each part's initial key tonic with the triadic tuning table, since MusicXML carries spelling only. Losses: CORRESPONDENCE.md at the repository root, MusicXML in column."
{ $subsections musicxml>notation-score musicxml-file>notation-score } ;

ABOUT: "music.notation.from-musicxml"
