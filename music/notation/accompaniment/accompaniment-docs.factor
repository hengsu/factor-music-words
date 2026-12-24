USING: help.markup help.syntax kernel
       music.notation.accompaniment sequences ;
IN: music.notation.accompaniment

HELP: harmony-chord
{ $class-description "One harmony of an accompaniment skeleton: root pitch (its register is the register the textures work in), quality name from chord-qualities, beats the length in quarter-note beats, and pitches f or, for quality \"explicit\", the chord tones themselves." } ;

HELP: accompaniment-options
{ $class-description "Generation options: meter a { beats beat-type } time signature for barring, unit the pattern step duration as a whole-note fraction, register an octave shift, voicing \"close\" or \"open\" (drop-2), dynamic f or a dynamic mark kind placed on the first event, anchored? to re-anchor the tuning table at each chord root, melody a voice-part the countermelody answers in contrary motion, pedal the held pitch for pedal-voice, pattern the tone-index pattern for ostinato-voice." } ;

HELP: <accompaniment-options>
{ $values { "options" "default accompaniment-options" } }
{ $description "Defaults: 4/4, eighth-note steps, no register shift, close voicing, no dynamic, unanchored tuning resolution, no melody or pedal pitch, ostinato pattern { 0 2 1 2 }. Adjust with accompaniment-meter, accompaniment-unit, accompaniment-register, accompaniment-voicing, accompaniment-dynamic, accompaniment-anchored and accompaniment-melody, each returning a clone." } ;

HELP: chord-qualities
{ $values { "seq" "quality names" } }
{ $description "The chord qualities a skeleton can name: major, minor, dominant7, minor7, major7, diminished, augmented, sus4, sus2, half-diminished, diminished7, minor-major7, the rootless special qualities italian-sixth, french-sixth, german-sixth, common-tone-augmented-sixth and common-tone-diminished7, the tension qualities dominant9, major9, minor9, dominant13, dominant-flat9 and dominant-sharp11 (spelled from the bass tone: an augmented sixth { 5 10 } where dominant7 carries a minor seventh { 6 10 }, so Ger+6 and the enharmonic V7 stay distinct), and explicit. Tones are spelled from the root by diatonic/chromatic offsets and resolved through the current tonic/tuning context, so a septimal dominant seventh on the tonic closes as 4:5:6:7." } ;

HELP: <harmony-chord>
{ $values { "root" "a pitch" } { "quality" "a quality name" }
    { "chord" "a harmony-chord of 4 beats" } }
{ $description "Builds a skeleton chord; set its length with chord-beats. The one-word forms major-chord, minor-chord, dominant7-chord, minor7-chord, major7-chord, diminished-chord, augmented-chord, sus4-chord, sus2-chord, half-diminished-chord, diminished7-chord, italian-sixth-chord, french-sixth-chord, german-sixth-chord, common-tone-augmented-sixth-chord and common-tone-diminished7-chord, dominant9-chord, major9-chord, minor9-chord, dominant13-chord, dominant-flat9-chord and dominant-sharp11-chord take just the root (for the special qualities, the bass tone)." } ;

HELP: chord-beats
{ $values { "chord" "a harmony-chord" }
    { "beats" "length in quarter-note beats" }
    { "chord'" "the chord with that length" } }
{ $description "Sets a skeleton chord's length. Beats need not align with the meter; generated events tie-split at barlines." } ;

HELP: explicit-chord
{ $values { "pitches" "the chord tones" }
    { "beats" "length in quarter-note beats" }
    { "chord" "a harmony-chord" } }
{ $description "A skeleton chord whose tones are given rather than derived from a quality; the first pitch is recorded as the root for bass textures." } ;

HELP: progression
{ $values { "quot" "authoring quotation" }
    { "skeleton" "a sequence of harmony-chord values" } }
{ $description "Collects harmony-chord values authored with commas, like cmn collects events: [ f2 major-chord 3 chord-beats , c3 dominant7-chord 3 chord-beats , ] progression." } ;

HELP: chord-tones
{ $values { "chord" "a harmony-chord" }
    { "pitches" "root-position chord tones" } }
{ $description "The chord's tones spelled and resolved under the current tonic/tuning context (unanchored). Under an F tonic in the septimal table a C dominant seventh is 1, 5/4, 40/27, 16/9 above its root -- the fifth a syntonic comma low, the seventh not yet harmonic -- while the same quality on the tonic closes as 4:5:6:7. The anchored? option makes every chord close locally instead." } ;

HELP: accompaniment-textures
{ $values { "seq" "texture names" } }
{ $description "The texture names accompaniment-voice accepts: oom-pah, alberti, arpeggio-up, arpeggio-down, arpeggio-up-down, block-chords, walking-bass, countermelody, pedal and ostinato." } ;

HELP: accompaniment-voice
{ $values { "skeleton" "a sequence of harmony-chord values" }
    { "texture" "a texture name" }
    { "options" "accompaniment-options" }
    { "voice" "a voice-part" } }
{ $description "Generates one accompaniment voice over the skeleton. Voicing inversions are chosen to minimize semitone movement from the previous chord plus a doubling penalty (voicing-doubling-penalty), so common tones stay put and tendency-tone basses are avoided; the first chord keeps its authored shape. Bars follow the options meter via rebar-events/time; a skeleton total that is not a whole number of bars leaves a short final bar. The named one-texture words oom-pah-voice, alberti-voice, arpeggio-up-voice, arpeggio-down-voice, arpeggio-up-down-voice, block-chord-voice, walking-bass-voice, countermelody-voice and ostinato-voice fix the texture. Oom-pah is one beat of bass root then upper-tone chord stabs in unit steps; alberti cycles root-fifth-third-fifth (root-seventh-third-fifth for seventh chords); arpeggios wrap through the tones with octave carry; block-chords repeats the full voicing each step; walking-bass walks quarter notes root-fifth-third with an approach note below the next root; countermelody picks stepwise chord tones, in contrary motion to the options melody when one is given; ostinato cycles the options pattern of tone indices." } ;

HELP: voicing-doubling-penalty
{ $values { "root" "the chord root pitch" }
    { "voicing" "the candidate voicing pitches" }
    { "penalty" "a non-negative number" } }
{ $description "The doubling/inversion penalty added to movement when an inversion is chosen, after Open Music Theory v2 part-writing: each doubled pitch class costs by role (chordal seventh 8, diminished/augmented fifth 6, major third 2, minor third 1/2, fifth 1/4, root 0 -- tendency tones never double), plus a quarter of the bass tone's role penalty, so a tendency-tone bass costs more than a whole step of movement while root/fifth/third basses only break ties toward the plainer inversion. Generated candidates never double a tone, so the doubled part bites on explicit chords; the bass part steers generated inversions. The harmony vocabulary's doubling-assessments is the checking side of the same rules." } ;

HELP: pattern-voice
{ $values { "skeleton" "a sequence of harmony-chord values" }
    { "pattern" "tone indices" }
    { "options" "accompaniment-options" }
    { "voice" "a voice-part" } }
{ $description "Ostinato with the tone-index pattern stated at the call site. Indices wrap through the tones with octave carry, so { 0 2 4 } over a triad climbs root-fifth-root-octave." } ;

HELP: pedal-voice
{ $values { "skeleton" "a sequence of harmony-chord values" }
    { "pitch" "the held pitch" }
    { "options" "accompaniment-options" }
    { "voice" "a voice-part" } }
{ $description "One held pitch under the whole skeleton, one note per chord segment; barlines tie-split it, so it sounds as a pedal point while the harmony moves." } ;

ARTICLE: "music.notation.accompaniment"
"Factor Music Words: accompaniment generation"
"The " { $vocab-link "music.notation.accompaniment" }
" vocabulary turns a harmonic skeleton -- root, quality and beats per chord -- into an accompaniment voice -- or both hands, as a grand-staff score -- in the notation model: oom-pah bass and chord stabs, Alberti figures, arpeggios, block chords, walking bass, countermelody, pedal point and ostinato patterns. Chord tones resolve through the tuning table in the current tonic context, voicing inversions minimize movement from the previous chord, and barring is delegated to rebar-events/time so the result drops into a staff beside a melody. See examples/accompaniment.md for one progression in every texture, with score, audio, harmony check and tuning analysis."
{ $subsections progression accompaniment-voice
    accompaniment-hands accompaniment-grand-staff
    pattern-voice pedal-voice chord-tones
    voicing-doubling-penalty } ;

ABOUT: "music.notation.accompaniment"

HELP: two-hand-textures
{ $values { "seq" "texture names" } }
{ $description "The texture names accompaniment-hands accepts: oom-pah, alberti, arpeggio, block-chords, walking and stride. Each splits the work between the hands: the left hand owns the bass in the skeleton's register, the right hand the chord body above it." } ;

HELP: accompaniment-hands
{ $values { "skeleton" "a sequence of harmony-chord values" }
    { "texture" "a two-hand texture name" }
    { "options" "accompaniment-options" }
    { "hands" "{ right-hand-voice left-hand-voice }" } }
{ $description "Generates both hands over the skeleton. The right-hand register is the smallest whole-octave shift, at least one octave, putting every right-hand tone strictly above every left-hand tone, chosen once for the whole skeleton so the hands never cross and the right hand does not jump register mid-piece; a skeleton whose roots span widely therefore puts the right hand high. Right-hand voicings choose inversions by minimal movement plus the doubling penalty, as in one voice; the dynamic lands on the right hand's first event. Oom-pah: left-hand root on beat 1, right-hand upper-tone stabs after it. Alberti: held left-hand root under a right-hand Alberti figure. Arpeggio: left-hand root then fifth under a right-hand up-down arpeggio. Block-chords: held root under repeated right-hand voicings. Walking: left-hand walking bass with right-hand stabs on the even beats. Stride: left hand alternates root and fifth on the odd beats, right hand stabs on the even beats. The named words oom-pah-hands, alberti-hands, arpeggio-hands, block-chord-hands, walking-hands and stride-hands fix the texture." } ;

HELP: accompaniment-grand-staff
{ $values { "skeleton" "a sequence of harmony-chord values" }
    { "texture" "a two-hand texture name" }
    { "options" "accompaniment-options" }
    { "score" "a grand-staff score" } }
{ $description "The two hands as a piano score: right hand on the treble staff, left hand on the bass staff, meter from the options. Tonic, mode and tuning name keep the <score> defaults; set them with the slot writers to match the generation context." } ;
