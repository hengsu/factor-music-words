USING: help.markup help.syntax kernel sequences ;
IN: music.clp-orchestra

HELP: orchestrate
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "ensemble" "instruments, high to low" }
  { "options" "options assoc" }
  { "result/f" "an orch-result or f" } }
{ $description "Assign a chord progression to an ensemble by factor.clp branch and bound, minimizing total melodic movement plus soft penalties. Chords are as in music.clp-voice ({ pcs root-pc [bass] }, pcs ordered root third fifth [seventh], spelled pitch classes { step semi } reduced, figured bass or f for a solver-chosen bass tone). An instrument is a name from music.notation.orchestrate's range table (practical sounding ranges; clarinet/trumpet in Bb, horn in F and double-bass transposed) or a spec { name lo hi [transpose [comfortable]] } with sounding range lo..hi in semi (c4 = 0), transpose { dstep dsemi } written minus sounding, and comfortable { lo hi } a preferred sounding range. Duplicate names are allowed. Hard rules: chord tones in range, the lowest instrument on the bass tone, root/third/seventh covered somewhere (the fifth may be omitted), no doubling of the options \"no-double\" pitch classes, an optional \"max-per-pc\" balance cap, no crossing between adjacent instruments (unison allowed; \"no-crossing\" f switches it off), and the options \"tendencies\" resolutions per instrument. Soft preferences are priced by reification: doubling the root rewarded, doubling the third penalized, playing outside the comfortable range penalized, adjacent spacing over an octave penalized; options \"weights\" sets the prices (defaults 3/5/2/2, in semitones of movement, 0 removes a preference). The domain bound is each instrument's cheapest melodic line through its domains plus the soft bound, admissible and exact on singletons, so the optimum is exact -- but it does not see coverage coupling, so wide ranges and long progressions search hard: the demo (six parts, four chords, practical bands) takes about two thousand nodes, while the same ensemble over six chords took tens of thousands. Narrow each part's band to the role it plays. The result carries sounding parts, written parts (transposed), cost/movement/penalty, nodes, the resolved ensemble, and harmony-check findings on the sounding score, reported not hidden: in a doubled texture some findings are the checker's four-voice conventions speaking." } ;

HELP: orch-problem
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "ensemble" "instruments, high to low" }
  { "options" "options assoc" }
  { "problem" "a clp-problem" }
  { "pairs" "{ boolean signed-weight } pairs" }
  { "specs" "resolved instrument specs" } }
{ $description "The CLP problem behind orchestrate, with the reified soft booleans and their signed weights and the resolved instrument specs { name lo hi transpose comfortable }, for inspection or a different search. Every constraint is named with a Japanese description (coverage, no-double, balance cap, crossing, tendency, soft preferences, with chords and instruments)." } ;

HELP: orchestrate/explain
{ $values { "progression" "chords { pcs root-pc [bass] }" }
  { "ensemble" "instruments, high to low" }
  { "options" "options assoc" }
  { "explanation/f" "a clp-explanation or f" } }
{ $description "Why no assignment exists, or f when one does. The subset-minimal core names the conflicting rules; removing any one core rule makes the request satisfiable. Domains (ranges, bass tone, chord tones) are taken as given. Render with orch-explanation. (Japanese). Soft constraints are satisfiable by construction, so deletion drops them from any core." } ;

HELP: orch-instrument
{ $values { "instrument" "a name or spec" }
  { "spec" "{ name lo hi transpose comfortable }" } }
{ $description "Resolve one instrument: a table name to its practical sounding range and usual transposition, or a spec { name lo hi [transpose [comfortable]] } to the uniform form. Unknown names and inverted ranges are errors." } ;

HELP: orch-demo.
{ $description "Generate, print and verify the demo: I V7 I IV in C for flute, Bb clarinet and string quartet, movement 26, soft penalty -12, objective 14, with sounding and written pitches and harmony-check findings (one parallel octave between doublings)." } ;

HELP: orch-unsat-demo.
{ $description "Print explanations for two unsatisfiable requests: one cello that cannot cover bass and third at once, and two parts pinned to the root under a no-double rule with the third uncovered." } ;

ARTICLE: "music.clp-orchestra" "Orchestration assignment by CLP"
"The ensemble counterpart of music.clp-voice: assign chord tones to instruments with sounding ranges, transposing instruments, coverage and doubling rules, balance caps, no crossing, tendency resolutions, and soft preferences (root doubling rewarded, third doubling, uncomfortable range and wide spacing penalized) priced by reification into a movement objective. Unsatisfiable requests are explained by the same deletion core as voice leading. The optimum is exact under the stated rules and weights; the bound does not see coverage coupling, so practical per-part bands matter. See orch-demo. and orch-unsat-demo." ;

ABOUT: "music.clp-orchestra"
