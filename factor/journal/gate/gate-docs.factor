USING: help.markup help.syntax ;
IN: factor.journal.gate

HELP: agent-propose
{ $values { "vocab" "a vocabulary name" } { "source" "self-contained Factor source text" } { "report" "an assoc" } }
{ $description "Agent proposal gate. The proposal is evaluated and verified in a fresh subprocess before anything is stacked onto the current image: the subprocess verifies the vocabulary as it stands (baseline, when it carries Lean declarations), loads the proposal as a compile check, then verifies a shadow file -- the vocabulary's main source with the definitions the proposal replaces removed, plus the proposal text -- through the bridge's closure and merge helpers, so laws and cases see the proposed bodies. On acceptance the proposal is applied here through agent-define with explicit agent provenance; on rejection nothing is applied. Either way the proposal and verdict are recorded as a journal note entry when a journal is running. Human listener definitions are not gated. The report's traces assoc maps cases (at most three) to single-step trace lines replayed under the proposal definitions in the subprocess, stepping into the proposal vocabulary, whenever proved/passed names are lost; print them with gate-report-traces. Lost cases come first; a law-only failure traces the vocabulary's cases, since a case still passes differential testing when Factor and Lean change together and the replay shows the new computation. Cases declared by dependency vocabularies are skipped." }
{ $notes "Default criteria: the proposal compiles, and for a declared vocabulary it loses no proved/passed names against the baseline and introduces no new verification errors. An undeclared vocabulary gets a compile-only gate, reported as mode compile-only. Limits: only word definitions (: :: V: V:: MACRO: SYNTAX:) are recognised as replaceable in the shadow file. Proposal names and the replaced definitions' ranges come from factor.journal.slice lexing the source, so several definitions on one line, semicolons inside strings and comments between definitions behave; source the scanner cannot bound (raw-text forms such as STRING:) falls back to a line heuristic recognising only : :: V: V:: chunks. A replaced definition living in a non-main source file, or a TUPLE:/GENERIC:/M: redefinition, surfaces as a translation or compile error rather than a clean verdict. The Lean translator's own definition splitter is still line-based, so a proposal shape the shadow construction now handles (several definitions on one line, a semicolon inside a string) can still fail verification in translation rather than in the shadow. The baseline is the files as they stand, not unrecorded listener state in the current image, so a proposal that passes can still fail to apply here; that is reported as apply-error with applied=f. Verification takes seconds (two Lean runs for a declared vocabulary); the subprocess timeout is gate-timeout-seconds, default 180." } ;

HELP: agent-propose-file
{ $values { "vocab" "a vocabulary name" } { "path" "a pathname string" } { "report" "an assoc" } }
{ $description "Proposes the definitions in a file for vocab through the same gate as agent-propose." } ;

HELP: gate-report-traces.
{ $values { "report" "an agent-propose report assoc" } }
{ $description "Print the single-step traces in a gate report: each traced case replayed word by word under the proposal definitions, with the data stack before and after every step. Prints nothing when the report carries no traces." } ;

HELP: set-gate-allow-regression
{ $values { "?" "a boolean" } }
{ $description "Gate criteria switch: when true, a compiling proposal that regresses proved/passed names is accepted anyway, with the regression named in the report and journal note. Default false." } ;

ARTICLE: "factor.journal.gate" "Agent proposal gate (G)"
"Agent proposals are verified in a subprocess before stacking; human definitions stay record + verify-after. See " { $link agent-propose } "." ;

ABOUT: "factor.journal.gate"
