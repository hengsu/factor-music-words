USING: help.markup help.syntax kernel music.notation.emit
       sequences ;
IN: music.notation.emit

HELP: score>factor-program
{ $values { "score" "a notation model score" }
    { "string" "a complete Factor program" } }
{ $description "Emits the score as a runnable Factor program in the authoring DSL: evaluating it defines a word score in the vocabulary emitted-score, and calling that word rebuilds an equal score (same sounding, spelling and LilyPond). The program sets the score's tonic and tuning table as the context pitch words resolve under, so exact ratios round-trip; the tonic itself is explicit pitch construction so it does not depend on the ambient context. Style is idiomatic authoring: comma collection, one bar per line, duration inheritance (a duration equal to the inherited one is omitted), pitch words including quarter-tone words, modifier words for marks, chord/tuplet/repeat words, barline, and key/time/clef changes and jump signs at their bars. Emission is deterministic and idempotent: emitting the rebuilt score reproduces the program byte for byte. With fold-repeats-score first, the program shows repeat structure instead of written-out repetitions; examples/emit-demo.factor measures both forms on the full Turkish March." }
{ $notes "Exactness: a pitch whose ratio deviates from the tuning table by a power of the syntonic comma is the pitch word plus comma-up/comma-down. A pitch that cannot be expressed that way (another ratio, a spelling outside the table, a float ratio) is explicit step semi ratio pitch boa construction, still exact. What has no exact authoring form throws instead of approximating: an unknown tuning-name, an unknown mark kind, a mark value or placement no authoring word reproduces, an unknown bar attribute, a missing or non-positive duration, an unknown event type. Normalizations that preserve sounding, spelling and LilyPond: a text mark with placement f emits text-above; jump signs emit head signs before tail signs within a bar; a tail jump sign alone in a later bar applies with jump-marker-at after the voice quotation (the stream form would attach it to the previous bar); a voice with no bars is explicit voice-part construction; header and context slots are always set explicitly. Evaluating two emitted programs in one process redefines emitted-score's score word." } ;

HELP: voice>factor-quotation
{ $values { "voice" "a voice-part" }
    { "string" "an authoring expression" } }
{ $description "Emits one voice as an authoring expression, [ ... ] voice plus stem and jump-marker-at adjustments where the stream cannot say it. Pitch ratios are read against the current tonic/tuning context, so the quotation must be evaluated under the same context the voice was authored in; score>factor-program sets that context itself." } ;

ARTICLE: "music.notation.emit" "Factor Music Words: score to program emission"
"The " { $vocab-link "music.notation.emit" } " vocabulary is the inverse of authoring: it turns a notation model score back into a Factor program in the " { $vocab-link "music.notation" } " DSL, the notation counterpart of music.optimize's emit-optimized. A score can therefore be read, edited and re-emitted as a program, and with fold-repeats-score the program shows its repeat structure. See " { $link score>factor-program } " for the exactness contract."
{ $subsections score>factor-program voice>factor-quotation } ;

ABOUT: "music.notation.emit"
