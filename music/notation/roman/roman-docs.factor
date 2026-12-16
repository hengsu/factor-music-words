USING: help.markup help.syntax kernel
       music.notation.roman sequences ;
IN: music.notation.roman

HELP: roman-chord
{ $class-description "One analysed sonority: bar (1-based), beat inside the bar, onset and duration in beats, label the Roman numeral with figured bass (I6, V65, iiø7, N6, V/V), degree 0..6 from the tonic letter (f for an unmatched sonority), root the spelled root pitch, quality an accompaniment quality name, inversion 0..3 or f when the bass is not a chord tone, figured the figured-bass string, bass and soprano the outer written pitches, pitches every distinct pitch class sounding, non-chord and missing the residue pitch classes, confidence matched/(matched+extra+missing), borrowed? for parallel-mode borrowing, secondary f or the target numeral of a secondary dominant, key the key-signature read against, fermata? and a Japanese message naming the quality, borrowing and residue." } ;

HELP: roman-cadence
{ $class-description "One detected cadence: kind perfect, imperfect, half, phrygian-half, deceptive or plagal (perfect, half, deceptive and plagal share music.notation.form-plan's cadence names), bar and beat of the target chord, from-label and to-label the two numerals, and a Japanese message." } ;

HELP: roman-analysis
{ $values { "score" "a score" }
    { "chords" "roman-chord tuples" } }
{ $description "Roman-numeral analysis against the score tonic and mode, following declared key changes bar by bar. The score is sliced at onset boundaries in written order (repeat sections contribute body plus last alternative once, jumps are not expanded, grace and cue notes do not sound), consecutive slices with the same spelled pitch-class set and bass merge within a bar, and each sonority is labelled by candidate matching: every root degree, root chromatic offset and quality template is scored, non-chord tones costing most, a missing fifth least, with a prior preferring diatonic chords, then borrowed chords from the parallel mode (iv, flat-VI, flat-III, the Neapolitan N6), then applied-dominant shapes. An incomplete slice that is a subset of a neighbouring chord takes the neighbour's numeral. Secondary dominants are a context pass: a chromatic major, dominant-seventh or diminished chord becomes V/x or vii/x only when the next chord is its resolution target; without the resolution it keeps its chromatic numeral. Spelling counts, so F-sharp and G-flat are different degrees. Transposing staves are read as written, against the written key." } ;

HELP: roman-analysis/in-key
{ $values { "score" "a score" } { "tonic" "a pitch" }
    { "mode" "a mode name" }
    { "chords" "roman-chord tuples" } }
{ $description "roman-analysis against one explicit key throughout, ignoring the score tonic and key changes. For a piece whose tonic context is not its key, such as the BWV 244 chorale authored under an F tonic but in D minor." } ;

HELP: roman-analysis/keys
{ $values { "score" "a score" }
    { "explicit" "assoc of 1-based bar to key-signature" }
    { "chords" "roman-chord tuples" } }
{ $description "roman-analysis with explicit key segments over the declared key changes, for a modulation the key signature does not state: the night piece's D-minor middle section under one flat is bars 9-16 in D minor, F major elsewhere." } ;

HELP: roman-cadences
{ $values { "chords" "roman-chord tuples" }
    { "cadences" "roman-cadence tuples" } }
{ $description "Cadences at phrase boundaries only, read at bar level (representative chords totalling at least a beat): perfect and imperfect authentic, half, Phrygian half (iv6-V in minor), deceptive and plagal. The target must be bar-initial, fermata-marked or the final chord; a half cadence additionally needs the dominant final or fermata-marked, and a deceptive cadence a dominant of at least two beats or full confidence, so passing slices do not state cadences." } ;

HELP: roman>progression
{ $values { "chords" "roman-chord tuples" }
    { "string" "one label group per bar" } }
{ $description "The bar-level progression string, bars separated by |, each bar's representative numerals in order. A bar with no analysed sonority is an em dash." } ;

HELP: roman-summary
{ $values { "chords" "roman-chord tuples" }
    { "string" "Japanese lines" } }
{ $description "One Japanese line per distinct chord with bar, beat, numeral, explanation and confidence, then the cadences." } ;

HELP: harmony-roman-summary
{ $values { "score" "a score" } { "string" "summary" } }
{ $description "The harmony-check verdict with the Roman progression and cadences beside it, for notebook prose." } ;

HELP: roman>skeleton
{ $values { "string" "a progression string" }
    { "tonic" "a pitch" } { "mode" "a mode name" }
    { "skeleton" "an accompaniment harmonic skeleton" } }
{ $description "Parse a progression such as \"I V vi IV\", \"ii7 V7 I\", \"N6 V i\" or \"V/V V I\" into an accompaniment skeleton in the given key, four beats per chord. Case gives quality, figured bass gives inversion (6, 64, 65, 43, 42), suffixes give seventh qualities (7, M7, ø7, °7), augmented + and sus4/sus2, accidental prefixes give borrowed chords (flat-VI, iv), and V/x or vii/x give secondary dominants. Inversions become explicit chords with the bass tone first. roman>skeleton/beats takes the default chord length, and a token may carry its own as I:2." } ;

HELP: skeleton>roman-labels
{ $values { "skeleton" "an accompaniment skeleton" }
    { "tonic" "a pitch" } { "mode" "a mode name" }
    { "labels" "Roman numerals" } }
{ $description "Read a skeleton back as numerals in the given key, with the same candidate matching and secondary context pass as a score analysis, so analyze(parse(x)) = x for diatonic, borrowed and secondary progressions. The bass is the chord root, or the first explicit pitch of an inverted explicit chord." } ;

ARTICLE: "music.notation.roman"
"Factor Music Words: Roman-numeral analysis"
"The " { $vocab-link "music.notation.roman" }
" vocabulary reads a score's harmony as roles in its key: each sonority is labelled with a Roman numeral, figured bass, borrowing and secondary-dominant context, cadences are detected at phrase boundaries, and a progression string parses back into an accompaniment skeleton. Labelling is candidate matching with the residue named, not a verdict: non-chord tones, missing chord tones and confidence ride along in every tuple. The Markdown factor-music-check fence renders the bar-level progression and cadences beside the harmony findings."
{ $subsections roman-analysis roman-analysis/in-key
    roman-analysis/keys roman-cadences roman>progression
    roman-summary harmony-roman-summary roman>skeleton
    skeleton>roman-labels } ;

ABOUT: "music.notation.roman"
