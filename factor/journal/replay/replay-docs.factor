USING: help.markup help.syntax ;
IN: factor.journal.replay

HELP: read-journal
{ $values { "path" "a pathname string" } { "entries" "a sequence of entry assocs" } }
{ $description "Reads a journal file as a sequence of JSON entry assocs." } ;

HELP: verify-journal-chain
{ $values { "path" "a pathname string" } { "report" "an assoc" } }
{ $description "Verifies hash-chain linkage and recomputes every entry hash from its recorded fields. The head must be seq 1 chained to genesis, so truncating the head is detected; sequence gaps, broken links and altered entries are too. The report carries ok, entries, anchor, genesis-ok, tail-seq, tail-hash, broken-seq and reason; the first broken link is reported. Recomputing every hash after an alteration still passes this check alone -- the chain is tamper evidence, not cryptography -- so check whole journals against an anchor kept outside the journal with " { $link verify-journal-anchored } "." } ;

HELP: verify-journal-chain/fragment
{ $values { "path" "a pathname string" } { "report" "an assoc" } }
{ $description "Like " { $link verify-journal-chain } ", but for a fragment cut from the middle of a journal: the first entry's prev is taken as the anchor and the head is not checked against genesis, so a truncated head is not detected. Use only when the file is known to be a fragment." } ;

HELP: journal-anchor
{ $values { "path" "a pathname string" } { "anchor" "an assoc" } }
{ $description "The anchor pair for a journal file as it stands: entries, tail-seq and tail-hash. Recording this outside the journal (a ledger hash chain, a published anchors file; see factor/journal/ANCHORS.md) fixes the whole history up to tail-seq, because the tail hash commits to every earlier entry through the prev chain." } ;

HELP: verify-journal-anchored
{ $values { "path" "a pathname string" } { "anchor-seq" "a sequence number" } { "anchor-tail-hash" "a hash string" } { "report" "an assoc" } }
{ $description "Verifies a journal against an anchor recorded earlier outside it: the entry at anchor-seq must still carry anchor-tail-hash. This detects what chain verification alone cannot -- a forged entry appended with a correctly recomputed hash, and any alteration followed by recomputing every later hash -- for the anchored prefix. Entries after anchor-seq are the unanchored interval: reported, not vouched for. The report is the chain report plus anchor-ok, anchored-through (the seq the anchor vouches for, f when it does not match) and unanchored-entries; ok requires both chain and anchor." } ;

HELP: verify-journal-anchored/exact
{ $values { "path" "a pathname string" } { "anchor-seq" "a sequence number" } { "anchor-tail-hash" "a hash string" } { "report" "an assoc" } }
{ $description "Exact form of " { $link verify-journal-anchored } ": the journal must end exactly at the anchor, so a forged entry appended with a correctly recomputed hash fails instead of sitting in the unanchored interval. Use when the journal is not expected to have grown since the anchor was recorded (a milestone check); for a journal still being written, the unanchored interval is normal and " { $link verify-journal-anchored } " is the right form." } ;

HELP: journal-state-at
{ $values { "entries" "a sequence of entry assocs" } { "seq" "a sequence number" } { "state" "an assoc" } }
{ $description "Folds entries up to seq into the definition state they leave behind, keyed by \"vocab:name\". Vocabulary objects are not state; forgotten definitions are removed." } ;

HELP: replay-journal-prefix
{ $values { "path" "a pathname string" } { "seq" "a sequence number" } { "report" "an assoc" } }
{ $description "Replays the journal prefix in the current image, re-evaluating recorded sources in recorded order. This changes definitions; use " { $link reconstruct-journal } " when the current image must stay untouched. Per-definition results and errors are in the report." }
{ $notes "Replay fidelity is the recorded source quality. exact/slice/slice-parser sources are definition text replayed under IN: <vocab>; the original USING: is not recorded, so a source needing other vocabularies can fail to parse and is reported. lossy sources are prettyprinted bodies: with a recorded effect they are redefined textually, without one the body quotation is parsed and defined directly. A lossy body that does not parse back is unreplayable and reported." } ;

HELP: reconstruct-journal
{ $values { "path" "a pathname string" } { "seq" "a sequence number" } { "report" "an assoc" } }
{ $description "Reconstruction check: replays the journal prefix into a fresh Factor subprocess and compares the resulting definitions with the state the journal records at seq. Each definition reports status match, mismatch, missing or unreplayable. Lossy entries are checked by body hash (source-checked); exact/slice/slice-parser entries by existence and effect only, because their recorded source is definition text, not a body rendering. Definitions forgotten at or before seq are checked absent. The subprocess runs with the current directory as its vocabulary root and closed stdin." } ;

HELP: journal-branch-probe
{ $values { "path" "a pathname string" } { "seq" "a sequence number" } { "probe" "Factor source text" } { "report" "an assoc" } }
{ $description "Branching probe: replays the journal prefix in a subprocess and evaluates probe source there, returning its printed output in probe-output. The current image and the journal are untouched." } ;

HELP: rollback-journal-to
{ $values { "path" "a pathname string" } { "seq" "a sequence number" } { "report" "an assoc" } }
{ $description "Definition-level rollback: restores the state at seq in the current image. Definitions present at seq are redefined from their recorded sources in recorded order; definitions touched after seq and absent at seq are forgotten; definitions the journal never touched are left alone. History is not rewritten: the rollback is recorded as new journal entries with explicit provenance \"rollback\", starting the journal on path if needed and restoring the previous recording state afterwards. Refuses to run on a broken chain. Replay fidelity limits apply as in " { $link replay-journal-prefix } "." } ;

ARTICLE: "factor.journal.replay" "Journal replay (J2)"
"Chain verification, reconstruction checking in a fresh subprocess, branching probes, and definition-level rollback over the definition journal. See " { $link verify-journal-chain } ", " { $link reconstruct-journal } " and " { $link rollback-journal-to } "." ;

ABOUT: "factor.journal.replay"
