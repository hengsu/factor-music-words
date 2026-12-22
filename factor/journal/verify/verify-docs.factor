USING: help.markup help.syntax ;
IN: factor.journal.verify

HELP: start-verify-queue
{ $description "Registers the verification observer and spawns the debounce worker. A compilation unit touching a project vocabulary (prefixes in journal-project-prefixes, default music and factor.) that carries Lean declarations queues that vocabulary; after " { $link verify-debounce-seconds } " of quiet the worker verifies it with verify-factor-vocab, caches the report by a hash of the whole bridge closure (the vocabulary plus the project vocabularies verify-factor-vocab pulls in through USING:/USE:; each member contributes source contents, declared source files, type environment, laws, cases and declared prelude contents), and reports only regressions: proved or passed names lost versus the previous report, kept in " { $link verify-regressions } " and printed. The first report for a vocabulary is a baseline and never a regression. Verification reloads source files; those units are journaled suppressed with provenance verification, collected as pending, and requeued afterwards, where the cache makes the echo cheap and a genuine edit during verification is not lost." }
{ $notes "Dependency invalidation (V2): when a vocabulary changes, declared vocabularies known to the queue whose bridge closure contains it are requeued and marked stale until re-verification completes; verify-status shows per-vocabulary state (stale, unverified, unsupported, unproved, proved) with the last report's names and dependencies. The closure is the bridge's own USING:/USE: closure, the same dependency definition verification uses, so the two cannot disagree; qualified vocab:word references without USING:/USE: are not followed, matching the bridge. Limits: only vocabularies with in-file declarations are queued automatically, and only dependents the queue already knows (queued or verified once) are invalidated (V:-only words keep the opt-in auto-verify hook); verification is file-based, so a listener redefinition is overwritten by the reload it triggers; state is global, one queue per image. A synchronous verification takes seconds (Lean startup), which is why the queue is asynchronous with debounce and cache; drain-verify-queue runs pending work in the calling thread for tests and manual use." } ;

HELP: stop-verify-queue
{ $description "Stops the worker and removes the verification observer." } ;

HELP: queue-verify
{ $values { "name" "a vocabulary name" } }
{ $description "Queues a vocabulary for verification by hand." } ;

HELP: drain-verify-queue
{ $description "Processes every queued vocabulary now, in the calling thread, including verification-echo requeues, so stale is cleared when it returns. Bounded rounds: a vocabulary whose verification keeps throwing and echoing stays queued and stale instead of looping forever." } ;

HELP: verify-status
{ $values { "entries" "an array of assocs, one per known vocabulary" } }
{ $description "Per-vocabulary verification state: vocab, state (stale between a change and its re-verification, otherwise unverified, unsupported, unproved or proved), stale flag, the last report's proved, unproved, unsupported, passed and failed names, and the dependency closure from that report." } ;

HELP: verify-status.
{ $description "Prints verify-status, one line per known vocabulary." } ;

ARTICLE: "factor.journal.verify" "Async verification queue (V1+V2 prototype)"
"The second consumer of definition-observers, beside the journal. See " { $link start-verify-queue } "." ;

ABOUT: "factor.journal.verify"
