USING: help.markup help.syntax kernel music.notation.model
       music.notation.tuning sequences ;
IN: music.notation.tuning

HELP: triadic-tuning
{ $values { "assoc" "degree { dstep dsemi } to ratio" } }
{ $description "Tuning table with the syntonic comma placed triadically: D is 10/9, A is 5/3, Bb is the harmonic seventh 7/4. Degrees are relative to the tonic, so one table serves under any tonic." } ;

HELP: fifth-chain-tuning
{ $values { "assoc" "degree { dstep dsemi } to ratio" } }
{ $description "Tuning table with the comma placed by fifth chain: D is 9/8, A is 27/16. Both tables keep D-A a perfect fifth." } ;

HELP: spelled
{ $values { "step" "diatonic index" } { "semi" "chromatic position" }
    { "pitch" "a pitch with resolved ratio" } }
{ $description "Builds a pitch from spelling coordinates, resolving the ratio in the current tonic/tuning context. Pitch words are constants over this word, so re-executing an authoring quotation under another context re-voices it." } ;

HELP: with-tonic
{ $values { "pitch" "the tonic pitch" } { "quot" "a quotation" } }
{ $description "Runs quot with pitch as the tonic for ratio resolution. Existing resolved pitches are unaffected." } ;

HELP: with-tuning
{ $values { "assoc" "a tuning table" } { "quot" "a quotation" } }
{ $description "Runs quot with assoc as the tuning table." } ;

HELP: sharp
{ $values { "pitch" "a pitch" } { "pitch'" "the sharpened pitch" } }
{ $description "Raises the spelling by one semitone. The ratio factor comes from the tuning table (C to C# is 25/24, F to F# is 135/128), and any deviation from the table is preserved." } ;

HELP: flat
{ $values { "pitch" "a pitch" } { "pitch'" "the flattened pitch" } }
{ $description "Lowers the spelling by one semitone, with the table-derived factor; deviation is preserved." } ;

HELP: comma-up
{ $values { "p" "a pitch" } { "pitch'" "the pitch raised by 81/80" } }
{ $description "Multiplies only the ratio by the syntonic comma 81/80; spelling is unchanged. Marks explicit comma adjustments instead of letting harmony drift." } ;

HELP: comma-down
{ $values { "p" "a pitch" } { "pitch'" "the pitch lowered by 80/81" } }
{ $description "Multiplies only the ratio by 80/81; spelling is unchanged." } ;

ARTICLE: "music.notation.tuning" "Factor Music Words: tuning and tonic"
"The " { $vocab-link "music.notation.tuning" } " vocabulary resolves spelling to exact ratios. Reference pitch, tonic, and tuning table are separate concepts: model ratios are fixed at C4 = 1, the table is keyed by scale degree relative to the tonic, and the dynamic context (current-tonic, current-tuning) defaults to C major triadic."
{ $subsections triadic-tuning fifth-chain-tuning spelled with-tonic with-tuning sharp flat comma-up comma-down } ;

ABOUT: "music.notation.tuning"
