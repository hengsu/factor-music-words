USING: help.markup help.syntax kernel music.notation.midi
       sequences ;
IN: music.notation.midi

HELP: >vlq
{ $values { "n" "non-negative integer" }
    { "byte-array" "variable-length quantity bytes" } }
{ $description "Encodes a MIDI variable-length quantity: 7 bits per byte, most significant group first, high bit set on all but the last byte." } ;

HELP: cents>bend
{ $values { "cents" "deviation in cents" }
    { "bend" "14-bit pitch bend value, center 8192" } }
{ $description "Converts a cents deviation to a pitch bend value for a +-2 semitone bend range, clamped to 0..16383. Resolution is 400/16384, about 0.024 cents per step." } ;

HELP: ratio>note-bend
{ $values { "ratio" "frequency ratio from C4 = 1" }
    { "note" "nearest MIDI note number" }
    { "bend" "14-bit pitch bend value" } }
{ $description "Nearest note and bend for a ratio measured from an exact C4 (note 60, bend 8192): 5/4 gives E at -13.69 cents, 3/2 gives G at +1.96 cents, 7/4 gives Bb at -31.17 cents. Score export shifts this by the reference anchor." } ;

HELP: dynamic-velocity
{ $values { "kind" "dynamic mark kind, \"pp\" to \"ff\"" }
    { "velocity/f" "standing velocity, or f for other kinds" } }
{ $description "The performance layer's standing velocity per dynamic: pp 32, p 48, mp 64, mf 80, f 96, ff 112. The default velocity is mf, so an unmarked score exports byte-identically with performance on or off. sfz is not a standing dynamic and returns f." } ;

HELP: score>midi-bytes-with
{ $values { "score" "a score" } { "bpm" "quarter notes per minute" }
    { "performance?" "realize expression marks" }
    { "bytes" "Standard MIDI File bytes" } }
{ $description "score>midi-bytes with the performance layer switchable. With f, expression marks are ignored: fixed velocity 80 and notated timing, the plain export. With t, dynamics set each voice's standing velocity (see dynamic-velocity), cresc/dim hairpins interpolate velocity linearly in time to the next dynamic or one step (16) when ended by cresc-end/dim-end or left open, accent/marcato/sfz add 16/24/32 to a note's velocity (clamped to 1..127, sfz momentary), staccato halves the sounding duration without moving onsets, pizzicato does the same to every note until arco and switches the voice to MIDI program 45 (arco 48, con sordino 49 at 7/8 velocity until senza sordino; a voice with no technique mark stays on program 0, and channel allocation matches on program as well as bend), down-bow adds 8 velocity and up-bow subtracts 4, breath queues a 1/4-beat gap in its voice after the marked event, absorbed by following written rests or cue silence so only any unabsorbed remainder delays the next pitched event, a phrase slur arcs velocity by +8 at its midpoint (sine shaped, 0 at the ends), score-swing delays offbeat eighths by swing - 1/2 beats, fermata doubles its event's duration and inserts the extra time score-wide so later onsets in every voice shift and notes sounding through it are held, and pedal-start/pedal-end become sustain CC64 (127/0) merged from all voices onto every used channel, a pedal left open being released at its voice's end. Ornaments realize on the beat: with short = min(note/4, a sixteenth), prall is main-upper-main, mordent main-lower-main, turn upper-main-lower-main (short segments first, remainder on the final main), trill starts on the upper neighbor, alternates at a sixteenth rate (shorter notes divide into four) and ends lower-main, and arpeggio strums chord heads bottom-to-top 1/32 beat apart with every head ending with the chord; neighbors are diatonic, altered by the key signature in force, resolved through the tuning table under the score tonic with the main note's comma deviation carried over, chord-head ornaments realize per head, an ornament on a tie continuation is not rearticulated, staccato halves the whole realization and fermata stretches only its final segment. Tempo marks (metronome, ritardando/accelerando spans, a-tempo) are score-wide, declared in any one voice with identical declarations merged and conflicts at one onset an error; ritardando/accelerando interpolate quarter-note bpm linearly in written beats sampled at every whole beat inside the span plus the end (default target 3/4 resp. 4/3 of the start tempo), a-tempo restores the last metronome tempo, and the bpm argument is the initial/home tempo until a metronome mark; a fermata shifts later tempo points with the notes and pauses a ritardando curve it falls inside. With f, ornaments and tempo marks are ignored too. Marks on grace notes are ignored with the grace notes. Cue notes occupy their written time and do not sound." } ;

HELP: score>midi-bytes/options
{ $values { "score" "a score" } { "bpm" "quarter notes per minute" }
    { "options" "options assoc" }
    { "bytes" "Standard MIDI File bytes" } }
{ $description "score>midi-bytes with an options assoc: \"performance\" (default t) switches the performance layer, and \"humanize-seed\" (a non-negative integer) enables deterministic humanization -- per-note timing and velocity jitter hashed from seed, voice, onset and pitch, bounded by \"humanize-timing\" beats (default 1/64) and \"humanize-velocity\" (default 4). Same seed, same bytes; without a seed the export is byte-identical to score>midi-bytes-with." } ;

HELP: score>performance-events
{ $values { "score" "a score" }
    { "events" "array of { onset-beats beats frequency velocity program }" } }
{ $description "The performed notes as data, for audio rendering outside MIDI (the Markdown embedding synthesizes from these): performance layer applied, frequency the exact-ratio anchor frequency, program the string-technique MIDI program (0 when unmarked)." } ;

HELP: score>midi-bytes
{ $values { "score" "a score" } { "bpm" "quarter notes per minute" }
    { "bytes" "Standard MIDI File bytes" } }
{ $description "Writes a score as a format 1 Standard MIDI File at 960 ticks per quarter: a conductor track (tempo meta events from the tempo map, time and key signature meta events at the initial values and each bar meter/key change, deduplicated by onset with conflicting declarations an error and fermata shifts applied; clef changes and the score header have no MIDI representation and are ignored, RPN bend-range and program setup per used channel, sustain pedal events) plus one track per voice. Each note sounds at its exact just-intonation ratio via nearest note number plus pitch bend; simultaneous notes needing different bends take different channels from the pool excluding the drum channel, and a channel is reused after its notes end or shared while sounding only when the bend matches. A transposing staff sounds at concert pitch (written ratios multiplied by the interval ratio, ornament neighbors spelled in written space then shifted by the same interval); the conductor key meta event is the concert key when every staff shares one transposition, else the written key. The anchor is the score reference slot as the frequency of A4: freq = reference * ratio / ratio(A4) under the score tonic and tuning, so the tonic side is pinned, not C. Repeats expand, a D.C./D.S. jump expands through the score-wide performance plan in the note walk and in key/meter change positions alike (jump back once, Fine stops, To Coda jumps to the coda, internal repeats not re-taken on the jumped-back pass), grace notes are excluded, expression marks are realized by the performance layer (see score>midi-bytes-with), and tick times round to nearest (exact for triplets, quintuplets and 64ths at 960 ppq). Per-feature losses of every projection: CORRESPONDENCE.md at the repository root (MIDI / performance column)." } ;

HELP: >midi-bytes
{ $values { "score" "a score" }
    { "bytes" "Standard MIDI File bytes" } }
{ $description "score>midi-bytes at the default tempo, quarter = 112." } ;

HELP: write-midi-file-with
{ $values { "score" "a score" } { "bpm" "quarter notes per minute" }
    { "path" "file path" } }
{ $description "Writes score>midi-bytes to a file." } ;

HELP: write-midi-file
{ $values { "score" "a score" } { "path" "file path" } }
{ $description "Writes >midi-bytes to a file at the default tempo." } ;

ARTICLE: "music.notation.midi" "Factor Music Words: MIDI export"
"The " { $vocab-link "music.notation.midi" } " vocabulary is the sounding projection made audible: a score becomes a Standard MIDI File whose pitch bends realize the exact just-intonation ratios, where MusicXML can carry only the spelling."
{ $subsections >midi-bytes score>midi-bytes
  score>midi-bytes-with score>midi-bytes/options
  score>performance-events dynamic-velocity write-midi-file
  write-midi-file-with ratio>note-bend cents>bend >vlq } ;

ABOUT: "music.notation.midi"
