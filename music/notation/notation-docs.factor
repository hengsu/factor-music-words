USING: help.markup help.syntax kernel music.notation
       music.notation.model sequences ;
IN: music.notation

HELP: cmn
{ $values { "quot" "an authoring quotation" }
    { "events" "normalized events" } }
{ $description "Collects comma-separated events from quot and normalizes: bare pitches become notes, and events without an explicit duration inherit the most recent one (initially a quarter), scoped through nested groups." } ;

HELP: cmn-raw
{ $values { "quot" "an authoring quotation" } { "seq" "raw items" } }
{ $description "Collects comma-separated items without normalization, for chord contents and tuplet bodies that an outer cmn or voice will normalize." } ;

HELP: normalize
{ $values { "events" "raw events" } { "events'" "normalized events" } }
{ $description "Duration inheritance and bare-pitch promotion over an event sequence." } ;

HELP: voice
{ $values { "quot" "an authoring quotation" }
    { "voice-part" "a voice of bars" } }
{ $description "Collects and normalizes like cmn, then folds barline markers into bars." } ;

HELP: chord
{ $values { "seq" "pitches or marked notes" }
    { "chord-event" "a chord sharing one duration" } }
{ $description "Builds a chord from collected pitches; marks such as tie stay on the individual note-head." } ;

HELP: triplet
{ $values { "seq" "events" } { "tuplet-group" "a 3/2 tuplet" } }
{ $description "Wraps events as a triplet: notated durations unchanged, real time scaled by 2/3." } ;

HELP: repeat-volta
{ $values { "body" "body quotation" } { "alt1" "first ending" }
    { "alt2" "second ending" } { "repeat-section" "a repeat" } }
{ $description "A repeat with two volta endings. Engraving emits the repeat sign; sounding expands body+ending twice." } ;

HELP: dur
{ $values { "event" "a pitch or event" }
    { "duration" "fraction of a whole note" }
    { "event'" "the event with that duration" } }
{ $description "Sets an arbitrary duration for values the letter words w h q e s (and dotted forms) do not cover: c4 1/32 dur , is a 32nd note. The name collides with music's dur if both vocabularies are imported unqualified." } ;

HELP: repeat-times
{ $values { "body" "body quotation" } { "n" "playing count" }
    { "repeat-section" "a plain repeat" } }
{ $description "A plain repeat of any count: [ c4 q , barline , d4 q , ] 3 repeat-times , plays the body three times, encoded as n empty alternatives (repeat-twice is the count-2 case). Barlines inside the body separate its bars." } ;

HELP: repeat-endings
{ $values { "body" "body quotation" }
    { "alternatives" "sequence of ending quotations" }
    { "repeat-section" "a volta repeat" } }
{ $description "The general volta repeat: one ending quotation per playing, e.g. [ c4 q , ] { [ d4 q , ] [ e4 q , ] [ f4 q , ] } repeat-endings , . repeat-volta is the two-ending case." } ;

HELP: key-change
{ $values { "tonic" "tonic pitch (spelling only)" }
    { "mode" "mode name string" } { "marker" "a marker" } }
{ $description "Declares a new key signature from the bar it heads: a3 \"major\" key-change , at a bar boundary (start of the stream or right after barline; mid-bar is an error). voice folds it into that bar's attributes. Engraving and accidental display follow the new signature from that bar on; pitch ratios and the tonic/tuning context are untouched, since a key-signature change is a notation event, not a tonic shift. key-change-at sets the same on an already-built voice by bar index." } ;

HELP: time-change
{ $values { "beats" "beats per bar" }
    { "beat-type" "beat unit: 2, 4, 8, ..." }
    { "marker" "a marker" } }
{ $description "Declares a new meter from the bar it heads: 3 4 time-change , at a bar boundary (mid-bar or trailing is an error). voice folds it into that bar's attributes. Meter is score-wide: voices declaring a change at the same bar must agree; LilyPond prints \\time once per staff, MusicXML writes attributes/time, and MIDI writes a time-signature meta event at that tick. Bar totals are not re-checked by authoring; see voice-bars-valid? and score-bars-valid? in music.notation.model. time-change-at sets the same on an already-built voice by bar index." } ;

HELP: clef-change
{ $values { "clef" "clef name string" } { "marker" "a marker" } }
{ $description "Declares a new clef for this staff. At a bar boundary (\"bass\" clef-change , right after barline or at the stream head) it heads the bar and folds into the bar attributes; inside a bar it stays in the event sequence at its position, a mid-bar clef change (g3 s , \"treble\" clef-change , g4 s ,), declared in one voice of the staff. Clef is per staff: other staves keep theirs and voices of one staff must agree at a bar. Any non-empty name is stored; LilyPond passes it through as \\clef, MusicXML knows treble/bass/alto/tenor/soprano/mezzo-soprano/baritone and errors on others, MIDI ignores clef. clef-change-at sets the same on an already-built voice by bar index, and clef-change-at-event inserts a mid-bar change before a given event of a given bar." } ;

HELP: staff-change
{ $values { "staff" "target staff index (0-based, within the staff group)" }
    { "marker" "a marker" } }
{ $description "Moves this voice to another staff of its staff group from that point on (cross-staff voice): 1 staff-change , engraves the following events on the group's second staff, 0 staff-change , moves back. The voice stays one voice -- sounding, ties and spans continue across the move -- and the marker may stand anywhere in the stream, at a bar head or mid-bar. The target must exist in the group (validate-score checks; projections throw). A following clef-change applies to the staff the voice is then on. LilyPond names the group's staves and emits \\change Staff; MusicXML writes the staff number on each note; ABC, which has no staff identity, renders the target staff's clef following the voice. staff-change-at-event inserts the marker into a built voice by bar and event index." } ;

HELP: segno
{ $values { "marker" "a marker" } }
{ $description "Jump signs are stream markers folded into the attributes of their bar, like key-change. segno and coda head their bar (barline , segno , d4 q , ...); fine, to-coda and the instructions dc-al-fine, dc-al-coda, ds-al-fine, ds-al-coda tail theirs (c4 q , fine , barline , ... , g4 q , dc-al-fine ,), and a tail sign right after a barline tails the bar before it. One instruction per score: sounding and MIDI play to the instruction, jump back once to the start (D.C.) or the segno (D.S.), stop after Fine or jump to the coda sign at To Coda, and do not re-take internal repeats on the jumped-back pass (a volta repeat plays body plus last ending; coda repeats are taken). Signs may be declared in any or all voices; identical declarations merge and the plan governs every voice, assumed bar-aligned. LilyPond prints \\segnoMark/\\codaMark and \\textEndMark text once per staff; MusicXML writes segno/coda direction-types and words with a sound element (dacapo/dalsegno/tocoda/fine). jump-marker-at declares a sign on a built voice by bar index and kind string. validate-score reports missing, duplicated or misplaced targets as errors and unused signs or unplayed bars as warnings." } ;

HELP: coda
{ $values { "marker" "a marker" } }
{ $description "The coda sign, heading its bar; see segno." } ;

HELP: fine
{ $values { "marker" "a marker" } }
{ $description "Fine, tailing its bar; see segno." } ;

HELP: to-coda
{ $values { "marker" "a marker" } }
{ $description "To Coda, tailing its bar; see segno." } ;

HELP: dc-al-fine
{ $values { "marker" "a marker" } }
{ $description "D.C. al Fine instruction, tailing its bar; see segno. dc-al-coda, ds-al-fine and ds-al-coda are the other instructions." } ;

HELP: score-title
{ $values { "score" "a score" } { "title" "title string" }
    { "score'" "the headed score" } }
{ $description "Sets the score title on a clone. LilyPond emits it in \\header, MusicXML as work-title and movement-title; unset emits nothing. score-composer and score-opus are the same shape (\\header composer/opus; MusicXML creator type composer and work-number)." } ;

HELP: score-subtitle
{ $values { "score" "a score" } { "subtitle" "subtitle string" }
    { "score'" "the headed score" } }
{ $description "Sets the score subtitle on a clone: \\header subtitle in LilyPond, a second T: line in ABC. Part extraction puts the part name here. No MusicXML counterpart." } ;

HELP: score-compress-rests
{ $values { "score" "a score" }
    { "score'" "the score with rest compression on" } }
{ $description "Asks the LilyPond projection to merge consecutive whole-bar rests into counted multi-measure rests (R1*4) on a clone. Part extraction sets it; the model bars stay one rest per bar, so sounding, MIDI and the other projections are unaffected. A key, meter or clef change or head jump sign prints before the run it starts; a tail jump sign, any mark on the rest (tempo, a rehearsal mark), or the pickup bar breaks compression." } ;

HELP: named
{ $values { "item" "a staff or staff-group" }
    { "name" "part name string" }
    { "item'" "the named item" } }
{ $description "Declares the name of a staff, staff-group or ensemble-group on a clone: [ c4 q , ] voice 1array treble-staff \"Soprano\" named. A part name prints as the instrument name (LilyPond instrumentName, MusicXML part-name, ABC name= on the V: line); an ensemble group name is the section name (a bold section label in LilyPond, clear of the part names; the MusicXML group-name; dropped with the grouping in ABC). Either is how part extraction (music.notation.parts extract-part/named) finds the part or section." } ;

HELP: score-composer
{ $values { "score" "a score" } { "composer" "composer string" }
    { "score'" "the headed score" } }
{ $description "Sets the score composer on a clone: \\header composer in LilyPond, identification creator type composer in MusicXML." } ;

HELP: score-opus
{ $values { "score" "a score" } { "opus" "opus string" }
    { "score'" "the headed score" } }
{ $description "Sets the score opus on a clone: \\header opus in LilyPond, work-number in MusicXML (the MusicXML opus element is a link, not text)." } ;

HELP: score-paper
{ $values { "score" "a score" }
    { "paper" "raw LilyPond paper-block contents" }
    { "score'" "the headed score" } }
{ $description "Sets raw LilyPond paper-block contents on a clone, passed through verbatim inside \\paper { ... } (trusted text, not escaped), e.g. #(set-paper-size \"a4\"). No MusicXML or MIDI counterpart." } ;

HELP: barline
{ $values { "barline-marker" "a marker" } }
{ $description "Marks a barline in the flat authoring stream; voice folds markers into bar containers. Duration inheritance does not reset here." } ;

HELP: fingering
{ $values { "event" "an event" } { "n" "finger number" }
    { "event'" "the marked event" } }
{ $description "Attaches a fingering mark." } ;

HELP: spacer
{ $values { "rest-event" "an invisible rest" } }
{ $description "A spacer rest: occupies time, prints nothing (LilyPond s). Duration modifiers and inheritance apply as for r. Put one after end-of-bar grace notes to repay the time they stole, so the bar is full and sounding onsets do not drift; delayed canon voices use spacers so printed rests do not collide." } ;

HELP: piano-staff
{ $values { "staves" "a sequence of staves" }
    { "staff-group" "a grand-staff group" } }
{ $description "Groups staves into a piano grand staff, engraved as one unit with a brace and one part in interchange. A score's staves sequence may mix staff, staff-group and ensemble-group values; make-staff-group builds other plain group kinds." } ;

HELP: bracket-group
{ $values { "items" "staves and staff-groups" }
    { "ensemble-group" "a bracketed ensemble group" } }
{ $description "Bundles parts into one engraved system under a bracket with connected barlines (the string-quartet form), each part staying its own part in interchange: LilyPond StaffGroup with a bracket delimiter, MusicXML part-group around separate score-parts. Items may themselves be ensemble groups (orchestra sections inside the whole) or plain staff-groups (a piano grand staff is one part inside). named declares the group name for section extraction, engraved as a bold section label in LilyPond and written as the MusicXML group-name (ABC drops the grouping and the section name with it; emit writes the name back); transposing inherits inward. brace-group is the brace form, choir-group bracket without connected barlines, and make-ensemble-group ( items delimiter barline? -- ensemble-group ) the general form with delimiter bracket, brace or f. At least two items are required." } ;

HELP: brace-group
{ $values { "items" "staves and staff-groups" }
    { "ensemble-group" "a braced ensemble group" } }
{ $description "bracket-group with a brace delimiter; see bracket-group." } ;

HELP: choir-group
{ $values { "items" "staves and staff-groups" }
    { "ensemble-group" "a choir ensemble group" } }
{ $description "bracket-group without connected barlines (LilyPond ChoirStaff, MusicXML group-barline no), the hymn/choir form; see bracket-group." } ;

HELP: make-ensemble-group
{ $values { "items" "staves and staff-groups" }
    { "delimiter" "bracket, brace or f" }
    { "barline?" "whether barlines connect" }
    { "ensemble-group" "the ensemble group" } }
{ $description "The general ensemble-group constructor; see bracket-group. Throws on an invalid delimiter, a non-boolean barline?, or fewer than two items." } ;

HELP: pickup
{ $values { "score" "a score" }
    { "duration" "pickup length, fraction of a whole note" }
    { "score'" "the score with an anacrusis" } }
{ $description "Declares a pickup (anacrusis): the first bar lasts duration instead of a full bar. Engraving emits \\partial in every staff, so bar numbering starts at the first full bar." } ;

HELP: ottava-start
{ $values { "event" "an event" } { "n" "ottava level: 1 = 8va, -1 = 8vb, 2 = 15ma" }
    { "event'" "the marked event" } }
{ $description "Starts an ottava span on this event. The model pitch stays the sounding pitch; engraving shifts the display (8va is written an octave lower). ottava-up and ottava-down are levels 1 and -1. A second ottava-start inside an open span changes the level; each start needs its own ottava-end." } ;

HELP: ottava-end
{ $values { "event" "an event" } { "event'" "the marked event" } }
{ $description "Ends an ottava span: this event is outside the span, engraved at pitch. Sounding is unaffected by ottava marks either way." } ;

HELP: <score>
{ $values { "staves" "a sequence of staves and staff-groups" } { "score" "a score" } }
{ $description "A score with defaults: C major, triadic tuning, A4 = 440, 4/4, no pickup. Adjust with the score slot writers >>tonic, >>mode, >>tuning-name, >>reference, >>time, >>partial, >>title, >>subtitle, >>composer, >>opus, >>paper, >>compress-rests?, declare a pickup with pickup, or set the header with score-title, score-subtitle, score-composer, score-opus, score-paper." } ;

HELP: text-above
{ $values { "event" "an event" } { "string" "the text" }
    { "event'" "the marked event" } }
{ $description "Attaches free text above the staff: c4 q \"dolce\" text-above , . The model stores the plain string and the placement; LilyPond renders ^\\markup and MusicXML a direction/words with placement above, both escaping the text. text-below is the same below the staff (_\\markup, placement below). The string must be non-empty. A hand-built text mark with placement f renders above." } ;

HELP: text-below
{ $values { "event" "an event" } { "string" "the text" }
    { "event'" "the marked event" } }
{ $description "Attaches free text below the staff; see text-above." } ;

HELP: lyric
{ $values { "event" "a pitch, note or chord" }
    { "string" "syllable with conventions" }
    { "event'" "the marked event" } }
{ $description "Attaches a verse-1 lyric syllable: c4 q \"a-\" lyric , d4 \"-men\" lyric , . A trailing - is syllabic begin, a leading - end, both middle, and a trailing _ the melisma extender (\"la_\"); see parse-lyric-text in music.notation.model. Writing a verse the event already carries replaces that verse. A lyric on a rest throws; a lyric written on a chord head moves to the chord event. lyric-verse takes a verse number first (2 \"b-\" lyric-verse), and lyric-extend adds the extender to the most recent syllable, the word form of the trailing _." } ;

HELP: lyric-verse
{ $values { "event" "a pitch, note or chord" }
    { "verse" "positive verse number" }
    { "string" "syllable with conventions" }
    { "event'" "the marked event" } }
{ $description "lyric for an explicit verse; see lyric." } ;

HELP: lyric-extend
{ $values { "event" "an event with a lyric syllable" }
    { "event'" "the marked event" } }
{ $description "Sets the melisma extender on the most recently written syllable of the event; throws when there is none. See lyric." } ;

HELP: lyric-line
{ $values { "voice" "a voice-part" }
    { "syllables" "sequence of syllable strings" }
    { "voice'" "the voice with verse 1 assigned" } }
{ $description "Assigns syllables (lyric conventions) to the notes of a voice in authored order, skipping rests, spacer rests, grace notes, markers and tied continuations; a bare \"_\" entry consumes one note without a syllable (untied melisma continuation, the previous syllable carrying the extender); tuplets walk through and a repeat-section walks body then alternatives. Fewer syllables than notes leaves the rest untouched; more syllables than assignable notes, or a target already carrying that verse, throws. lyric-line-verse takes the verse number. The original voice is not mutated." } ;

HELP: lyric-line-verse
{ $values { "voice" "a voice-part" }
    { "verse" "positive verse number" }
    { "syllables" "sequence of syllable strings" }
    { "voice'" "the voice with that verse assigned" } }
{ $description "lyric-line for an explicit verse; see lyric-line." } ;


HELP: transposing
{ $values { "item" "a staff or staff-group" }
    { "interval" "written-to-concert interval" }
    { "item'" "the transposing item" } }
{ $description "Declares a transposing instrument on a staff or staff-group (clone; the original is not mutated): [ d5 q , ] voice 1array treble-staff b-flat-transposition transposing. Pitches and the score key stay as written (the authored key is the written key); sounding and MIDI apply the interval, LilyPond emits \\transposition (or renders concert pitch with >lilypond-concert), MusicXML writes attributes/transpose, ABC writes transpose= on the V: line. On a group every staff inside inherits it; a staff inside may redeclare the same interval, not a different one. The interval is validated (valid-transposition?)." } ;

HELP: b-flat-transposition
{ $values { "interval" "{ -1 -2 9/10 }" } }
{ $description "B-flat clarinet/trumpet: written C sounds B-flat below. The ratio is the minor tone down 9/10, chosen for the default triadic tuning table (degree 2 is 10/9), so a written D-major scale resolved under a D tonic sounds as exact C-major triadic ratios. The fifth-chain major tone is -1 -2 8/9 interval boa and the harmonic seventh -1 -2 7/8 interval boa, declared explicitly with transposing. Other presets: a-transposition {-2 -3 5/6} (clarinet in A), f-transposition {-4 -7 2/3} (horn/English horn in F, a perfect fifth below written), e-flat-alto-transposition {-5 -9 3/5} (alto saxophone), b-flat-tenor-transposition {-8 -14 9/20} (tenor saxophone)." } ;

ARTICLE: "music.notation" "Factor Music Words: notation authoring"
"The " { $vocab-link "music.notation" } " vocabulary is the CMN-style authoring DSL. Pitch words from " { $vocab-link "music.notation.pitches" } " return pitches; modifier words promote them to events; commas collect events in a quotation. Durations are w h q e s with dotted forms w. h. q. e. s., and dur sets any other value (c4 1/32 dur); r is a rest and spacer an invisible rest. Expression modifiers include tenuto, staccato, accent, marcato, fermata, string technique pizzicato/arco (standing, until the other), down-bow/up-bow, con-sordino/senza-sordino and breath (the event after which the player breathes), score-swing for the performance swing ratio (2/3 triplet swing; notation unchanged), cue (another part's notes printed small in this part, silent here; generated by extract-part-with-cues), the ornaments prall, mordent, turn, trill and arpeggio (realized by the MIDI performance layer, on the beat, with diatonic neighbors), tempo marks (1/4 72 metronome for a metronome mark with beat duration as a whole-note fraction, 60 ritardando-start / ritardando-end and the accelerando pair for interpolated spans, ritardando/accelerando alone for the default 3/4 resp. 4/3 target, a-tempo to restore the metronome tempo), tie, slur-start/slur-end, cresc-start/cresc-end, dim-start/dim-end, pedal-start/pedal-end, ottava-up/ottava-down/ottava-start/ottava-end, grace, forced-accidental, cautionary-accidental, parenthesized-accidental, rehearsal marks (rehearsal for the automatic A, B, C, ... sequence, rehearsal-mark for an explicit letter or number), notehead changes (\"x\" notehead, \"diamond\" notehead, \"harmonic\" notehead, \"normal\" notehead), and dynamics pp, piano, mp, mf, forte, ff, sfz, free text with text-above/text-below, and lyrics with lyric/lyric-verse/lyric-extend and whole-line assignment by lyric-line/lyric-line-verse. Modifier order is free. The MIDI export realizes dynamics, hairpins, articulations, fermata, pedal, ornaments and tempo marks as a performance layer; the sounding projection ignores them."
{ $subsections cmn cmn-raw normalize voice chord triplet dur repeat-volta repeat-times repeat-endings barline key-change time-change clef-change staff-change segno coda fine to-coda dc-al-fine fingering rehearsal rehearsal-mark notehead parenthesized-accidental text-above text-below lyric lyric-verse lyric-extend lyric-line lyric-line-verse ottava-start ottava-end spacer piano-staff bracket-group brace-group choir-group make-ensemble-group pickup named score-title score-subtitle score-composer score-opus score-paper score-compress-rests <score> transposing b-flat-transposition } ;

ABOUT: "music.notation"

HELP: rehearsal
{ $values { "event" "a note, chord or rest" }
    { "event'" "the marked event" } }
{ $description "An automatic rehearsal mark above the staff at this event (usually the first event of a bar, a rest included): the sequence A, B, C, ... in authored order. LilyPond emits \\mark \\default, MusicXML a rehearsal direction with the computed letter, ABC [P:A] (the importer skips it), emit writes rehearsal back. Declare rehearsal marks in one voice of the score, like tempo marks; part extraction merges them into every extracted part, and a mark on a whole-bar rest breaks multi-measure rest compression there. Writing a second rehearsal mark on one event replaces the first. rehearsal-mark takes an explicit label." } ;

HELP: rehearsal-mark
{ $values { "event" "a note, chord or rest" }
    { "label" "a non-empty string or a positive integer" }
    { "event'" "the marked event" } }
{ $description "A rehearsal mark with an explicit label: d4 q \"B\" rehearsal-mark , or e4 q 12 rehearsal-mark , . LilyPond emits a bold markup label (a numeric label as markup text, since \\mark #12 would read as the 12th letter), MusicXML a rehearsal direction, ABC [P:B] / [P:12]. See rehearsal." } ;

HELP: notehead
{ $values { "event" "a pitch or note (one chord head inside a chord quotation)" }
    { "kind" "normal, x, diamond or harmonic" }
    { "event'" "the marked event" } }
{ $description "Changes the notehead: c4 q \"x\" notehead , , or on one head, [ c4 \"diamond\" notehead , e4 , ] cmn-raw chord q . A second notehead word replaces the first, so \"normal\" undoes an earlier change. LilyPond emits a NoteHead.style tweak (cross/diamond/harmonic/default), MusicXML a notehead element (harmonic as diamond plus technical/harmonic, and the importer reads both back), ABC drops the change, emit writes the word back. The sounding pitch is unchanged: an x head sounds its written pitch and a harmonic head the written pitch, not the harmonic partial." } ;

HELP: parenthesized-accidental
{ $values { "event" "a note, or one chord head inside a chord quotation" }
    { "event'" "the marked event" } }
{ $description "Prints the accidental in parentheses, distinct from cautionary-accidental (the two combine). LilyPond emits an Accidental parenthesized override and forces the accidental to print (a cautionary accidental also prints in parentheses there, so the two look alike and differ in the model and MusicXML); MusicXML writes parentheses=\\\"yes\\\" on the accidental element, distinct from cautionary=\\\"yes\\\", and the importer reads both back; ABC prints the same parenthesized form as cautionary, losing the distinction; emit writes the word back." } ;
