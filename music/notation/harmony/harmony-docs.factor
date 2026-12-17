USING: help.markup help.syntax kernel
       music.notation.harmony sequences ;
IN: music.notation.harmony

HELP: harmony-finding
{ $class-description "One harmony-check finding: kind the rule (parallel-fifth, parallel-octave, direct-fifth, direct-octave, voice-crossing, voice-overlap, spacing-gap, unresolved-leading-tone, unresolved-seventh, unresolved-suspension, unresolved-appoggiatura, unresolved-tendency, doubled-leading-tone, doubled-tendency, doubled-third, incomplete-chord, augmented-melodic, comma-placement), severity error, warning or info (for parallels and direct perfects re-derived from the written ratio fusion strength, in the fusion slot; f elsewhere), bar the 1-based bar-container number, beat the offset in quarter-note beats inside the bar, voices the 0-based score-voices indices involved, pitches the written pitches at fault, and message a one-line explanation with pitch names." } ;

HELP: voice-leading-check
{ $values { "score" "a score" }
    { "findings" "harmony-finding tuples" } }
{ $description "The common-practice four-part conventions over the written voices, in score-voices order assumed high to low: parallel perfect fifths and octaves (both voices moving in similar motion into the same perfect class; contrary motion into a perfect interval is not flagged; a german augmented sixth moving straight to V has its flat-6/flat-3 parallel fifth named as Ger+6 -> V with the cadential-6/4 remedy, cross-referencing music.notation.roman), direct perfect intervals in the outer voices (similar motion, upper-voice leap over a whole step), voice crossing, voice overlap, spacing gaps over an octave between adjacent upper voices, unresolved leading tone (checked only over a dominant bass, against the score tonic), unresolved chordal seventh (a seventh above the bass not resolving down by step), unresolved suspension and appoggiatura (narrowly: a prepared pitch held into an accented 4th or 9th above a bass established as chord root by its third and fifth, at an actual harmony change, not leaving by step; and the highest pitch leaping into an accented 2nd, 4th, 7th or 9th above such a bass, not resolving by step against the leap -- on the validation pieces these report nothing, every accented 4th there being a second-inversion chord tone or an arpeggiated bass), augmented melodic intervals, and -- gated to exactly four voices sounding one pitch each on a beat, in a slice matching a triad/seventh/augmented-sixth template -- doubling verdicts (doubled leading or tendency tone, doubled major third, missing third; see doubling-assessments for every chord's verdict, preferred included) and augmented-sixth tones that do not open outward to degree 5. Piano textures, orchestral doubling and non-chord slices get no doubling verdict. Repeat sections contribute body plus last alternative once and jumps are not expanded, so a parallel across a repeat boundary is missed. The rules are style-dependent: piano textures, double stops and non-functional writing collect findings that are not faults." } ;

HELP: ji-check
{ $values { "score" "a score" }
    { "findings" "harmony-finding tuples" } }
{ $description "Comma-placement findings: three- and four-pitch-class sonorities that are not exact just triads or septimal sevenths as written but close exactly after moving one pitch by a syntonic comma. The finding names the pitch and the comma-up or comma-down remedy; re-anchoring the tuning table (score-retune/anchored) is the segment-level alternative." } ;

HELP: harmony-check
{ $values { "score" "a score" }
    { "findings" "harmony-finding tuples, sorted by bar, beat and kind" } }
{ $description "voice-leading-check plus ji-check, deterministically sorted. Severity grades the convention: parallels are errors at just fusion and warnings when the written ratio fuses weakly (a wolf fifth), direct perfects warnings down to a septimal fifth-like interval and info below, crossing, overlap, unresolved tendency tones, doubled leading/tendency tones and augmented melodic intervals are warnings, spacing, doubled major third, incomplete chord and comma placement are info." } ;

HELP: tendency-tone
{ $class-description "One tendency-tone catalog entry: kind, degree or chord role, resolution expectation, ratio of the resolving step over 1 (16/15 semitone, 9/8 whole step, 1 no pull), and doubling never, avoid or free." } ;

HELP: tendency-tone-catalog
{ $values { "tones" "tendency-tone tuples" } }
{ $description "Every tendency tone with its resolution expectation and doubling rule, after Open Music Theory v2 part-writing: leading and applied leading tones, chordal seventh and ninth, augmented-sixth flat-6 and sharp-4, Neapolitan flat-2, borrowed flat-6/flat-3/flat-7, raised fourth, diminished and augmented fifths, suspensions, minor raised sixth and subtonic, Picardy third. Context matters and is stated in the resolution text: the root of flat-VI may double where the third of iv may not." } ;

HELP: tendency-tone-named
{ $values { "kind" "a catalog kind string" }
    { "tone/f" "the tendency-tone or f" } }
{ $description "One catalog entry by kind, or f." } ;

HELP: fusion-strength
{ $values { "ratio" "an interval ratio" }
    { "fusion" "a number in (0, 1]" } }
{ $description "Fusion strength re-derived from the ratio: 1 / (1 + Tenney height), log2(numerator * denominator) of the octave-reduced ratio. Octave 1, fifth 3/2 about 0.279, fourth 4/3 0.218, major third 5/4 0.188, septimal seventh 7/4 0.172, septimal fifth-like 7/5 0.163, wolf fifth 40/27 0.090. A tempered float ratio takes the nearest simple ratio height discounted by cents distance. Parallel and direct-perfect severity is graded by this, so the prohibition tracks the fusion of the just interval rather than a fixed table." } ;

HELP: tendency-strength
{ $values { "tone" "a tendency-tone" }
    { "strength" "a number in [0, 1)" } }
{ $description "The pull of a tendency tone, 1 minus the fusion of its resolving step: a semitone resolution (16/15) pulls harder than a whole step (9/8), and the Picardy third pulls not at all." } ;

HELP: doubling-assessment
{ $class-description "One gated four-voice chord doubling verdict: bar, beat, root pitch, quality, completeness (complete, incomplete-fifth-omitted, incomplete-third-omitted), doubled pitch or f, its role, verdict preferred/acceptable/avoid/never/incomplete, finding kind or f, and a one-line message." } ;

HELP: doubling-assessments
{ $values { "score" "a score" }
    { "assessments" "doubling-assessment tuples" } }
{ $description "Every gated four-voice chord (exactly four voices, one pitch each, on a beat, spelled pitch classes matching a triad, seventh or augmented-sixth template, complete or with fifth/third omitted) with its doubling verdict, preferred and acceptable included: root doubles in root position, the bass in second inversion and in N6 (flat-2 never, flat-6 avoid), the tonic in It+6, the third of a diminished triad; leading, applied-leading, chordal-seventh, augmented-sixth and diminished/augmented-fifth tones never double; a major third doubled is avoid, a minor third and the fifth acceptable, root-doubled fifth-omitted the standard incomplete seventh. Consecutive restatements count once; other textures get no verdict." } ;

HELP: v7-resolution
{ $class-description "One V7-I resolution in the gated texture: bar and beat of the tonic, solution standard, incomplete-v7, leading-tone-drop or other, and a message." } ;

HELP: v7-resolutions
{ $values { "score" "a score" }
    { "resolutions" "v7-resolution tuples" } }
{ $description "Each dominant-seventh to tonic transition in the gated four-voice texture, classified by the three textbook solutions: standard (complete V7, tendency tones resolve, tonic fifth omitted and root tripled), incomplete-v7 (fifth omitted and root doubled in V7, complete tonic), leading-tone-drop (complete V7, leading tone falls to degree 5, complete tonic), or other. Complete chord and complete tendency resolution cannot both be had; the classification names which was chosen." } ;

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
" vocabulary checks a written score against the voice-leading conventions of four-part style and against just intonation: parallel and direct perfect intervals (severity re-derived from the written ratio fusion strength), crossing, overlap, spacing, tendency-tone resolution, doubling rules and V7 solution classification in gated four-voice chords, and augmented melodic intervals, plus the sonorities a syntonic comma keeps from closing. Findings are deterministic tuples with bar, beat, voices, pitches and a message, graded by severity, and the Markdown factor-music-check fence renders them as a table with a verdict sentence in a composition notebook. The conventions are style-dependent by design; the counts are the usable output, not a judgment."
{ $subsections harmony-check voice-leading-check ji-check
    tendency-tone-catalog fusion-strength
    doubling-assessments v7-resolutions
    harmony-counts harmony-tuning-summary harmony-verdict } ;

ABOUT: "music.notation.harmony"
