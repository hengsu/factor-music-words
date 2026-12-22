USING: help.markup help.syntax ;
IN: factor.journal.gate

HELP: agent-propose
{ $values { "vocab" "a vocabulary name" } { "source" "self-contained Factor source text" } { "report" "an assoc" } }
{ $description "Agent proposal gate. The proposal is evaluated and verified in a fresh subprocess before anything is stacked onto the current image: the subprocess verifies the vocabulary as it stands (baseline, when it carries Lean declarations), loads the proposal as a compile check, then verifies a shadow file -- the vocabulary's main source with the definitions the proposal replaces removed, plus the proposal text -- through the bridge's closure and merge helpers, so laws and cases see the proposed bodies. On acceptance the proposal is applied here through agent-define with explicit agent provenance; on rejection nothing is applied. Either way the proposal and verdict are recorded as a journal note entry when a journal is running. Human listener definitions are not gated." }
{ $notes "Default criteria: the proposal compiles, and for a declared vocabulary it loses no proved/passed names against the baseline and introduces no new verification errors. An undeclared vocabulary gets a compile-only gate, reported as mode compile-only. Limits: only word definitions (: :: V: V::) are recognised as replaceable in the shadow file, by the same line heuristic as the journal's file slice; a replaced definition living in a non-main source file, or a TUPLE:/GENERIC:/M: redefinition, surfaces as a translation or compile error rather than a clean verdict. The baseline is the files as they stand, not unrecorded listener state in the current image, so a proposal that passes can still fail to apply here; that is reported as apply-error with applied=f. Verification takes seconds (two Lean runs for a declared vocabulary); the subprocess timeout is gate-timeout-seconds, default 180." } ;

HELP: agent-propose-file
{ $values { "vocab" "a vocabulary name" } { "path" "a pathname string" } { "report" "an assoc" } }
{ $description "Proposes the definitions in a file for vocab through the same gate as agent-propose." } ;

HELP: set-gate-allow-regression
{ $values { "?" "a boolean" } }
{ $description "Gate criteria switch: when true, a compiling proposal that regresses proved/passed names is accepted anyway, with the regression named in the report and journal note. Default false." } ;

ARTICLE: "factor.journal.gate" "Agent proposal gate (G)"
"Agent proposals are verified in a subprocess before stacking; human definitions stay record + verify-after. See " { $link agent-propose } "." ;

ABOUT: "factor.journal.gate"
