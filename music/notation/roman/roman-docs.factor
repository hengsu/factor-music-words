USING: help.markup help.syntax kernel
       music.notation.roman sequences ;
IN: music.notation.roman

HELP: roman-chord
{ $class-description "One analysed sonority: bar (1-based), beat inside the bar, onset and duration in beats, label the Roman numeral with figured bass (I6, V65, iiø7, N6, V/V, It+6, Fr+6, Ger+6, CT°7, CT+6), degree 0..6 from the tonic letter (f for an unmatched sonority), root the spelled root pitch, quality an accompaniment quality name, inversion 0..3 or f when the bass is not a chord tone, figured the figured-bass string, bass and soprano the outer written pitches, pitches every distinct pitch class sounding, non-chord and missing the residue pitch classes, confidence matched/(matched+extra+missing), borrowed? for parallel-mode borrowing, secondary f or the target numeral of a secondary dominant, key the key-signature read against, fermata?, decorations the classified non-chord tones of the residue (music.notation.nonchord nonchord-tone tuples: PT, NT, APP, ESC, SUS, RET, ANT, PED, accented or not, with resolution ratio), and a Japanese message naming the quality, borrowing and residue." } ;

HELP: roman-cadence
{ $class-description "One detected cadence: kind perfect, imperfect, half, phrygian-half, deceptive or plagal (perfect, half, deceptive and plagal share music.notation.form-plan's cadence names), bar and beat of the target chord, from-label and to-label the two numerals, and a Japanese message." } ;

HELP: roman-analysis
{ $values { "score" "a score" }
    { "chords" "roman-chord tuples" } }
{ $description "Roman-numeral analysis against the score tonic and mode, following declared key changes bar by bar. The score is sliced at onset boundaries in written order (repeat sections contribute body plus last alternative once, jumps are not expanded, grace and cue notes do not sound), consecutive slices with the same spelled pitch-class set and bass merge within a bar, and each sonority is labelled by candidate matching: every root degree, root chromatic offset and quality template is scored, an unexplained non-chord tone costing most (4), a missing fifth least, with a prior preferring diatonic chords, then borrowed chords from the parallel mode (iv, flat-VI, flat-III, the Neapolitan N6), then applied-dominant shapes. A non-chord pitch whose motion classifies as a decoration of the candidate (music.notation.nonchord) costs 1 unaccented or 2 accented instead, so passing tones do not pull the label to a chord that merely contains them; an unresolved suspension or appoggiatura is named in the residue but earns no discount. An incomplete slice that is a subset of a neighbouring chord takes the neighbour's numeral, smoothing to a fixpoint with each slice moving at most once, so a row of rootless tonic slices between tonic chords reads as tonic throughout. Secondary dominants are a context pass: a chromatic major, dominant-seventh or diminished chord becomes V/x or vii/x only when the next chord is its resolution target; without the resolution it keeps its chromatic numeral. Rootless special chords are the same kind of pass, after Open Music Theory v2: an exact spelled degree-set pattern (It+6 flat-6/1/sharp-4, Fr+6 adding 2, Ger+6 adding flat-3) is an augmented-sixth chord only when the next distinct chord is dominant-function or a cadential 6/4 moving to V, its identity being the outward resolution of flat-6 and sharp-4; the german set between two tonic chords is instead CT+6, and a diminished-shaped set retaining the root of the tonic or dominant chord it stands between is CT°7, decorative function decided by the neighbours. A special shape without its context keeps its ordinary numeral and the message says why. Spelling separates Ger+6 from the enharmonic dominant seventh, and the message reports the augmented sixth as an exact ratio and cents under the score tuning-name (225/128, 977 cents triadic; 7/4, 969 septimal) against the seventh reading (16/9, 996; 25/14, 1004), which equal temperament identifies at 1000 cents. Spelling counts, so F-sharp and G-flat are different degrees. Transposing staves are read as written, against the written key." } ;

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
{ $description "Parse a progression such as \"I V vi IV\", \"ii7 V7 I\", \"N6 Ger+6 I64 V I\" or \"I CT°7 I\" into an accompaniment skeleton in the given key, four beats per chord. Case gives quality, figured bass gives inversion (6, 64, 65, 43, 42), suffixes give seventh qualities (7, M7, ø7, °7), augmented + and sus4/sus2, accidental prefixes give borrowed chords (flat-VI, iv), V/x or vii/x give secondary dominants, and It+6, Fr+6, Ger+6, CT+6, CT°7 (CTdim7, CT°7/V over the dominant) give the special qualities italian-sixth, french-sixth, german-sixth, common-tone-augmented-sixth and common-tone-diminished7 on their bass tone. Inversions become explicit chords with the bass tone first. roman>skeleton/beats takes the default chord length, and a token may carry its own as I:2." } ;

HELP: skeleton>roman-labels
{ $values { "skeleton" "an accompaniment skeleton" }
    { "tonic" "a pitch" } { "mode" "a mode name" }
    { "labels" "Roman numerals" } }
{ $description "Read a skeleton back as numerals in the given key, with the same candidate matching and context pass (secondary dominants, augmented-sixth and common-tone chords) as a score analysis, so analyze(parse(x)) = x for diatonic, borrowed, secondary and special progressions such as N6 Ger+6 I64 V I and I CT°7 I, the special labels needing their context in the progression as in a score. The bass is the chord root, or the first explicit pitch of an inverted explicit chord." } ;

HELP: augmented-sixth-ratio
{ $values { "tonic" "a pitch" } { "tuning" "a tuning table" }
    { "ratio" "the exact augmented-sixth ratio" } }
{ $description "The augmented sixth flat-6 -> sharp-4 of the key as an exact ratio under the given tonic and tuning table: 225/128 (977 cents) triadic and fifth-chain, 7/4 (969 cents) septimal, 966 cents meantone. Cents via ratio-cents. Compare enharmonic-seventh-ratio: equal temperament identifies the two intervals at 1000 cents, just intonation does not, so Ger+6 and the enharmonic V7 are different chords and spelling plus resolution decide which sounds." } ;

HELP: enharmonic-seventh-ratio
{ $values { "tonic" "a pitch" } { "tuning" "a tuning table" }
    { "ratio" "the exact minor-seventh ratio" } }
{ $description "The minor seventh flat-6 -> flat-7, the dominant-seventh reading of the augmented-sixth bass, as an exact ratio under the given tonic and tuning table: 16/9 (996 cents) triadic and fifth-chain, 25/14 (1004 cents) septimal, 1007 cents meantone. The quotient with augmented-sixth-ratio is the just-intonation distance between Ger+6 and the enharmonic V7." } ;

ARTICLE: "music.notation.roman"
"Factor Music Words: Roman-numeral analysis"
"The " { $vocab-link "music.notation.roman" }
" vocabulary reads a score's harmony as roles in its key: each sonority is labelled with a Roman numeral, figured bass, borrowing and secondary-dominant context, cadences are detected at phrase boundaries, and a progression string parses back into an accompaniment skeleton. Labelling is candidate matching with the residue named, not a verdict: non-chord tones, missing chord tones and confidence ride along in every tuple. The Markdown factor-music-check fence renders the bar-level progression and cadences beside the harmony findings."
{ $subsections roman-analysis roman-analysis/in-key
    roman-analysis/keys roman-cadences roman>progression
    roman-summary harmony-roman-summary roman>skeleton
    skeleton>roman-labels augmented-sixth-ratio
    enharmonic-seventh-ratio } ;

ABOUT: "music.notation.roman"
