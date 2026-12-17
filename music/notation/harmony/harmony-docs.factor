USING: help.markup help.syntax kernel
       music.notation.harmony sequences ;
IN: music.notation.harmony

HELP: harmony-finding
{ $class-description "One harmony-check finding: kind the rule (parallel-fifth, parallel-octave, direct-fifth, direct-octave, voice-crossing, voice-overlap, spacing-gap, unresolved-leading-tone, unresolved-seventh, unresolved-suspension, unresolved-appoggiatura, augmented-melodic, comma-placement), severity error, warning or info, bar the 1-based bar-container number, beat the offset in quarter-note beats inside the bar, voices the 0-based score-voices indices involved, pitches the written pitches at fault, and message a one-line explanation with pitch names." } ;

HELP: voice-leading-check
{ $values { "score" "a score" }
    { "findings" "harmony-finding tuples" } }
{ $description "The common-practice four-part conventions over the written voices, in score-voices order assumed high to low: parallel perfect fifths and octaves (both voices moving in similar motion into the same perfect class; contrary motion into a perfect interval is not flagged; a german augmented sixth moving straight to V has its flat-6/flat-3 parallel fifth named as Ger+6 -> V with the cadential-6/4 remedy, cross-referencing music.notation.roman), direct perfect intervals in the outer voices (similar motion, upper-voice leap over a whole step), voice crossing, voice overlap, spacing gaps over an octave between adjacent upper voices, unresolved leading tone (checked only over a dominant bass, against the score tonic), unresolved chordal seventh (a seventh above the bass not resolving down by step), unresolved suspension and appoggiatura (narrowly: a prepared pitch held into an accented 4th or 9th above a bass established as chord root by its third and fifth, at an actual harmony change, not leaving by step; and the highest pitch leaping into an accented 2nd, 4th, 7th or 9th above such a bass, not resolving by step against the leap -- on the validation pieces these report nothing, every accented 4th there being a second-inversion chord tone or an arpeggiated bass), and augmented melodic intervals. Repeat sections contribute body plus last alternative once and jumps are not expanded, so a parallel across a repeat boundary is missed. The rules are style-dependent: piano textures, double stops and non-functional writing collect findings that are not faults." } ;

HELP: ji-check
{ $values { "score" "a score" }
    { "findings" "harmony-finding tuples" } }
{ $description "Comma-placement findings: three- and four-pitch-class sonorities that are not exact just triads or septimal sevenths as written but close exactly after moving one pitch by a syntonic comma. The finding names the pitch and the comma-up or comma-down remedy; re-anchoring the tuning table (score-retune/anchored) is the segment-level alternative." } ;

HELP: harmony-check
{ $values { "score" "a score" }
    { "findings" "harmony-finding tuples, sorted by bar, beat and kind" } }
{ $description "voice-leading-check plus ji-check, deterministically sorted. Severity grades the convention: parallels are errors, direct perfects, crossing, overlap, unresolved tendency tones and augmented melodic intervals are warnings, spacing and comma placement are info." } ;

HELP: harmony-counts
{ $values { "findings" "harmony-finding tuples" }
    { "assoc" "kind to count, sorted by kind" } }
{ $description "Findings counted by kind, for summaries and regression counts on validation pieces." } ;

HELP: harmony-tuning-summary
{ $values { "score" "a score" }
    { "analyses" "tuning-analysis tuples, one per registered table" } }
{ $description "The per-table tuning comparison of the score under every registered tuning table (music.notation.analysis analyze-tuning), empty when the score has no tonic to anchor the tables." } ;

HELP: harmony-verdict
{ $values { "findings" "harmony-finding tuples" }
    { "string" "one sentence" } }
{ $description "One sentence counting findings by severity, for notebook prose." } ;

ARTICLE: "music.notation.harmony"
"Factor Music Words: harmony and just-intonation checking"
"The " { $vocab-link "music.notation.harmony" }
" vocabulary checks a written score against the voice-leading conventions of four-part style and against just intonation: parallel and direct perfect intervals, crossing, overlap, spacing, tendency-tone resolution and augmented melodic intervals, plus the sonorities a syntonic comma keeps from closing. Findings are deterministic tuples with bar, beat, voices, pitches and a message, graded by severity, and the Markdown factor-music-check fence renders them as a table with a verdict sentence in a composition notebook. The conventions are style-dependent by design; the counts are the usable output, not a judgment."
{ $subsections harmony-check voice-leading-check ji-check
    harmony-counts harmony-tuning-summary harmony-verdict } ;

ABOUT: "music.notation.harmony"
