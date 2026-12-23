USING: help.markup help.syntax ;
IN: factor.journal.trace

HELP: trace-quotation/vocabs
{ $values { "stack" "initial data stack, as an array" } { "quot" "a quotation" } { "vocabs" "a sequence of vocabulary name strings" } { "result" "a trace-result tuple" } }
{ $description "Single-step trace of quot on the given initial stack, headless: the walker machinery (tools.walker / tools.continuations) is driven synchronously through break-hook in the current thread, with no UI and no walker thread. Each step records the object about to execute, the data stack before and after it, and the call depth. The result also carries the final stack (f on error or truncation), the error object (f when the quotation completed) and the truncated flag; the last step's after is f when execution did not complete normally." }
{ $notes "Stepping rule: step into words of the named vocabularies, into the walker's step-into combinators (call, dip, if, execute, dispatch) and into the small kernel combinators (keep, bi, when, and kin, whose internal stops appear at a deeper depth); step over everything else. Stepping into everything is unusable: one + dives into generic dispatch internals. Limits: sequence combinators (each, map) are atomic unless their vocabulary is named, and naming it floods the trace with loop internals; locals words (::) show load-locals/get-local machinery; a break in traced code becomes a step point; the step limit bounds recorded steps, not time inside an atomic word, so a nonterminating atomic word still hangs (gate traces are bounded by the gate subprocess timeout). Traced code runs for real, with its side effects, on an isolated data stack." } ;

HELP: trace-quotation
{ $values { "stack" "initial data stack, as an array" } { "quot" "a quotation" } { "result" "a trace-result tuple" } }
{ $description "trace-quotation/vocabs with no named vocabularies: every word atomic except the default combinators, so only the quotation's own structure is stepped." } ;

HELP: trace-case/vocabs
{ $values { "case" "a declaration case assoc" } { "vocabs" "a sequence of vocabulary name strings" } { "result" "a trace-result tuple" } }
{ $description "Trace a declaration case's factor quotation on an empty stack, as differential testing runs it, stepping into words of vocabs. This is the gate-failure route: the gate traces cases under the proposal in its subprocess when proved/passed names are lost and returns the lines in the report." } ;

HELP: trace-case
{ $values { "case" "a declaration case assoc" } { "result" "a trace-result tuple" } }
{ $description "trace-case/vocabs with no named vocabularies." } ;

HELP: trace>lines
{ $values { "result" "a trace-result tuple" } { "lines" "a sequence of strings" } }
{ $description "Printable trace lines, one per step (number, depth indent, object, stack before and after) plus an outcome line: final stack, error, or truncation." } ;

HELP: trace.
{ $values { "result" "a trace-result tuple" } }
{ $description "Print trace>lines." } ;

HELP: set-trace-step-limit
{ $values { "n" "a positive integer" } }
{ $description "Bound recorded steps (default 1000). Reaching the limit abandons the traced execution and marks the result truncated, with no error reported. It does not bound time inside atomic words." } ;

ARTICLE: "factor.journal.trace" "Single-step trace"
"Headless single-step tracing of a quotation or a declaration case, for following a gate failure word by word. See " { $link trace-quotation/vocabs } " and " { $link trace-case/vocabs } "." ;

ABOUT: "factor.journal.trace"
