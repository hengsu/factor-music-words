USING: help.markup help.syntax kernel music.notation.lilypond
       music.notation.model sequences ;
IN: music.notation.lilypond

HELP: >lilypond
{ $values { "x" "score, staff-group, staff, voice, bar, event, or events" }
    { "string" "LilyPond text" } }
{ $description "Renders the notation model as LilyPond text with absolute Dutch pitch names. Accidental display is LilyPond's job via \\key; forced and cautionary marks emit ! and ?. Staff groups emit \\new PianoStaff << ... >>, a score pickup emits \\partial in every staff, spacer rests emit s, cue notes print small (\\tweak font-size #-3), and ottava marks emit \\ottava #n before the start event and \\ottava #0 before the end event (which is outside the span), notes entered at sounding pitch. Bar key/meter/clef changes emit \\clef, \\key, \\time (in that order) at that bar, once per staff (the earliest voice reaching the bar emits them, other voices stay silent; conflicting values in one staff are an error, meter declarations conflicting across staves at one bar index are an error, and a meter declared in any one staff prints in every staff because meter is score-wide (bar indices must align)), and a change repeating the state in force is suppressed; a key declared at bar 0 becomes that staff initial key signature instead of a second \\key at the same moment (which LilyPond would discard), so a concert staff can declare its own key in a written-key score. A staff or staff-group name (named) emits instrumentName in a \\with block. A score header emits \\header { title/subtitle/composer/opus } and \\paper { ... } before the staves, each only when set (header strings escaped, paper contents raw); unset, output is unchanged. When the score asks for rest compression (score-compress-rests, set by part extraction), a whole-bar rest prints as a multi-measure rest R and consecutive ones merge into a counted R1*4; a key, meter or clef change or head jump sign prints before the run it starts, while a tail jump sign, any mark on the rest (tempo, rehearsal text), or the pickup bar breaks compression. A repeat-section whose alternatives are all empty renders as a plain \\repeat volta k with k the number of alternatives; non-empty alternatives render \\alternative. Jump signs render once per staff where declared: \\segnoMark \\default and \\codaMark \\default at the head of their bar, \\textEndMark \"Fine\"/\"To Coda\"/\"D.C. al Fine\" and the other instructions at the tail (LilyPond 2.24 commands). Text marks render as ^\\markup (above, also for placement f) or _\\markup (below), escaped. Tempo marks render as a \\tempo prefix for a metronome mark (\\tempo 4 = 72, dotted beat \\tempo 4. = 72) and rit./accel./a tempo markups; span ends print nothing. A mid-bar clef-change marker emits \\clef at its position, and the bar-head change back is not suppressed. A voice carrying staff-change markers makes its group name its staves (staff-<item path>-<index>) and emits \\change Staff at each marker; a group without cross-staff voices keeps unnamed staves, byte-identical to before. A voice stem slot (stem-up/stem-down) emits \\stemUp/\\stemDown at the voice head inside a cross-staff group, where a crossed voice meets the staff own voices. A voice carrying lyric marks is named voice-<item path>-<voice index> and each verse emits a \\new Lyrics \\lyricsto line after the staff voices (a standalone voice emits \\addlyrics per verse); the voice sets melismaBusyProperties to #'() so alignment is exactly the model: one token per pitched event, the syllable with -- for begin/middle hyphenation and __ for the extender, _ for a tied continuation or a note under an extender, \\skip 1 for other notes without a syllable in that verse, rests and grace notes taking no token, and repeat-sections mirroring into the lyric line with \\alternative. Quarter-tone spellings emit the Dutch ih/eh/isih/eseh suffixes. A transposing staff renders written pitch and written key with \\transposition <pitch> after the clef (the concert pitch of written middle C: bes for B-flat, f for F, ees for E-flat alto), so LilyPond MIDI also sounds concert; >lilypond-concert renders concert pitch instead. Exact ratios stay in the model and the sounding projection; >lilypond-cents annotates them on request (the written pitch deviation in written rendering)." } ;

HELP: pitch>lilypond
{ $values { "pitch" "a pitch" } { "string" "absolute LilyPond name" } }
{ $description "Absolute Dutch pitch name with octave marks: fis', ees', bes, cisis', geses', and quarter tones cih', ceh', cisih', ceseh'." } ;

HELP: >lilypond-cents
{ $values { "x" "score, staff-group, staff, voice, bar, event, or events" }
    { "string" "LilyPond text with cents markups" } }
{ $description ">lilypond plus a cents annotation on every note whose exact ratio deviates from its equal-tempered spelling by strictly more than the default threshold of 5 cents: e'4^\\markup { \"-14¢\" } for the just major third. The sign is the deviation's (positive is sharper than spelled, pitch-cents-deviation), rounded to the nearest cent. Chord heads are named by letter in one markup after the duration (LilyPond drops text scripts on chord heads), grace notes annotate inside the grace braces, rests never do, and a quarter-tone spelling (+0.184 cents by construction) does not annotate. The plain >lilypond output is byte-identical with the annotation off." } ;

HELP: >lilypond-cents-with
{ $values { "x" "score, staff-group, staff, voice, bar, event, or events" }
    { "threshold" "non-negative cents threshold" }
    { "string" "LilyPond text with cents markups" } }
{ $description ">lilypond-cents with an explicit threshold in cents; a note annotates when its deviation is strictly greater than the threshold." } ;

HELP: >lilypond-concert
{ $values { "x" "score, staff-group, staff, voice, bar, event, or events" }
    { "string" "LilyPond text at concert pitch" } }
{ $description ">lilypond at concert pitch: each transposing staff's note spellings and key signatures (initial and changes, tonic transposed, mode kept) shift by its interval and no \\transposition is emitted; concert staves are unchanged. A standalone voice, bar or event has no staff transposition and renders as written. >lilypond-concert-cents and >lilypond-concert-cents-with annotate the concert pitch deviation." } ;

ARTICLE: "music.notation.lilypond" "Factor Music Words: LilyPond projection"
"The " { $vocab-link "music.notation.lilypond" } " vocabulary is the engraving projection of the notation model. Output is text, so it diffs and string-compares in tests; compiling it needs a LilyPond installation, which this project does not bundle."
{ $subsections >lilypond >lilypond-concert >lilypond-cents >lilypond-cents-with pitch>lilypond } ;

ABOUT: "music.notation.lilypond"
