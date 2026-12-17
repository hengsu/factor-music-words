USING: help.markup help.syntax kernel
       music.notation.schema sequences ;
IN: music.notation.schema

HELP: galant-schema
{ $class-description "One galant schema: name (kebab-case key), title, function (opening, responding, connecting, pre-cadential, cadential or post-cadential), beats (strong/weak placement, \"S\"/\"W\" per stage), melody (a sequence of stages, each a sequence of { degree alter } specs; two specs split the stage, as in Monte), bass (one spec per stage, pedal basses written out), and major/minor (the intended roman token per stage). A degree spec's alter is \"d\" diatonic to the mode (minor flattens 3, 6, 7), \"n\" the major-scale natural (the leading tone in minor), \"f\" flat or \"s\" sharp against the major scale in either mode." } ;

HELP: galant-schemas
{ $values { "seq" "galant-schema tuples" } }
{ $description "The whole table in Open Music Theory v2 order: opening Romanesca, Do-Re-Mi, Sol-Fa-Mi, Meyer, Aprile, Jupiter, Pastorella; responding Prinner; connecting Modulating Prinner, Fonte, Monte, Ponte; pre-cadential Fenaroli, Indugio, Passo Indietro, Comma, Converging Cadence; cadential Cadenza Semplice, Composta, Doppia and the deceptive cadence; post-cadential Quiescenza. schema-names lists the keys, schema-by-name looks one up (throwing on an unknown name), schemas-by-function filters by formal function, schema-stages counts the half-note stages." } ;

HELP: schema-stage-pitches
{ $values { "schema" "a galant-schema" }
    { "tonic" "tonic pitch" }
    { "mode" "\"major\" or \"minor\"" }
    { "stages" "{ melody-pitches bass-pitch } per stage" } }
{ $description "The prototype sounded at this tonic and mode: melody degree 1 at the tonic pitch, bass degree 1 an octave below, pitches spelled under the tonic anchor in the current tuning. Form-plan fills sections from this at its own meter; schema-realize bars it in 4/4." } ;

HELP: schema-realize
{ $values { "schema" "a galant-schema" }
    { "tonic" "tonic pitch" }
    { "mode" "\"major\" or \"minor\"" }
    { "voices" "{ melody bass } voice-parts" } }
{ $description "The two voices in 4/4, one half-note stage at a time. A weak first beat (Meyer, Sol-Fa-Mi, Fonte, Comma, Converging Cadence) starts with a half-bar pickup the final stage completes; an odd stage count lengthens the final stage to a whole note. schema-score wraps the voices as a grand-staff score with tonic, mode, 4/4 and the pickup partial. The prototype is undecorated by design: develop ornaments the melody, accompaniment fills the harmony." } ;

HELP: schema-chain
{ $values { "names" "schema names in order" }
    { "tonic" "tonic pitch" }
    { "mode" "\"major\" or \"minor\"" }
    { "voices" "{ melody bass } voice-parts" } }
{ $description "A sentence of schemata, stages concatenated and re-barred as one span: only the first schema's weak start makes a pickup, later schemata keep their strong/weak pattern relative to the stage grid, and an odd total lengthens the final stage. Romanesca, Prinner, Monte, Ponte, Cadenza Semplice is the textbook sentence. schema-chain-score is the grand-staff form; schema-chain-skeleton the harmonic skeleton across the chain." } ;

HELP: schema>skeleton
{ $values { "schema" "a galant-schema" }
    { "tonic" "tonic pitch" }
    { "mode" "\"major\" or \"minor\"" }
    { "skeleton" "harmony-chord sequence" } }
{ $description "The harmonic skeleton for music.notation.accompaniment: the schema's intended roman tokens (schema-progression) parsed by roman>skeleton at 2 beats per stage, so any accompaniment texture can fill the schema's harmony and skeleton>roman-labels reads the intended progression back." } ;

HELP: schema-ji-report
{ $class-description "One realization measured against a tuning table: name, mode, tuning, mean-deviation and max-deviation in cents (analysis duration-weighted mean), anchored-mean-deviation and anchored-max-deviation under a retuning that re-anchors at each stage's bass pitch, absorbed (mean minus anchored mean, negative when anchoring hurts), and meantone-mean-deviation / meantone-max-deviation for the temperament the style was written in." } ;

HELP: schema-ji-report-of
{ $values { "schema" "a galant-schema" }
    { "tonic" "tonic pitch" }
    { "mode" "\"major\" or \"minor\"" }
    { "tuning" "a tuning table name" }
    { "report" "a schema-ji-report" } }
{ $description "Measure the schema's realization under the named table with music.notation.analysis: the score is re-voiced from spelling per table, so the report measures the table against the type. schema-chain-ji-report does the same for a chain; schema-ji-summary renders one Japanese line. The type is tuning-independent, its sound is not: parallel sixths and descending fifths ask every simultaneity to close justly at once, and the anchored figure shows how much of the deviation moving the anchor absorbs." } ;

HELP: schema-summary
{ $values { "schema" "a galant-schema" }
    { "mode" "\"major\" or \"minor\"" }
    { "string" "one Japanese line" } }
{ $description "Title, function, melody and bass degree sequences (flat and sharp against the major scale marked), strong/weak placement and the intended progression in the given mode." } ;

ARTICLE: "music.notation.schema"
"Factor Music Words: galant schemata"
"The " { $vocab-link "music.notation.schema" }
" vocabulary holds the galant schemata of Open Music Theory v2 as data -- melody and bass degree sequences, strong/weak placement, formal function and intended harmony -- and realizes them as two voices, chains them into sentences (Romanesca to Prinner to Monte to Ponte to Cadenza), derives the harmonic skeleton accompaniment consumes, and measures each realization's just-intonation deviation under the tuning tables, with anchored-retuning absorption and the meantone comparison. Form-plan fills sections with schema chains as an alternative to motive repetition. See examples/galant-schema.md."
{ $subsections galant-schemas schema-realize schema-chain
    schema>skeleton schema-ji-report-of schema-summary } ;

ABOUT: "music.notation.schema"
