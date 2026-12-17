USING: help.markup help.syntax kernel
       music.notation.nonchord sequences ;
IN: music.notation.nonchord

HELP: nonchord-segment
{ $class-description "One sounding written pitch: onset and end in quarter-note beats from the score start, bar 1-based, beat the offset inside the bar, voice the score-voices index, time the time signature in force at its bar, fermata?. Ties are merged, grace and cue notes do not sound, repeat sections contribute body plus last alternative once." } ;

HELP: nonchord-tone
{ $class-description "One classified non-chord tone: kind PT (passing), NT (neighbour), APP (appoggiatura, including the unaccented incomplete-neighbour shape), ESC (escape), SUS (suspension), RET (retardation), ANT (anticipation) or PED (pedal); accented? by metric position; voice, bar, beat, onset and duration locating the slice where the pitch is non-chord; pitch, prev and next the neighbouring pitches in the voice (f when absent); resolution-ratio the exact ratio from the pitch to its departure, f when there is no departure." } ;

HELP: classify-nonchord
{ $values { "prev" "approach pitch or f" }
    { "pitch" "the decoration pitch" }
    { "next" "departure pitch or f" }
    { "accented?" "metric accent" }
    { "kind/f" "kind string or f" } }
{ $description "Classify a pitch by its approach and departure motion, after Open Music Theory v2: step-step same direction is PT, step-step back is NT, leap-step is APP, step-leap against the step is ESC, stationary-step down is SUS, stationary-step up is RET, arrival then stationary is ANT, stationary throughout is PED. A stationary approach with a leap or absent departure is an unresolved SUS when accented and a PED fragment when not; a leap approach with no departure is an unresolved APP when accented. Leap in and leap out, and no approach at all, are unclassified (f). Whether the pitch is outside a chord is the caller's question." } ;

HELP: accented-beat?
{ $values { "beat" "offset inside the bar, in quarter notes" }
    { "time" "time signature pair or f" }
    { "?" "boolean" } }
{ $description "Is the offset on a beat of the time signature (an eighth-note beat in 6/8)? Any beat counts, so beat 2 of 3/4 is accented and a subdivision is not. The pickup bar's beat 0 reads as accented; that is a limitation." } ;

HELP: score-nonchord-segments
{ $values { "score" "a score" }
    { "segments" "nonchord-segment tuples" } }
{ $description "Every sounding pitch of the score as a segment, ties merged, written order per voice. Repeat sections contribute body plus last alternative once, jumps are not expanded, grace and cue notes do not sound." } ;

HELP: segment-tone
{ $values { "segments" "all segments of the score" }
    { "segment" "the segment to classify" }
    { "tone/f" "nonchord-tone or f" } }
{ $description "Classify one segment's motion from its contiguous neighbours in its own voice, at its own onset. When several pitches share the neighbouring onset (a chord voice) only a same-pitch neighbour is trusted, so preparation, pedal and anticipation still read, and other approaches read as absent. segment-tone/at locates the tone at a caller-supplied bar, beat, onset and accent, for a held suspension heard as non-chord after its onset." } ;

HELP: nonchord-decorates?
{ $values { "tone" "a nonchord-tone" }
    { "chord-pitches" "chord tones as pitches, any octave" }
    { "?" "boolean" } }
{ $description "Does the tone decorate this chord? The endpoint the figure resolves from or to must be a chord tone: PT either end, NT, ESC and ANT the approach end, APP, SUS and RET the departure end, PED always. An unresolved suspension or appoggiatura does not decorate; roman names it in the residue but gives it no scoring discount." } ;

HELP: score-decorations
{ $values { "score" "a score" }
    { "quot" "quotation ( onset -- chord-pitches )" }
    { "tones" "nonchord-tone tuples" } }
{ $description "Classified decorations of a score whose harmony the caller states. At each onset where a segment starts, active pitches outside the stated chord are classified; a segment is reported once, at the first onset where it is non-chord, so a held suspension is reported where the harmony leaves it. Unclassified non-chord pitches are omitted." } ;

HELP: nonchord-summary
{ $values { "tones" "nonchord-tone tuples" }
    { "string" "Japanese lines" } }
{ $description "One Japanese line per tone: bar, beat, pitch, kind in Japanese and as PT/NT/APP/ESC/SUS/RET/ANT/PED, strong or weak beat, departure pitch and the exact resolution ratio. nonchord-tone-summary is the single-tone form roman embeds in its residue message." } ;

ARTICLE: "music.notation.nonchord"
"Factor Music Words: non-chord-tone motion"
"The " { $vocab-link "music.notation.nonchord" }
" vocabulary classifies a non-chord pitch by how it is approached and left, after Open Music Theory v2: passing, neighbour, appoggiatura, escape, suspension, retardation, anticipation and pedal, each accented or unaccented by metric position, with the exact resolution ratio the ratio model can state and equal temperament cannot. It depends on the model only; roman discounts classified decorations when scoring chord candidates and names them in the residue, and harmony reports unresolved suspensions and appoggiaturas as findings."
{ $subsections classify-nonchord accented-beat?
    score-nonchord-segments segment-tone
    nonchord-decorates? score-decorations
    nonchord-summary } ;

ABOUT: "music.notation.nonchord"
