USING: help.markup help.syntax kernel sequences ;
IN: factor.clp

HELP: <clp>
{ $values { "problem" "a clp-problem" } }
{ $description "An empty finite-domain constraint problem." } ;

HELP: clp-var
{ $values { "problem" "a clp-problem" }
  { "name" "an integer or string variable name" }
  { "domain" "a sequence of candidate values" } }
{ $description "Declare a variable with its finite domain. Values may be any objects. Answers the problem, for chaining." } ;

HELP: constrain
{ $values { "problem" "a clp-problem" }
  { "vars" "variable names" }
  { "quot" "a quotation ( values -- ? )" } }
{ $description "Add a constraint: quot receives the values of vars, in order, as one array and answers whether the combination is allowed. Propagation keeps only values with a supporting combination of the other domains (generalized arc consistency), so wide constraints over large domains are expensive when a value truly has no support." } ;

HELP: constrain/named
{ $values { "problem" "a clp-problem" }
  { "vars" "variable names" }
  { "quot" "a quotation ( values -- ? )" }
  { "name" "a constraint name" }
  { "description" "a human-readable description or f" } }
{ $description "Add a named constraint. The name and description are what clp-explain reports when the constraint is part of a conflicting core; constrain names constraints constraint-N automatically." } ;

HELP: all-different
{ $values { "problem" "a clp-problem" }
  { "vars" "variable names" } }
{ $description "Constrain the variables to pairwise distinct values." } ;

HELP: reify
{ $values { "problem" "a clp-problem" }
  { "bool" "a boolean variable, domain within { 0 1 }" }
  { "vars" "variable names" }
  { "quot" "a quotation ( values -- ? )" } }
{ $description "Reification: bool = 1 exactly when quot holds over vars. One constraint over vars plus bool, so generalized arc consistency propagates both directions: fixing bool prunes vars to combinations of that truth value, and domains that force quot true or false fix bool. The boolean must already be declared with a domain inside { 0 1 }. Propagation strength is GAC over the extended variable set, with the same support-search cost as any wide constraint." } ;

HELP: reify/named
{ $values { "problem" "a clp-problem" }
  { "bool" "a boolean variable, domain within { 0 1 }" }
  { "vars" "variable names" }
  { "quot" "a quotation ( values -- ? )" }
  { "name" "a constraint name" }
  { "description" "a human-readable description or f" } }
{ $description "reify with a name and description, so clp-explain reports the reified constraint in a conflicting core like any other." } ;

HELP: reify-not
{ $values { "problem" "a clp-problem" }
  { "bool" "a boolean variable, domain within { 0 1 }" }
  { "vars" "variable names" }
  { "quot" "a quotation ( values -- ? )" } }
{ $description "bool = 1 exactly when quot fails over vars." } ;

HELP: reify-not/named
{ $values { "problem" "a clp-problem" }
  { "bool" "a boolean variable, domain within { 0 1 }" }
  { "vars" "variable names" }
  { "quot" "a quotation ( values -- ? )" }
  { "name" "a constraint name" }
  { "description" "a human-readable description or f" } }
{ $description "reify-not with a name and description for clp-explain." } ;

HELP: bool-not
{ $values { "problem" "a clp-problem" }
  { "b" "a boolean variable" }
  { "a" "a boolean variable" } }
{ $description "b is the negation of a." } ;

HELP: bool-and
{ $values { "problem" "a clp-problem" }
  { "b" "a boolean variable" }
  { "bs" "boolean variables" } }
{ $description "b = 1 exactly when every boolean in bs is 1; the empty conjunction is true." } ;

HELP: bool-or
{ $values { "problem" "a clp-problem" }
  { "b" "a boolean variable" }
  { "bs" "boolean variables" } }
{ $description "b = 1 exactly when some boolean in bs is 1; the empty disjunction is false." } ;

HELP: exactly-k
{ $values { "problem" "a clp-problem" }
  { "bs" "boolean variables" }
  { "k" "how many must be 1" } }
{ $description "Exactly k of the booleans are 1. Over reified booleans this counts how many of a list of conditions hold, the layer soft constraints are built from." } ;

HELP: at-most-k
{ $values { "problem" "a clp-problem" }
  { "bs" "boolean variables" }
  { "k" "the maximum count of 1s" } }
{ $description "At most k of the booleans are 1." } ;

HELP: at-least-k
{ $values { "problem" "a clp-problem" }
  { "bs" "boolean variables" }
  { "k" "the minimum count of 1s" } }
{ $description "At least k of the booleans are 1." } ;

HELP: clp-solve
{ $values { "problem" "a clp-problem" }
  { "solutions" "assignment hashtables, name to value" } }
{ $description "Every solution, in search order. Labeling is first-fail: branch on the smallest non-singleton domain after propagation." } ;

HELP: clp-solve/stats
{ $values { "problem" "a clp-problem" }
  { "solutions" "assignment hashtables" }
  { "nodes" "search nodes visited" } }
{ $description "clp-solve with the search size." } ;

HELP: clp-solve-first
{ $values { "problem" "a clp-problem" }
  { "solution/f" "an assignment hashtable or f" } }
{ $description "One solution, or f when unsatisfiable." } ;

HELP: clp-optimize
{ $values { "problem" "a clp-problem" }
  { "cost" "a quotation ( assignment -- bound )" }
  { "solution/f" "the best assignment or f" }
  { "cost/f" "its cost or f" }
  { "nodes" "search nodes visited" } }
{ $description "Branch and bound. cost receives the partial assignment (fixed variables only) and must lower-bound the cost of every completion; on a full assignment it is the cost. Candidate values are tried in bound order." } ;

HELP: clp-optimize/domains
{ $values { "problem" "a clp-problem" }
  { "cost" "a quotation ( domains -- bound )" }
  { "solution/f" "the best assignment or f" }
  { "cost/f" "its cost or f" }
  { "nodes" "search nodes visited" } }
{ $description "Branch and bound where cost receives the current domains (a hashtable of name to domain array), so the bound can price what unassigned variables must still cost instead of counting only what is already fixed. The bound must lower-bound every completion the domains still allow, including branch domains before propagation, and equal the cost when every domain is a singleton. music.clp-voice uses it with a per-voice shortest-path bound over the domains." } ;

HELP: clp-satisfiable?
{ $values { "problem" "a clp-problem" } { "?" "whether a solution exists" } }
{ $description "Satisfiability check, stopping at the first solution." } ;

HELP: clp-without
{ $values { "problem" "a clp-problem" }
  { "constraint" "a clp-constraint of the problem" }
  { "problem'" "the problem without it" } }
{ $description "The problem with one constraint removed by identity, for checking an explanation core." } ;

HELP: clp-explain
{ $values { "problem" "a clp-problem" }
  { "explanation/f" "a clp-explanation or f" } }
{ $description "Why a problem has no solution, or f when it is satisfiable. The explanation's core is a subset-minimal set of conflicting constraints found by deletion (each constraint tentatively dropped while the problem stays unsatisfiable), so removing any one core constraint makes the core satisfiable; smallest cardinality is not guaranteed, and domains are taken as given, so the core is empty when the domains alone conflict. wiped records a domain propagation emptied while solving the core (variable, domain before, the constraint that emptied it, variables fixed at that point); under branching it is one concrete dead end. checks counts satisfiability checks spent: one per constraint plus the core solve, each potentially a full search." } ;

HELP: clp-core-minimal?
{ $values { "problem" "a clp-problem" }
  { "explanation" "a clp-explanation" }
  { "?" "whether the core verifies" } }
{ $description "Verify an explanation by re-solving: the core alone is unsatisfiable and removing any one core constraint is satisfiable." } ;

HELP: clp-explanation-lines
{ $values { "explanation" "a clp-explanation" }
  { "lines" "text lines" } }
{ $description "The explanation as English text lines." } ;

HELP: clp-explanation.
{ $values { "explanation" "a clp-explanation" } }
{ $description "Print the explanation lines." } ;

ARTICLE: "factor.clp"
"CLP(FD) core prototype"
"A small finite-domain constraint solver in the spirit of SWI-Prolog's library(clpfd), built 2026-12-31 after evaluating what SWI-Prolog offers Factor: extra/logic answers relation queries but has no domains, propagation or labeling, so generation problems need this layer. Constraints are quotations over value arrays; propagation is generalized arc consistency with a worklist; labeling is first-fail; optimization is branch and bound over a caller-supplied lower bound. Limits: support search enumerates combinations (reification inherits that cost), failure explanation is deletion-based (subset-minimal core, one satisfiability check per constraint), and bound correctness is the caller's contract. Reification (reify, reify-not, bool-not/and/or, exactly-k and friends) ties booleans to quotations under the same GAC propagation, which is what soft constraints are built from. music.clp-voice is the first consumer."
{ $subsections <clp> clp-var constrain constrain/named
  all-different reify reify/named reify-not
  reify-not/named bool-not bool-and bool-or
  exactly-k at-most-k at-least-k
  clp-solve clp-solve/stats
  clp-solve-first clp-satisfiable? clp-without
  clp-explain clp-core-minimal?
  clp-explanation-lines clp-explanation.
  clp-optimize clp-optimize/domains } ;

ABOUT: "factor.clp"
