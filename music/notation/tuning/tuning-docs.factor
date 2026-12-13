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
{ $description "Builds a pitch from spelling coordinates, resolving the ratio in the current tonic/tuning context. Pitch words are constants over this word, so re-executing an authoring quotation under another context re-voices it. A half-integer semi (quarter-tone spelling, alter a multiple of 1/2) resolves as the spelled natural's ratio times quarter-tone-factor^(2*alter); other fractions throw, and the tonic must keep an integer semi." } ;

HELP: quarter-tone-factor
{ $values { "ratio" "35/34" } }
{ $description "The rational quarter-tone factor: 35/34 = 50.184 cents, +0.184 cents from the 50-cent equal quarter tone 2^(1/24), the closest superparticular ratio (n+1)/n to it (34/33 is 51.68 cents, the septimal 36/35 is 48.77, and 49/48 at 35.70 cents is not a quarter tone). Quarter-tone spellings compose it with the spelled natural under the tuning context, so ratios stay exact." } ;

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


HELP: transposition-interval
{ $values { "dstep" "diatonic difference" }
    { "dsemi" "chromatic difference" }
    { "interval" "the transposition interval" } }
{ $description "Re-derives a transposition interval's ratio from its spelling, as an importer must: the concert spelling of written C4 under a C tonic in the triadic table, with the harmonic-seventh B-flat replaced by the minor seventh 9/5 so B-flat is the minor tone down 9/10 the notation presets use. Throws on a spelling the table does not cover." } ;

ARTICLE: "music.notation.tuning" "Factor Music Words: tuning and tonic"
"The " { $vocab-link "music.notation.tuning" } " vocabulary resolves spelling to exact ratios. Reference pitch, tonic, and tuning table are separate concepts: model ratios are fixed at C4 = 1, the table is keyed by scale degree relative to the tonic, and the dynamic context (current-tonic, current-tuning) defaults to C major triadic."
{ $subsections triadic-tuning fifth-chain-tuning spelled quarter-tone-factor with-tonic with-tuning sharp flat comma-up comma-down transposition-interval } ;

ABOUT: "music.notation.tuning"
