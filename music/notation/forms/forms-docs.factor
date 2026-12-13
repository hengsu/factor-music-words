USING: help.markup help.syntax kernel music.notation.forms
       sequences ;
IN: music.notation.forms

HELP: voice-total-beats
{ $values { "voice" "a voice-part" } { "beats" "total beats" } }
{ $description "Real time of a voice in quarter-note beats, with repeats expanded (each alternative plays the body once more), tuplets scaled, and grace notes counting zero." } ;

HELP: voice-append
{ $values { "v1" "a voice-part" } { "v2" "a voice-part" }
    { "voice" "the concatenated voice" } }
{ $description "Concatenates the bar sequences of two voices. The stem direction of the first voice wins." } ;

HELP: seq-voices
{ $values { "voices" "a sequence of voice-parts" }
    { "voice" "the concatenated voice" } }
{ $description "Concatenates a sequence of voices bar by bar; the empty sequence gives an empty voice." } ;

HELP: transpose-voice
{ $values { "voice" "a voice-part" } { "interval" "an interval triple" }
    { "voice'" "the transposed voice" } }
{ $description "Strict transposition by an interval triple: every pitch, including chord heads and pitches inside tuplets and repeats, moves in spelling and ratio together, so a fifth above B is F sharp. Marks and durations are preserved and the original voice is not mutated." } ;

HELP: diatonic-transpose-voice
{ $values { "voice" "a voice-part" } { "dstep" "diatonic steps" }
    { "voice'" "the transposed voice" } }
{ $description "Tonal transposition: each pitch shifts by dstep diatonic steps, keeping its alter, and its ratio is re-resolved from the tuning table in the current tonic/tuning context, so four steps above B in C is F natural, staying in key. A pitch's deviation from the table is preserved, as with sharp and flat, so an explicit comma-up survives the shift rather than being normalised away." } ;

HELP: delay-voice
{ $values { "voice" "a voice-part" } { "beats" "delay in beats" }
    { "voice'" "the delayed voice" } }
{ $description "Prepends spacer rests totalling beats (quarter-note beats, a multiple of 1/16) as their own leading bars, decomposed into standard values; spacers print nothing, so delayed voices' rests do not collide. The theme's bars are untouched, so canon entry offsets show as barlines. A zero delay returns the voice unchanged." } ;

HELP: canon-notation
{ $values { "theme" "a voice-part" } { "delay" "entry delay in beats" }
    { "interval" "an interval triple" } { "n" "number of voices" }
    { "voices" "a sequence of voice-parts" } }
{ $description "Strict canon at notation level: voice k is the theme transposed by the interval composed k times and delayed by k times the delay. The identity interval gives a round." } ;

HELP: canon-diatonic
{ $values { "theme" "a voice-part" } { "delay" "entry delay in beats" }
    { "dstep" "diatonic steps per entry" } { "n" "number of voices" }
    { "voices" "a sequence of voice-parts" } }
{ $description "Tonal canon: voice k is the theme shifted by k times dstep diatonic steps with ratios re-resolved in the tuning context, delayed by k times the delay." } ;

HELP: rondo-notation
{ $values { "refrain" "a voice-part" }
    { "episodes" "a sequence of voice-parts" }
    { "voice" "the rondo" } }
{ $description "Refrain, then each episode followed by the refrain: two episodes give ABACA, three give ABACABA." } ;

HELP: ternary-notation
{ $values { "a" "a voice-part" } { "b" "a voice-part" }
    { "voice" "ABA" } }
{ $description "Ternary form: statement, contrast, return." } ;

HELP: binary-notation
{ $values { "a" "a voice-part" } { "b" "a voice-part" }
    { "voice" "AABB" } }
{ $description "Binary form: two sections, each repeated." } ;

HELP: variations-notation
{ $values { "theme" "a voice-part" }
    { "quots" "quotations ( voice -- voice' )" }
    { "voice" "theme and variations" } }
{ $description "The theme, then the theme transformed by each quotation in turn; quotations typically close over transpose-voice or diatonic-transpose-voice." } ;

HELP: ostinato-notation
{ $values { "bass" "a voice-part" } { "melody" "a voice-part" }
    { "voices" "{ bass' melody }" } }
{ $description "The bass repeated enough times to cover the melody's total beats (repeats expanded, tuplets scaled), returned as two voices. The last repetition may overhang if the lengths do not divide evenly." } ;

HELP: steps-notation
{ $values { "voice" "a voice-part" } { "interval" "an interval triple" }
    { "n" "repetitions" } { "voice'" "the sequence" } }
{ $description "A melodic sequence: the voice repeated n times, the k-th repetition strict-transposed by the interval composed k times." } ;

HELP: steps-diatonic-notation
{ $values { "voice" "a voice-part" } { "dstep" "diatonic steps" }
    { "n" "repetitions" } { "voice'" "the sequence" } }
{ $description "A tonal sequence: the voice repeated n times, the k-th repetition shifted by k times dstep diatonic steps." } ;

ARTICLE: "music.notation.forms" "Factor Music Words: notation-level forms"
"The " { $vocab-link "music.notation.forms" } " vocabulary lifts the fixed-form formatters of music.forms from phrases to notation: they operate on voice-part values and preserve spelling, marks, and bar structure, so results still engrave and sound through the two projections. Formatters carry the -notation suffix so both vocabularies can be imported together. Retrograde, augmentation, and inversion are absent by design: at notation level they need re-notation and stay sounding-level operations."
{ $subsections canon-notation canon-diatonic rondo-notation
    ternary-notation binary-notation variations-notation
    ostinato-notation steps-notation steps-diatonic-notation
    transpose-voice diatonic-transpose-voice delay-voice
    seq-voices voice-append voice-total-beats } ;

ABOUT: "music.notation.forms"
