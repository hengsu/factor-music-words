USING: help.markup help.syntax kernel music.notation.forms
       sequences ;
IN: music.notation.forms

HELP: voice-total-beats
{ $values { "voice" "a voice-part" } { "beats" "total beats" } }
{ $description "Performed time of a voice in quarter-note beats: repeats expanded (each alternative plays the body once more), a D.C./D.S. jump expanded through the performance plan, tuplets scaled, and grace notes counting zero." } ;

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
{ $description "Strict transposition by an interval triple: every pitch, including chord heads and pitches inside tuplets and repeats, moves in spelling and ratio together, so a fifth above B is F sharp. Marks and durations are preserved, bar meter/clef attributes carry over unchanged (only the key tonic transposes), and the original voice is not mutated." } ;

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

HELP: event=
{ $values { "event1" "an event" } { "event2" "an event" }
    { "?" "structurally identical" } }
{ $description "Structural equality over the notation model: pitch step, semi, and exact ratio, durations, chord heads, tuplet scale and label, repeat body and alternatives, and every mark's kind, value, and placement in order. A differing mark or a comma-shifted ratio makes events unequal; bar attributes compare by key with deep-equal values. Sequence type does not matter, only the elements." } ;

HELP: bar=
{ $values { "bar1" "a bar" } { "bar2" "a bar" }
    { "?" "structurally identical" } }
{ $description "Structural equality of bars: events (see event=) and attributes must match recursively. This is the identity fold-repeats folds on." } ;

HELP: fold-repeats
{ $values { "voice" "a voice-part" } { "voice'" "the folded voice" } }
{ $description "Folds identical adjacent bar blocks into repeat-sections: a block of one or more bars repeated adjacently becomes a plain repeat, and body-plus-ending patterns with differing endings become volta repeats. A bar carrying attributes (a key/meter/clef change) never folds, not even with an identical bar, because folding it into a repeat body would drop the change; plain bars after a change bar fold among themselves. Folding is greedy by bars eliminated (ties: earliest start, highest count, longest block, plain over volta) and iterates to a fixpoint. Sounding is unchanged and the original voice is not mutated. A candidate whose body or volta ending is not internally span-balanced, or whose dynamic would close a hairpin opened before the block, is skipped rather than folded (other folds still apply), so a slur, hairpin, beam, pedal or ottava crossing the fold boundary prevents that fold; spans balanced inside the block, wholly outside it, or enclosing it without marks inside still fold. The volta check is conservative: a span from the body into each ending does not fold. Ties across the repeat boundary remain unchecked. A voice carrying a D.C./D.S. instruction does not fold at all, since folding written-out bars in the repeated section would change the jumped-back pass (where internal repeats are suppressed); inert signs without an instruction do not block folding." } ;

HELP: fold-repeats-score
{ $values { "score" "a score" } { "score'" "the folded score" } }
{ $description "Applies fold-repeats to every voice of every staff and staff group in a score." } ;

ARTICLE: "music.notation.forms" "Factor Music Words: notation-level forms"
"The " { $vocab-link "music.notation.forms" } " vocabulary lifts the fixed-form formatters of music.forms from phrases to notation: they operate on voice-part values and preserve spelling, marks, and bar structure, so results still engrave and sound through the two projections. Formatters carry the -notation suffix so both vocabularies can be imported together. Retrograde, augmentation, and inversion are absent by design: at notation level they need re-notation and stay sounding-level operations."
{ $subsections canon-notation canon-diatonic rondo-notation
    ternary-notation binary-notation variations-notation
    ostinato-notation steps-notation steps-diatonic-notation
    transpose-voice diatonic-transpose-voice delay-voice
    seq-voices voice-append voice-total-beats fold-repeats
    fold-repeats-score event= bar= } ;

ABOUT: "music.notation.forms"
