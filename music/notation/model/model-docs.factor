USING: help.markup help.syntax kernel math music.notation.model
       sequences ;
IN: music.notation.model

HELP: pitch
{ $class-description "A pitch triple { step, semi, ratio }: diatonic index (C4 = 28), chromatic position relative to C4 = 0, and exact just-intonation ratio relative to C4 = 1. semi is a multiple of 1/2: a half-integer semi is a quarter-tone spelling (C half-sharp is step 28, semi 1/2). Spelling drives engraving, ratio drives sounding." } ;

HELP: interval
{ $class-description "An interval triple { dstep, dsemi, ratio }, the difference of two pitches. Pitches form an affine space over the interval group." } ;

HELP: transpose
{ $values { "p" "a pitch" } { "iv" "an interval" }
    { "pitch'" "the transposed pitch" } }
{ $description "Transposes a pitch by an interval, componentwise: steps and semis add, ratios multiply. B4 up a fifth is F#5; the alter is derived, never stored." } ;

HELP: compose
{ $values { "iv1" "an interval" } { "iv2" "an interval" }
    { "interval'" "the composed interval" } }
{ $description "Composes two intervals. A major third plus a minor third is a fifth, ratios included." } ;

HELP: pitch-interval
{ $values { "p1" "a pitch" } { "p2" "a pitch" }
    { "interval" "p1 minus p2 as an interval" } }
{ $description "The interval from p2 to p1. Enharmonic spellings differ by a comma in just intonation, so this is not the identity for F# to Gb." } ;

HELP: pitch-alter
{ $values { "pitch" "a pitch" } { "alter" "semitones from the natural" } }
{ $description "Derives the accidental: semi minus the natural chromatic position of the step. Sharp is 1, flat is -1, half-sharp is 1/2, three-quarter-flat is -3/2." } ;

HELP: pitch-cents-deviation
{ $values { "p" "a pitch" } { "cents" "deviation from the spelling" } }
{ $description "How far the exact ratio sits from the equal-tempered pitch the spelling names (12-TET, or 24-TET for a quarter-tone spelling), in cents; positive is sharper than spelled. Beyond about 50 cents suggests a spelling/ratio mismatch." } ;

HELP: spans-valid?
{ $values { "events" "a sequence of events" } { "?" "a boolean" } }
{ $description "Checks span marks (slur, hairpin, beam, pedal, ottava) balance by per-kind open counts; slurs and hairpins normally cross, so a single stack would reject correct music. A dynamic mark closes an open hairpin." } ;

HELP: bar-total
{ $values { "bar" "a bar" } { "duration" "real time in whole-note units" } }
{ $description "Total real duration of a bar: tuplet scaling applied, grace notes excluded. Compare against the time signature to validate." } ;

HELP: key-signature
{ $class-description "A key signature: tonic spelling (a pitch, letter and alter only) plus mode name. The score carries the initial one; a mid-score change sits in the attributes of the bar where it takes effect under the \"key\" key (bar-key reads it, bar-with-key sets it). key-fifths derives the sharps/flats count. It does not move the tonic or re-resolve ratios." } ;

HELP: bar-key
{ $values { "bar" "a bar" } { "key/f" "key change at this bar, or f" } }
{ $description "The key-signature change taking effect at this bar, or f. bar-with-key sets it on a clone." } ;

HELP: bar-time
{ $values { "bar" "a bar" }
    { "time/f" "meter change { beats beat-type }, or f" } }
{ $description "The meter change taking effect at this bar, or f. Meter is score-wide. bar-with-time sets it on a clone, validating the pair (see valid-time-signature?)." } ;

HELP: bar-clef
{ $values { "bar" "a bar" } { "clef/f" "clef change name, or f" } }
{ $description "The clef change taking effect at this bar, or f. Clef is per staff. bar-with-clef sets it on a clone." } ;

HELP: bar-jump-markers
{ $values { "bar" "a bar" } { "kinds" "jump sign kind strings" } }
{ $description "The D.C./D.S./Coda/Fine sign kinds declared on a bar, in authored order, from its jumps attribute: segno and coda head the bar, fine, to-coda and the four instructions (dc-al-fine, dc-al-coda, ds-al-fine, ds-al-coda) tail it. bar-with-jump-marker adds one (kind checked against jump-kinds); voice-jump-markers, voices-jump-markers and score-jump-markers collect { kind bar } declarations, identical declarations across voices merging." } ;

HELP: jump-performance-plan
{ $values { "markers" "{ kind bar } declaration pairs" }
    { "bar-count" "number of bars" }
    { "entries" "{ bar-index repeats? } in playing order" } }
{ $description "The performed bar sequence for a jump structure. With no instruction, written order with repeats taken. With one, play to the instruction bar, jump back once to the start (D.C.) or the segno (D.S.), then to Fine (stop) or To Coda and on to the coda section. repeats? is f only on the jumped-back pass: internal repeat-sections are not re-taken there (volta body plus last ending, plain repeat body once), while coda repeats are taken. Throws on several instructions, a duplicated sign the instruction uses, a missing target, or a target outside the repeated section; unused signs are inert. voice-performance-plan, voices-performance-plan, staff-performance-plan and score-performance-plan apply it to voices (declarations merged, longest voice sets the bar count, voices assumed bar-aligned)." } ;

HELP: valid-time-signature?
{ $values { "time" "a { beats beat-type } pair" } { "?" "a boolean" } }
{ $description "True when beats is an integer in 1..255 and beat-type is a power of two up to 64." } ;

HELP: effective-bar-times
{ $values { "voice" "a voice-part" }
    { "initial-time" "meter in force at bar 0, or f" }
    { "times" "meter in force at each bar" } }
{ $description "The meter in force at each bar: initial-time, replaced from any bar carrying a time change on. Entries are f while no meter is known yet." } ;

HELP: voice-bars-valid?
{ $values { "voice" "a voice-part" }
    { "initial-time" "meter in force at bar 0, or f" }
    { "partial" "pickup duration, or f" } { "?" "a boolean" } }
{ $description "Strict bar validation against the meter: each bar total equals the meter in force at that bar (see effective-bar-times), except a pickup first bar, which must equal partial. Bars before any known meter are unchecked. A deliberately incomplete final bar or a repeat bar (whose total counts one pass) can fail; compare voice-bar-totals with effective-bar-times to inspect." } ;

HELP: score-bars-valid?
{ $values { "score" "a score" } { "?" "a boolean" } }
{ $description "voice-bars-valid? for every voice of the score, using its time and partial slots." } ;

HELP: score-voices
{ $values { "score" "a score" } { "voices" "all voices, in order" } }
{ $description "Every voice of a score with staff groups flattened." } ;

HELP: staff-group
{ $class-description "A bundle of staves engraving as one unit, e.g. kind PianoStaff for a grand staff, and one part in interchange (MusicXML: one part with several staves). A score's staves sequence may mix staff, staff-group and ensemble-group values; The score tuple carries the pickup (partial), the initial meter (time), and the header slots title/composer/opus/paper (strings or f; paper is raw LilyPond paper-block contents)." } ;

HELP: ensemble-group
{ $class-description "A staff-group subclass bundling parts into one engraved system -- a string quartet under one bracket, orchestra sections nested inside the whole -- while each part inside stays its own part in interchange (MusicXML part-group around separate score-parts). kind is the LilyPond context (StaffGroup connects barlines, ChoirStaff does not), delimiter is bracket, brace or f, barline? whether barlines connect, and name the group name (part extraction by section, a bold LilyPond section label clear of the part names, MusicXML group-name). Authoring words are bracket-group, brace-group, choir-group and make-ensemble-group in music.notation. Flattening traversals treat it as a staff-group; projections that care about part identity check ensemble-group? first." } ;

HELP: spacer-event?
{ $values { "event" "an event" } { "?" "a boolean" } }
{ $description "True for a spacer rest: occupies time, prints nothing. It closes bars that grace notes stole time from and stands in for colliding rests in delayed voices." } ;

HELP: voice-events
{ $values { "voice" "a voice-part" } { "events" "flat event sequence" } }
{ $description "All events of a voice with bars concatenated." } ;

HELP: validation-issue
{ $class-description "One finding from validate-events, validate-voice or validate-score: severity is \"error\" or \"warning\", kind a stable string tag such as \"unbalanced-span\", voice and bar are 0-based indices or f when not applicable, and message is human-readable detail." } ;

HELP: validate-score
{ $values { "score" "a score" } { "issues" "validation-issue sequence" } }
{ $description "Structured validation report for a score: per-voice checks with voice indices filled in, plus header checks and conflicting declarations (meter score-wide, key and clef per staff). Errors are what cannot engrave or sound as written: unbalanced spans, bar totals against the meter (pickup first bar and a final bar completing the pickup excepted, repeat-containing bars unchecked), conflicting key/meter/clef declarations at one bar, ties to a different pitch or to nothing, empty repeat body or alternatives, invalid key/meter/clef/partial/duration/ratio values, a staff-change target outside the voice\u0027s staff group, an invalid transposition interval or one conflicting with an enclosing staff-group, an invalid ensemble group (delimiter, barline? or fewer than two items), an invalid lyric syllable, a lyric on a rest or chord head, two syllables of one verse on one event, and a jump structure that cannot be performed (duplicated sign, several D.C./D.S. instructions, missing or misplaced segno/fine/to-coda/coda target, jump marker inside events). Warnings engrave and sound but are probably unintended: a ratio more than 50 cents from its spelling, a nonstandard duration, an alter outside -2..2 or not a multiple of 1/2, an unknown mark kind, an empty volta ending among non-empty ones, a degenerate repeat, an enharmonically respelled tie, a jump sign no instruction uses, bars that never play under a jump instruction, and a lyric on a grace note (LilyPond and ABC lyric lines drop it). A pedal span may stay open to the end of its voice (sempre Ped.; the MIDI layer releases it there), while a stray pedal-end is an unbalanced-span error. Spans are checked in authored order, ties in played order with repeats expanded and D.C./D.S. jumps followed (internal repeats not re-taken on the jumped-back pass). Jump declarations merge across voices, so a sign declared in one voice satisfies an instruction in another. Issues are deduplicated and sorted by voice and bar. validation-errors, validation-warnings and validation-ok? filter the report. The strict boolean predicates spans-valid?, voice-bars-valid? and score-bars-valid? remain, without the report's final-bar and repeat-bar exceptions." } ;

HELP: validate-voice
{ $values { "voice" "a voice-part" }
    { "initial-time" "meter in force at bar 0, or f" }
    { "partial" "pickup duration, or f" }
    { "issues" "validation-issue sequence" } }
{ $description "The per-voice part of validate-score, against the meter in force and pickup partial. Issue voice indices are f; validate-score fills them in." } ;

HELP: validate-events
{ $values { "events" "a sequence of events" }
    { "issues" "validation-issue sequence" } }
{ $description "Span, tie, pitch, duration, mark and repeat checks over a flat event sequence, with bar f in every issue. No meter or bar checks." } ;

HELP: validation-ok?
{ $values { "issues" "a validation report" } { "?" "a boolean" } }
{ $description "True when the report has no errors; warnings may remain. validation-errors and validation-warnings split a report by severity." } ;

HELP: marks-span-balanced?
{ $values { "marks" "a sequence of marks" } { "?" "a boolean" } }
{ $description "True when span marks balance relative to this sequence alone: no end without a start and nothing left open, a dynamic closing an open hairpin. A span opened before the sequence and closed inside it is not balanced here, which is the check fold-repeats applies to a candidate block. span-open-counts gives the per-family open counts after a mark sequence, stray ends flooring at zero." } ;

HELP: lyric-syllable
{ $class-description "One lyric syllable, carried as the value of a mark of kind \"lyric\" on a note-event or chord-event (never a chord head or rest): verse (positive integer), text (plain syllable string), syllabic (\"single\", \"begin\", \"middle\" or \"end\", the MusicXML values), and extend (boolean melisma extender). Lyrics are a mark kind rather than a dedicated event slot so transforms that carry marks carry syllables with their notes, and several verses are several marks on one event. make-lyric-mark builds a validated mark; valid-lyric-syllable? checks a value; lyric-marks and event-lyric-marks select them." } ;

HELP: parse-lyric-text
{ $values { "string" "authoring syllable string" }
    { "text" "plain syllable text" }
    { "syllabic" "single, begin, middle or end" }
    { "extend" "extender boolean" } }
{ $description "Parses the authoring conventions: a trailing - is begin, a leading - end, both middle, and a trailing _ after any hyphen the melisma extender (\"a-\", \"-men\", \"-a-_\", \"la_\"). lyric-syllable>text is the exact inverse. An empty text part throws." } ;

HELP: voice-lyric-verses
{ $values { "voice" "a voice-part" }
    { "verses" "ascending verse numbers, each once" } }
{ $description "Verses present in a voice, from valid lyric syllables on note and chord events (tuplets and repeat bodies/alternatives included). Projections emit one lyric line per verse in this order." } ;


HELP: staff
{ $class-description "A staff: clef name, voices, and transposition (f for a concert staff, or an interval triple taking written pitch to concert pitch). Pitches and the score key are stored as written; sounding projections apply the interval, engraving declares it. A staff-group transposition is inherited by staves inside it that declare none; a different declaration inside is a conflict (validate-score error, projections throw), redeclaring the same interval is harmless. A cross-staff voice keeps its home staff's transposition." } ;

HELP: valid-transposition?
{ $values { "interval" "an interval" } { "?" "a boolean" } }
{ $description "True when interval can be a transposition: integer dstep, dsemi a multiple of 1/2, the alter of written C transposed by it within -2..2, and a positive ratio within 50 cents of the spelling. check-transposition throws otherwise; transposition=? compares componentwise, f equalling only f." } ;

HELP: concert-pitch
{ $values { "pitch" "a written pitch" }
    { "interval" "a transposition interval, or f" }
    { "pitch'" "the concert pitch" } }
{ $description "Written pitch to concert pitch under a transposition interval (f is the identity). Spelling and ratio move together, so comma deviation from the tuning table is preserved, not re-resolved. concert-key does the same for a key signature: tonic spelling transposes, mode is unchanged, fifths follow (written D major on a B-flat staff is concert C major). The authored score key is the written key." } ;

HELP: score-staff-transpositions
{ $values { "score" "a score" }
    { "pairs" "{ { staff interval/f } ... }" } }
{ $description "Effective transposition of every staff, flattened in score order with group declarations inherited inward; throws on a conflicting declaration. score-voice-transpositions is the same per voice in score-voices order, and uniform-transposition returns { interval/f uniform? } for the one interval every staff shares (all f counts as uniform f)." } ;

ARTICLE: "music.notation.model" "Factor Music Words: notation model"
"The " { $vocab-link "music.notation.model" } " vocabulary is the canonical score model for the notation DSL: score, staff, staff-group, ensemble-group, voice-part, bar, events (note-event, chord-event, rest-event, tuplet-group, repeat-section), note-head, mark, pitch, and interval. Authoring quotations execute into these tuples; " { $vocab-link "music.notation.lilypond" } " and " { $vocab-link "music.notation.sounding" } " are projections out of them. Nothing here knows about a rendering target."
{ $subsections pitch interval transpose compose pitch-interval pitch-alter pitch-cents-deviation spans-valid? bar-total key-signature bar-key bar-time bar-clef bar-jump-markers jump-performance-plan valid-time-signature? effective-bar-times voice-bars-valid? score-bars-valid? score-voices staff-group ensemble-group spacer-event? voice-events validation-issue validate-score validate-voice validate-events validation-ok? marks-span-balanced? lyric-syllable parse-lyric-text voice-lyric-verses valid-rehearsal-value? auto-rehearsal-label valid-notehead? staff valid-transposition? concert-pitch score-staff-transpositions } ;

ABOUT: "music.notation.model"

HELP: valid-rehearsal-value?
{ $values { "value" "a rehearsal mark value" } { "?" "whether it is valid" } }
{ $description "A rehearsal mark (kind \\\"rehearsal\\\", on a note, chord or rest event, never a chord head) carries f for the automatic label sequence, a non-empty string for a letter or free label, or a positive integer for a numbered mark. rehearsal-label reads the printed label of an explicit value (f for automatic). Authoring words are rehearsal and rehearsal-mark in music.notation." } ;

HELP: auto-rehearsal-label
{ $values { "n" "0-based index in the automatic sequence" } { "string" "the label" } }
{ $description "The automatic rehearsal label by index: A..Z, then AA, AB, ... Projections that need explicit text (MusicXML, ABC) compute it; LilyPond uses \\mark \\default." } ;

HELP: valid-notehead?
{ $values { "value" "a notehead mark value" } { "?" "whether it is valid" } }
{ $description "A notehead mark (kind \\\"notehead\\\", on a note event or a chord head, never the chord event or a rest) carries one of notehead-kinds: \\\"normal\\\", \\\"x\\\", \\\"diamond\\\" or \\\"harmonic\\\". The sounding pitch is unchanged whatever the head. The authoring word is notehead in music.notation." } ;
