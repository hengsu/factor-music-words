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
{ $description "Strict transposition by an interval triple: every pitch, including chord heads and pitches inside tuplets and repeats, moves in spelling and ratio together, so a fifth above B is F sharp. Marks and durations are preserved, bar meter/clef attributes carry over unchanged (only the key tonic transposes), and the original voice is not mutated. On a transposing staff this moves the written pitch and written key; the staff transposition interval is unchanged when the voice goes back into its staff, so concert pitch moves by the same interval. Score wrappers clone staves and groups, preserving their transpositions." } ;

HELP: diatonic-transpose-voice
{ $values { "voice" "a voice-part" } { "dstep" "diatonic steps" }
    { "voice'" "the transposed voice" } }
{ $description "Tonal transposition: each pitch shifts by dstep diatonic steps, keeping its alter, and its ratio is re-resolved from the tuning table in the current tonic/tuning context, so four steps above B in C is F natural, staying in key. A pitch's deviation from the table is preserved, as with sharp and flat, so an explicit comma-up survives the shift rather than being normalised away." } ;

HELP: transpose-events
{ $values { "events" "a flat event/marker sequence" }
    { "interval" "an interval triple" }
    { "events'" "the transposed sequence" } }
{ $description "Strict transposition of a flat event sequence -- the stream comma collection produces, barline and context-change markers included -- by an interval triple. Every pitch moves in spelling and ratio together, chord heads and pitches inside tuplets and repeats included, and a key-change marker's tonic transposes with it; rests and other markers carry over unchanged, and nothing is mutated. Factored emitted programs (music.notation.emit) call this to share one phrase definition across strictly transposed variants of a pattern." } ;

HELP: diatonic-transpose-events
{ $values { "events" "a flat event/marker sequence" }
    { "dstep" "diatonic steps" }
    { "events'" "the transposed sequence" } }
{ $description "Tonal transposition of a flat event sequence: each pitch shifts by dstep diatonic steps keeping its alter, ratios re-resolved from the tuning table in the current tonic/tuning context with comma deviation preserved, exactly as diatonic-transpose-voice. A key-change marker's tonic shifts the same way; rests and other markers carry over unchanged. Factored emitted programs (music.notation.emit) call this to share one phrase definition across diatonically transposed variants -- the usual shape of imitative counterpoint, where the motive returns at another scale degree with the same alters." } ;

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

HELP: decompose-duration
{ $values { "duration" "a whole-note fraction" }
    { "durations" "writable note values" } }
{ $description "Writes a duration as writable note values (base 1 to 1/64 with up to two dots, the LilyPond projection's set), fewest pieces first and larger pieces preferred: 3/4 is { 3/4 }, 5/16 is { 1/4 1/16 }, 2 is { 7/4 1/4 }. Exact coin change, not greedy. Throws when the duration is not positive, not a multiple of 1/256, or not representable at all (5/256, 1/12); re-notation never approximates a duration." } ;

HELP: decompose-duration-at
{ $values { "duration" "a whole-note fraction" }
    { "position" "offset from the bar start, whole-note fraction" }
    { "meter" "a time signature { beats beat-type }" }
    { "durations" "writable note values" } }
{ $description "decompose-duration aware of where in the bar the duration starts. Pieces show the beat, the middle of an even-group bar, and compound beat groups (6/8, 9/8, 12/8 group in threes): a half note at 1/4 in 4/4 is { 1/4 1/4 }, at 0 or 1/2 it stays { 1/2 }; a half note at 0 in 6/8 is { 3/8 1/8 }; a dotted quarter at 1/4 in 4/4 is { 1/4 1/8 }; an offbeat quarter splits at the beat. A pickup sits at its place in the full meter (a quarter pickup in 4/4 is at 3/4), and a duration crossing the barline splits there. Chosen by exact dynamic programming minimizing rule breaks, then pieces, then preferring split points on stronger boundaries, so a duration with no readable writing still comes out exact with the fewest breaks. Throws as decompose-duration, and when position is not a non-negative multiple of 1/256 or the meter is not a valid time signature." } ;

HELP: rebar-events
{ $values { "events" "a flat event sequence" }
    { "meter" "bar duration, whole-note fraction" }
    { "first-bar" "first bar duration" }
    { "bars" "a sequence of bars" } }
{ $description "Re-bars a flat event stream (repeat-sections expand, barline markers are ignored) into bars of meter duration with a first bar of first-bar duration; pass meter twice for no pickup. Notes and chords tie-split at barlines and into beat-aware writable durations (decompose-duration-at), rests split untied at readable boundaries, grace notes stay with the following main note, span-end marks and fermata land on the last piece of a split event, and a tuplet crossing a barline is an error. The final bar may be short. A first bar shorter than the meter is a pickup, its events sitting at the end of the meter for decomposition. The time signature is guessed from the meter duration (a whole bar is 4/4, 3/4 stays 3/4); use rebar-events/time to state compound meters exactly." } ;

HELP: rebar-events/time
{ $values { "events" "a flat event sequence" }
    { "time" "a time signature { beats beat-type }" }
    { "first-bar" "first bar duration" }
    { "bars" "a sequence of bars" } }
{ $description "rebar-events with the time signature stated, so compound groupings (6/8, 12/8) decompose beat-aware exactly instead of by the bar-duration guess." } ;

HELP: retrograde-voice
{ $values { "voice" "a voice-part" } { "voice'" "the retrograde" } }
{ $description "Reverses a voice with re-notation: bar durations mirror (a pickup becomes a final short bar), repeat-sections expand first, ties reverse so merged sounding durations are preserved, span marks swap start and end (hairpins also flip cresc/dim, including a hairpin closed by a dynamic), dynamics move with their note, grace notes stay with the main note they precede, ottava intervals mirror, and lyric syllables travel with their notes with hyphenation reversed (begin and end swap) and the extender flag dropped. Tempo marks move with their event unswapped, so a ritardando/accelerando span comes out reversed and validation flags it; re-author tempo marks after retrograding. The first bar's key/time/clef declarations are kept on the new first bar; mid-voice changes and jump signs are dropped, and a D.C./D.S. instruction is an error. The original voice is not mutated." } ;

HELP: augment-voice
{ $values { "voice" "a voice-part" }
    { "factor" "a positive rational" }
    { "voice'" "the augmented voice" } }
{ $description "Scales every duration by factor and re-bars to the meter inferred from the voice (a time declaration on the first bar, else the most common bar total), tie-splitting at barlines and decomposing into beat-aware writable durations (the declared or header time signature when known, else guessed from the bar duration). A pickup first bar scales with the music and is absorbed into full bars once it reaches the meter; grace durations do not scale; tuplets keep scale and label with inner durations scaled, and a tuplet crossing a re-barred barline is an error. The final bar may be short when the scaled total is not a multiple of the meter. Mid-voice key/time/clef changes and jump signs are dropped; a D.C./D.S. instruction is an error. augment-score takes meter and pickup from the score header instead of inferring them." } ;

HELP: diminish-voice
{ $values { "voice" "a voice-part" }
    { "factor" "a positive rational below 1" }
    { "voice'" "the diminished voice" } }
{ $description "augment-voice with a factor below 1: durations shrink and re-bar to the same meter. Throws when a shrunk duration is no longer writable." } ;

HELP: invert-voice
{ $values { "voice" "a voice-part" } { "axis" "an axis pitch" }
    { "voice'" "the inverted voice" } }
{ $description "Strict inversion about an axis pitch: every pitch (chord heads, tuplets, repeats, and key-signature tonics included) reflects so the interval from the axis negates in step, semi, and ratio (the ratio is the reciprocal about the axis). Bars, durations, marks, repeats, and jump signs are preserved; the original voice is not mutated." } ;

HELP: diatonic-invert-voice
{ $values { "voice" "a voice-part" }
    { "axis-step" "an axis diatonic step (C4 is 28)" }
    { "voice'" "the inverted voice" } }
{ $description "Tonal inversion about an axis step: steps reflect, the alter accompanies each pitch, and ratios are re-resolved from the tuning table in the current tonic/tuning context with comma deviation preserved, as in diatonic-transpose-voice, so inversion stays in key where strict inversion would leave it." } ;

HELP: retrograde-invert-voice
{ $values { "voice" "a voice-part" } { "axis" "an axis pitch" }
    { "voice'" "the retrograde inversion" } }
{ $description "Strict inversion about the axis composed with retrograde; the two operations commute in sounding." } ;

HELP: diatonic-retrograde-invert-voice
{ $values { "voice" "a voice-part" }
    { "axis-step" "an axis diatonic step" }
    { "voice'" "the retrograde inversion" } }
{ $description "Diatonic inversion about the axis step composed with retrograde." } ;

HELP: retrograde-score
{ $values { "score" "a score" } { "score'" "the retrograde" } }
{ $description "Applies retrograde-voice to every voice of every staff and staff group, and re-derives the pickup: the new partial is the first bar's duration when it is shorter than the meter (the original final complement), else none, so a pickup whose final bar was full ends with a short final bar, which validation flags. Voices are assumed bar-aligned." } ;

HELP: augment-score
{ $values { "score" "a score" }
    { "factor" "a positive rational" }
    { "score'" "the augmented score" } }
{ $description "Applies augmentation to every voice with meter and pickup taken from the score header: the pickup scales with the music while it stays below the meter, then is absorbed into full bars and partial clears." } ;

HELP: diminish-score
{ $values { "score" "a score" }
    { "factor" "a positive rational below 1" }
    { "score'" "the diminished score" } }
{ $description "augment-score with a factor below 1." } ;

HELP: invert-score
{ $values { "score" "a score" } { "axis" "an axis pitch" }
    { "score'" "the inverted score" } }
{ $description "Applies invert-voice to every voice and inverts the score tonic about the axis; the mode name is kept, as transposition keeps it." } ;

HELP: diatonic-invert-score
{ $values { "score" "a score" }
    { "axis-step" "an axis diatonic step" }
    { "score'" "the inverted score" } }
{ $description "Applies diatonic-invert-voice to every voice and inverts the score tonic about the axis step; the mode name is kept." } ;

HELP: retrograde-invert-score
{ $values { "score" "a score" } { "axis" "an axis pitch" }
    { "score'" "the retrograde inversion" } }
{ $description "Strict inversion about the axis composed with retrograde, at score level." } ;

HELP: diatonic-retrograde-invert-score
{ $values { "score" "a score" }
    { "axis-step" "an axis diatonic step" }
    { "score'" "the retrograde inversion" } }
{ $description "Diatonic inversion about the axis step composed with retrograde, at score level." } ;

ARTICLE: "music.notation.forms" "Factor Music Words: notation-level forms"
"The " { $vocab-link "music.notation.forms" } " vocabulary lifts the fixed-form formatters of music.forms from phrases to notation: they operate on voice-part values and preserve spelling, marks, and bar structure, so results still engrave and sound through the two projections. Formatters carry the -notation suffix so both vocabularies can be imported together. Retrograde, augmentation/diminution, and inversion are re-notation transforms: the voice flattens to a slot stream (repeats expanded), transforms, and re-bars with durations decomposed into writable values and ties re-split at barlines; inversion preserves bars exactly."
{ $subsections canon-notation canon-diatonic rondo-notation
    ternary-notation binary-notation variations-notation
    ostinato-notation steps-notation steps-diatonic-notation
    transpose-voice diatonic-transpose-voice transpose-events
    diatonic-transpose-events delay-voice
    seq-voices voice-append voice-total-beats fold-repeats
    fold-repeats-score event= bar= retrograde-voice
    augment-voice diminish-voice invert-voice
    diatonic-invert-voice retrograde-invert-voice
    diatonic-retrograde-invert-voice retrograde-score
    augment-score diminish-score invert-score
    diatonic-invert-score retrograde-invert-score
    diatonic-retrograde-invert-score decompose-duration
    decompose-duration-at rebar-events rebar-events/time } ;

ABOUT: "music.notation.forms"
