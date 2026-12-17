USING: help.markup help.syntax kernel
       music.notation.form-plan sequences ;
IN: music.notation.form-plan

HELP: form-section
{ $class-description "One section of a form plan: role, bars, relation (key relation to the home key, canonicalised to I/V/vi/IV and friends), mode (the section key's mode), cadence (perfect, half, deceptive, plagal or none), phrase (phrase-structure label), and the hypermeter fields: hyper-period (2, 3 or 4 bars, default 4), hyper-phase (0-based hyperbeat offset of the first bar), overlap (1 when the first bar is elided with the previous section's last), expansion (none, elision or repetition) and repeat-bars (a repetition's repeated tail length)." } ;

HELP: form-plan
{ $class-description "A form skeleton: form name, home tonic pitch and mode, meter, tempo (quarter-note bpm or f), tuning table name, and sections. Adjust meter, tempo and tuning with plan-meter, plan-tempo and plan-tuning, each returning a clone." } ;

HELP: form-plan-of
{ $values { "tonic" "home tonic pitch" }
    { "mode" "\"major\" or \"minor\"" }
    { "form" "form name" }
    { "specs" "{ role bars relation cadence phrase } arrays" }
    { "plan" "a form-plan" } }
{ $description "The general constructor, for custom forms or a standard form with an unusual episode (a neapolitan trio, say). Relations are read against the home mode: I ii iii IV V vi in major, i III iv V VI VII in minor, plus parallel, relative, neapolitan, flat-VI and the functional aliases tonic, dominant, subdominant, supertonic, mediant, submediant, subtonic, canonicalised at construction. Unknown relations, cadences, modes and non-positive bar counts throw." } ;

HELP: binary-plan
{ $values { "tonic" "home tonic pitch" }
    { "mode" "\"major\" or \"minor\"" }
    { "bars" "two section bar counts" }
    { "plan" "a form-plan" } }
{ $description "Binary form: A home with a half cadence, B contrasting (V in major, III in minor) closing perfect. rounded-binary-plan adds the A' return; ternary-plan is A-B-A' with B on the submediant side; rondo-plan is ABACA (5 counts) or ABACABA (7), refrain home, episodes contrasting; sonata-plan is exposition primary/secondary, development, recapitulation primary/secondary (5 counts, optional sixth coda), the secondary theme dominant-side in the exposition and home in the recapitulation; minuet-trio-plan and scherzo-plan write the da capo out as a final section; variations-plan allocates a theme and numbered variations, all home; sentence-plan is basic idea, repeat, continuation, cadential; period-plan is antecedent and consequent. Every constructor has a /total form taking a total bar count distributed evenly, remainder to the last sections." } ;

HELP: plan>sections
{ $values { "plan" "a form-plan" }
    { "listing" "one array per section" } }
{ $description "The listing form: { role bars relation key cadence phrase start-bar } per section, key as text like \"d5 minor\". plan-summary renders the same as text lines; plan-total-bars and plan-section-starts give the totals and 1-based section start bars." } ;

HELP: section-tonic
{ $values { "plan" "a form-plan" }
    { "section" "a form-section" }
    { "pitch" "the section key's tonic" } }
{ $description "Spelled and resolved under the home tonic anchor in the plan's tuning, so pitch identity is consistent across sections: no re-anchoring at section keys, and a dominant seventh in a dominant section keeps the home comma placement. section-key also returns the mode." } ;

HELP: section-skeleton
{ $values { "plan" "a form-plan" }
    { "section" "a form-section" }
    { "skeleton" "harmony-chord sequence" } }
{ $description "The section's harmonic skeleton for music.notation.accompaniment: one chord per bar, opening and middle bars cycling the key's tonic-side harmonies, the last two bars stating the cadence (perfect V-I, half I-V, deceptive V-vi or V-VI, plagal IV-I or iv-i; a one-bar section is the cadence's final chord alone). Roots sit two octaves below the section tonic. plan-skeleton concatenates every section." } ;

HELP: fill-section-motive
{ $values { "plan" "a form-plan" }
    { "section" "a form-section" }
    { "motive" "a voice-part in the home key" }
    { "voice" "the filled section voice" } }
{ $description "Transposes the motive strictly by the section key interval (spelling and ratio together, so a home refrain is the motive itself) and repeats it to the section's bar count, which must be a multiple of the motive's. fill-section-motive/diatonic transposes tonally by step distance instead, staying in the home collection. plan-fill-motive fills the whole form, adding key changes and rehearsal marks at section heads and the plan tempo as a metronome mark; plan-fill-variations transforms the motive per variation section." } ;

HELP: plan-accompaniment-voice
{ $values { "plan" "a form-plan" }
    { "texture" "an accompaniment texture name" }
    { "options" "accompaniment-options" }
    { "voice" "a voice-part" } }
{ $description "Accompaniment over the whole plan skeleton in the named texture, generated under the home anchor in the plan tuning with the plan meter, key changes at section heads. section-accompaniment-voice does one section alone, voicing starting fresh." } ;

HELP: plan-realize
{ $values { "plan" "a form-plan" }
    { "motive" "a voice-part in the home key" }
    { "texture" "an accompaniment texture name" }
    { "score" "a score" } }
{ $description "Grand-staff score: motive melody on the treble staff, accompaniment on the bass staff, home key, plan meter and tuning on the score. plan-realize/options takes accompaniment options; plan-realize/single puts both voices on one treble staff with the accompaniment raised an octave." } ;

HELP: form-plan-issues
{ $values { "plan" "a form-plan" }
    { "issues" "finding strings, empty when sound" } }
{ $description "Musical sanity checks beyond the constructors' throws: a final section not closing perfect or plagal, a rondo refrain leaving home, a sonata recapitulation secondary not home, and the hypermeter checks -- a phrase-length section's cadence on the final hyperbeat, core bars filling whole cycles, an elision that is a true final-becoming-first overlap with an agreed shared chord. Shorter sections are subphrases inside a cycle and skip cadence placement. valid-form-plan? is the boolean form." } ;


HELP: plan-extend/elision
{ $values { "plan" "a form-plan" }
    { "index" "0-based section index" }
    { "plan'" "the expanded plan" } }
{ $description "Phrase expansion by elision (Open Music Theory v2 hypermeter): overlap section index+1's first bar with section index's last, 4=1 in a four-bar cycle. The shared bar sounds once, keeping the earlier section's cadence chord and motive or schema bar; the later section begins on hyperbeat 1 there, and phases after it are unchanged. plan-allocated-bars counts the shared bar in both sections, plan-total-bars once. Both sections need at least two bars and a section elides only once; form-plan-issues flags an elision whose shared chord disagrees between the sections (a half cadence's V against the next opening I, say). plan-extend/repeat repeats a section's final bars instead (hyperbeats 3-4 in a four-bar cycle), the tail keeping its original hyperbeats in skeleton, motive and schema fills; plan-extend/repeat-tail repeats the cycle's final half. plan-hypermeter sets every section's period (2, 3 or 4), plan-hyper-phase the first section's phase; section-hyperbeats, plan-hyperbeats, plan-hypermeter-map and hypermeter-summary read the cycle back, hyperbeat-roles names what each hyperbeat does (beginning, middle, drive, ending), and hypermeter-estimate ranks period/phase readings of cadence target bars such as roman-cadences reports." } ;

HELP: fill-section-schema
{ $values { "plan" "a form-plan" }
    { "section" "a form-section" }
    { "voices" "{ melody bass } voice-parts" } }
{ $description "Fill the section with a galant schema chain (music.notation.schema) in the section key, half a bar per stage at the plan meter: head schemata cycle Prinner, Monte, Fonte, Romanesca, Modulating Prinner (Prinner leads so a tonic-octave close does not parallel the next opening), closed by the cadential schema the section cadence selects -- perfect Cadenza Semplice, deceptive Deceptive Cadence, plagal Prinner, half or none Modulating Prinner closing on V6; a one-bar section is Comma or Passo Indietro. section-schema-names lists the chain (the last head schema may be truncated to the stage grid). Degrees are spelled in the section key and respelled under the home anchor. The prototype is undecorated: develop ornaments it. plan-fill-schema fills the whole form with key changes, rehearsal marks and tempo on the melody; plan-realize/schema is the grand-staff score from the schema fill alone, no accompaniment texture." } ;

ARTICLE: "music.notation.form-plan"
"Factor Music Words: form skeleton generation"
"The " { $vocab-link "music.notation.form-plan" }
" vocabulary builds form skeletons -- binary, ternary, rondo, sonata, minuet-trio, variations, sentence, period -- as sections with roles, bar allocations, key relations to the home key, cadence types and phrase labels. Each section carries a harmonic skeleton closing with its cadence, so a plan feeds music.notation.accompaniment directly, and sections fill with a home-key motive transposed strictly or diatonically to the section key, or with a galant schema chain in the section key (fill-section-schema, plan-realize/schema). Sections also carry a hypermeter cycle (2, 3 or 4 bars) with phase, and phrases expand by elision (plan-extend/elision, the 4=1 overlap) or repetition (plan-extend/repeat, the final hyperbeats restated), checked by form-plan-issues and read back by plan-hypermeter-map or hypermeter-estimate. plan-realize returns a grand-staff score with key changes, rehearsal marks and tempo. See examples/form-plan.md for one motive realized as ternary, rondo and sonata, and examples/hypermeter.md for elision and repetition, with score, audio, harmony check and tuning analysis."
{ $subsections binary-plan form-plan-of plan>sections
    section-skeleton fill-section-motive fill-section-schema
    plan-extend/elision plan-realize } ;

ABOUT: "music.notation.form-plan"
