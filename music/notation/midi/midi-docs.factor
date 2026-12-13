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

HELP: score>midi-bytes
{ $values { "score" "a score" } { "bpm" "quarter notes per minute" }
    { "bytes" "Standard MIDI File bytes" } }
{ $description "Writes a score as a format 1 Standard MIDI File at 960 ticks per quarter: a conductor track (tempo, time signature, key signature meta events at the initial key and each bar key change, RPN bend-range and program setup per used channel) plus one track per voice. Each note sounds at its exact just-intonation ratio via nearest note number plus pitch bend; simultaneous notes needing different bends take different channels from the pool excluding the drum channel, and a channel is reused after its notes end or shared while sounding only when the bend matches. The anchor is the score reference slot as the frequency of A4: freq = reference * ratio / ratio(A4) under the score tonic and tuning, so the tonic side is pinned, not C. Repeats expand, grace notes are excluded, dynamics are ignored (fixed velocity 80), and tick times round to nearest (exact for triplets, quintuplets and 64ths at 960 ppq)." } ;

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
{ $subsections >midi-bytes score>midi-bytes write-midi-file
  write-midi-file-with ratio>note-bend cents>bend >vlq } ;

ABOUT: "music.notation.midi"
