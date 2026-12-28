USING: help.markup help.syntax kernel music.notation.model
       music.notation.tuning sequences ;
IN: music.notation.tuning

HELP: triadic-tuning
{ $values { "assoc" "degree { dstep dsemi } to ratio" } }
{ $description "Tuning table with the syntonic comma placed triadically: D is 10/9, A is 5/3, Bb is the harmonic seventh 7/4. Degrees are relative to the tonic, so one table serves under any tonic." } ;

HELP: fifth-chain-tuning
{ $values { "assoc" "degree { dstep dsemi } to ratio" } }
{ $description "Tuning table with the comma placed by fifth chain: D is 9/8, A is 27/16. Both tables keep D-A a perfect fifth." } ;

HELP: septimal-tuning
{ $values { "assoc" "degree { dstep dsemi } to ratio" } }
{ $description "7-limit tuning table: triadic naturals with septimal altered degrees. Bb is the harmonic seventh 7/4, so the tonic dominant seventh closes as 4:5:6:7; Eb is 7/6 (the tonic minor triad is the subminor 1 : 7/6 : 3/2); the tritone pair is F# 7/5 and Gb 10/7. Db and Ab keep 16/15 and 8/5, so flat-side major triads still close exactly. The harmonic seventh is anchored to the tonic only." } ;

HELP: meantone-tuning
{ $values { "assoc" "degree { dstep dsemi } to ratio" } }
{ $description "Quarter-comma meantone as exact rationals: every degree is a power of meantone-fifth, the rational approximation 643/430 of 5^(1/4). A degree q fifths from the tonic carries q times the fifth's +0.000065-cent error. The wolf fifth sits between G# and Eb (737.64 cents)." } ;

HELP: meantone-fifth
{ $values { "ratio" "643/430" } }
{ $description "The rational quarter-comma meantone fifth: 643/430 = 696.578493 cents against the true 5^(1/4) at 696.578428 cents, an error of +0.000065 cents, the best approximation with denominator under 1000." } ;

HELP: equal-tuning
{ $values { "assoc" "degree { dstep dsemi } to ratio" } }
{ $description "12-tone equal temperament as exact rationals: each degree 2^(k/12) is replaced by its best rational approximation with denominator at most 2000, largest error 0.000644 cents. The ratio depends on dsemi mod 12 alone, so enharmonic spellings are exactly equal and the octave is exact. For performing music written in equal temperament as written. Quarter-tone spellings still resolve through quarter-tone-factor on the natural." } ;

HELP: equal-semitone-ratios
{ $values { "seq" "12 ratios, entry k approximating 2^(k/12)" } }
{ $description "The rational equal-temperament degrees: 1, 1657/1564, 1769/1576, 1785/1501, 635/504, 2659/1992, 1393/985, 2655/1772, 2797/1762, 3002/1785, 3152/1769, 2943/1559. Errors against 2^(k/12) are at most 0.000644 cents." } ;

HELP: tuning-names
{ $values { "seq" "the registered tuning names" } }
{ $description "Names of the tuning tables a score header can record: triadic, fifth-chain, septimal, meantone, equal." } ;

HELP: tuning-by-name
{ $values { "name" "a tuning name" } { "assoc" "the tuning table" } }
{ $description "Resolves a tuning name to its table; throws on an unknown name. Emit and the MIDI projection resolve tuning-name through this registry." } ;

HELP: spelled
{ $values { "step" "diatonic index" } { "semi" "chromatic position" }
    { "pitch" "a pitch with resolved ratio" } }
{ $description "Builds a pitch from spelling coordinates, resolving the ratio in the current tonic/tuning context. Pitch words are constants over this word, so re-executing an authoring quotation under another context re-voices it. A half-integer semi (quarter-tone spelling, alter a multiple of 1/2) resolves as the spelled natural's ratio times quarter-tone-factor^(2*alter); other fractions throw, and the tonic must keep an integer semi." } ;

HELP: quarter-tone-factor
{ $values { "ratio" "35/34" } }
{ $description "The rational quarter-tone factor: 35/34 = 50.184 cents, +0.184 cents from the 50-cent equal quarter tone 2^(1/24), the closest superparticular ratio (n+1)/n to it (34/33 is 51.68 cents, the septimal 36/35 is 48.77, and 49/48 at 35.70 cents is not a quarter tone). Quarter-tone spellings compose it with the spelled natural under the tuning context, so ratios stay exact." } ;

HELP: with-tonic
{ $values { "pitch" "the tonic pitch" } { "quot" "a quotation" } }
{ $description "Runs quot with pitch as the tonic for ratio resolution. Existing resolved pitches are unaffected. This is also the anchor-shift mechanism: an authoring quotation executed under another tonic re-anchors the table there (the anchor pitch's own ratio preserved), so a dominant seventh written under a dominant anchor closes as 4:5:6:7 in the septimal table." } ;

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


HELP: septimal-comma-up
{ $values { "p" "a pitch" } { "pitch'" "the pitch raised by 64/63" } }
{ $description "Multiplies only the ratio by the septimal comma 64/63 (27.26 cents); spelling is unchanged. The gap between the harmonic seventh 7/4 and the Pythagorean minor seventh 16/9." } ;

HELP: septimal-comma-down
{ $values { "p" "a pitch" } { "pitch'" "the pitch lowered by 63/64" } }
{ $description "Multiplies only the ratio by 63/64; spelling is unchanged. Applied to a Pythagorean minor seventh 16/9 it gives the harmonic seventh 7/4." } ;

HELP: transposition-interval
{ $values { "dstep" "diatonic difference" }
    { "dsemi" "chromatic difference" }
    { "interval" "the transposition interval" } }
{ $description "Re-derives a transposition interval's ratio from its spelling, as an importer must: the concert spelling of written C4 under a C tonic in the triadic table, with the harmonic-seventh B-flat replaced by the minor seventh 9/5 so B-flat is the minor tone down 9/10 the notation presets use. Throws on a spelling the table does not cover." } ;

ARTICLE: "music.notation.tuning" "Factor Music Words: tuning and tonic"
"The " { $vocab-link "music.notation.tuning" } " vocabulary resolves spelling to exact ratios. Reference pitch, tonic, and tuning table are separate concepts: model ratios are fixed at C4 = 1, the table is keyed by scale degree relative to the tonic, and the dynamic context (current-tonic, current-tuning) defaults to C major triadic."
{ $subsections triadic-tuning fifth-chain-tuning septimal-tuning meantone-tuning meantone-fifth equal-tuning equal-semitone-ratios tuning-names tuning-by-name spelled quarter-tone-factor with-tonic with-tuning sharp flat comma-up comma-down septimal-comma-up septimal-comma-down transposition-interval } ;

ABOUT: "music.notation.tuning"
