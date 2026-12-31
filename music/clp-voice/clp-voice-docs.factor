USING: help.markup help.syntax kernel sequences ;
IN: music.clp-voice

HELP: voice-leading
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "result/f" "an vl-result or f" } }
{ $description "Generate four-voice voice leading minimizing total melodic movement, by factor.clp branch and bound with a domain lower bound: each voice's cheapest melodic line through its current domains (dynamic programming over the chord sequence), summed over the voices. Dropping the cross-voice constraints makes the bound admissible, so the optimum is exact. A spelled pitch class pc is { step semi } reduced (step mod 7, semi mod 12, C based); chord pcs are ordered root third fifth [seventh]. The optional bass element picks the bass chord tone: an index into pcs (0 root, 1 third, 2 fifth, 3 seventh), a figured-bass string (\"53\" or \"\" root, \"6\" first inversion, \"64\" second, \"7\" root seventh, \"65\"/\"43\"/\"42\" or \"2\" the seventh inversions), or f to let the solver choose any chord tone under movement minimization; absent means root position. Constraints: voice ranges, the specified tone in the bass, root/third/seventh present (the fifth may be omitted in root position only; inverted chords are complete), a first inversion does not double its bass, a second-inversion triad doubles its bass (the cadential-64 convention), no doubling of no-double pitch classes, no crossing, upper spacing at most an octave, no overlap, no parallel fifths/octaves (spelling-aware), no direct perfect interval in the outer voices by leap, and the given tendency resolutions. The doubling rules read the tone actually in the bass, so a solver-chosen bass is judged the same way. The result carries the voices (absolute { step semi } pitches, c4 = { 28 0 }), total movement, search nodes, and the harmony-check findings of the generated score." } ;

HELP: voice-leading/nct
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "ncts" "embellishment specs { kind transition voice }" }
  { "result/f" "an vl-result or f" } }
{ $description "Generate voice leading with non-chord tones, minimizing total melodic movement including the embellishments (each embellishment's two legs replace the direct chord-to-chord move in its voice; the domain lower bound inserts the embellishment variable into its voice's chain, so the optimum stays exact). Kinds follow music.notation.nonchord: \"PT\" passing, \"NT\" neighbour and \"ESC\" escape sound in the second half of the transition's first chord; \"SUS\" suspension (prepared, resolving down by step from a 4-3, 7-6 or 9-8 figure above the bass), \"RET\" retardation (prepared, resolving up from 7-8 or 4-5) and \"APP\" appoggiatura (leaping in to a dissonant figure, resolving by step against the leap) sound on the onset of the second chord and resolve inside it, in upper voices only. The embellishment pitch is never a chord tone of the chord it sounds against, its melodic intervals are never augmented or diminished, and motion into and out of the embellished slice obeys the same parallel/direct-perfect, crossing, spacing and overlap rules as chord motion. Any spec element may be f (kind, transition or voice left to the solver, chosen by enumerating candidate completions and keeping the cheapest; nodes then counts every candidate searched). At most one embellishment per transition. The result's embellishments slot lists { kind transition voice pitch }; findings are harmony-check on the embellished score, which reads an embellished slice as a chord template and can report e.g. doubled-tendency or unresolved-seventh for a neighbour tone or retardation -- such findings are reported, not filtered." } ;

HELP: voice-leading/soft
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "softs" "soft specs { kind weight [threshold] }" }
  { "result/f" "an vl-result or f" } }
{ $description "Voice leading with soft constraints priced into the objective by reification (factor.clp reify): each spec adds a boolean per transition (and voice) tied to its condition, and the objective minimized is total movement plus signed penalties. { \"leap\" weight threshold } penalizes each upper voice moving more than threshold semitones; { \"common-tone\" weight } rewards each upper voice keeping its exact pitch; { \"contrary\" weight } rewards outer-voice contrary motion. Weights are nonnegative integers; a reward is a negative penalty. The result's cost is the objective, broken down in its movement and penalty slots (the hard generators report penalty 0 and movement = cost). Hard rules stay hard: soft specs trade movement against leaps or rewards, never against parallels or tendency resolutions. The domain bound adds per boolean its signed weight when fixed to 1, 0 when fixed to 0, and min(0, weight) while undecided, admissible and exact on singletons, so the soft optimum is exact. On the demo progression a contrary reward of 5 moves movement 38 to 42 for contrary motion at every transition (objective 17), and a leap penalty of 10 over 2 semitones removes the one such leap at movement 46 (objective 46); findings stay comma-placement info. Boolean variables have the smallest domains, so first-fail labeling branches on them early and node counts grow against the hard solve." } ;

HELP: vl-problem/soft
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "softs" "soft specs { kind weight [threshold] }" }
  { "problem" "a clp-problem" }
  { "pairs" "{ boolean signed-weight } pairs" } }
{ $description "The CLP problem behind voice-leading/soft, with the reified soft booleans and their signed weights, for inspection or a different search. Soft constraints are named (soft-leap-..., soft-common-tone-..., soft-contrary-...) with Japanese descriptions." } ;

HELP: voice-leading/soft/explain
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "softs" "soft specs { kind weight [threshold] }" }
  { "explanation/f" "a clp-explanation or f" } }
{ $description "Why no voice leading exists under the hard rules, soft specs present, or f when one does. Soft constraints are named like the rest but satisfiable by construction, so deletion drops them from any core: the core names the conflicting hard rules." } ;

HELP: vl-soft-demo.
{ $description "Print the demo progression under hard rules alone, then with a contrary-motion reward of 5 and a leap penalty of 10 over 2 semitones, showing the movement/penalty/objective tradeoff and harmony-check findings for each." } ;

HELP: voice-leading/explain
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "explanation/f" "a clp-explanation or f" } }
{ $description "Why no voice leading exists, or f when one does. Every constraint is named (parallel, tendency, doubling, crossing, overlap, completeness, with chords and voices), so the subset-minimal core says which rules conflict; removing any one core rule makes the request satisfiable. Domains (voice ranges, the specified bass tone, chord-tone membership) are taken as given, so an impossible bass or range shows as an empty core with the wiped domain named. Render with vl-explanation. (Japanese) or clp-explanation. (English). Cost is one satisfiability check per constraint." } ;

HELP: voice-leading/nct/explain
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "ncts" "complete embellishment specs, no f" }
  { "explanation/f" "a clp-explanation or f" } }
{ $description "voice-leading/explain with non-chord tones. Specs must be complete; solver-chosen specs are refused, since a failed choice among candidates is not one problem to explain." } ;

HELP: vl-explanation-lines
{ $values { "explanation" "a clp-explanation" }
  { "lines" "Japanese text lines" } }
{ $description "The explanation in Japanese: conflicting rules with chords and voices, the domain propagation emptied, and the check count. The core is subset-minimal, not guaranteed smallest." } ;

HELP: vl-explanation.
{ $values { "explanation" "a clp-explanation" } }
{ $description "Print the Japanese explanation lines." } ;

HELP: vl-unsat-demo.
{ $description "Print explanations for three unsatisfiable requests: an impossible bass tone (empty domain), first-inversion doubling against no-double rules, and a suspension over an unchanged chord." } ;

HELP: vl-problem/nct
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "ncts" "complete embellishment specs, no f" }
  { "problem" "a clp-problem" } }
{ $description "The CLP problem behind voice-leading/nct, for inspection or a different search." } ;

HELP: vl-score/nct
{ $values { "voices" "four lines of { step semi } pitches" }
  { "embellishments" "{ kind transition voice pitch } entries" }
  { "score" "a four-voice score" } }
{ $description "The generated voices with embellishments written in: each chord a half note, split into quarters in the embellished voice." } ;

HELP: vl-problem
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "tendencies" "{ transition pc dstep dsemi } entries" }
  { "no-double" "pitch classes that may not double" }
  { "problem" "a clp-problem" } }
{ $description "The CLP problem behind voice-leading, for inspection or a different search." } ;

HELP: vl-score
{ $values { "voices" "four lines of { step semi } pitches" }
  { "score" "a four-voice score" } }
{ $description "The generated voices as a score (half notes, C tonic) for harmony-check." } ;

HELP: vl-demo-progression
{ $values { "progression" "I V7 I IV V I in C" }
  { "tendencies" "leading-tone and seventh resolutions" }
  { "no-double" "the leading tone" } }
{ $description "The demonstration input for voice-leading." } ;

HELP: vl-demo.
{ $description "Generate, print and verify the demonstration progression." } ;

HELP: vl-inversion-progression
{ $values { "progression" "I V6 I IV I64 V I in C" }
  { "tendencies" "leading-tone and cadential-64 resolutions" }
  { "no-double" "the leading tone" } }
{ $description "The inversion demonstration input: first-inversion dominant and cadential 64 by figured bass." } ;

HELP: vl-inversion-demo.
{ $description "Generate, print and verify the inversion demonstration." } ;

HELP: vl-nct-progression
{ $values { "progression" "I V I IV V I in C" }
  { "tendencies" "leading-tone resolutions" }
  { "no-double" "the leading tone" }
  { "ncts" "soprano suspension, alto passing tone" } }
{ $description "The non-chord-tone demonstration input for voice-leading/nct." } ;

HELP: vl-nct-demo.
{ $description "Generate, print (non-chord tones in parentheses, with the cost breakdown) and verify the embellished demonstration." } ;

ARTICLE: "music.clp-voice"
"Voice-leading generation by CLP"
"The inverse of music.notation.harmony: harmony-check inspects a written score, this vocabulary generates movement-minimal four-voice voice leading from a chord progression under the same conventions, using factor.clp, and verifies the result with harmony-check. Built 2026-12-31 as the CLP core's first consumer, after the SWI-Prolog evaluation identified CLP(FD)-style generation as the missing half of the harmony checker. Inversions (figured-bass or index bass specification, or solver-chosen bass), non-chord tones (passing, neighbour, escape, suspension, retardation, appoggiatura; specified or solver-chosen), failure explanation (named constraints, deletion-based subset-minimal core, Japanese rendering), and soft constraints by reification (leap penalties, common-tone and contrary-motion rewards priced into the objective) added the same day."
{ $subsections voice-leading voice-leading/nct
  voice-leading/soft
  voice-leading/explain voice-leading/nct/explain
  voice-leading/soft/explain
  vl-explanation-lines vl-explanation. vl-unsat-demo.
  vl-problem vl-problem/nct vl-problem/soft
  vl-score vl-score/nct
  vl-demo-progression vl-demo.
  vl-inversion-progression vl-inversion-demo.
  vl-nct-progression vl-nct-demo. vl-soft-demo. } ;

ABOUT: "music.clp-voice"
