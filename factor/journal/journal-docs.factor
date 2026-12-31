USING: help.markup help.syntax ;
IN: factor.journal

HELP: start-journal
{ $values { "path" "a pathname string" } }
{ $description "Starts the default journal on path (replacing any previous default journal; other journals keep recording) and appends one JSON line per compilation unit that touches project vocabularies (name prefixes in " { $link journal-project-prefixes } ", default " { $snippet "\"music\"" } " and " { $snippet "\"factor.\"" } ") to the file at path. Each entry carries a sequence number, timestamp, previous-entry hash and its own hash (FNV-1a chain; tamper evidence, not cryptography), a hash-version (2 for current entries; absent on older ones), provenance and its quality, a suppressed flag, the project definitions (vocabulary, name, kind, forgotten flag, stack effect, source with acquisition route and quality mark, provenance and its quality), and a per-vocabulary count summary of non-project definitions. Units with neither are skipped. Observer failures are caught, kept in " { $link journal-errors } ", and never break the compilation unit. Starting clears the global provenance and suppression marks. For several journals at once, see " { $link <journal> } "." }
{ $notes "Source routes, in decreasing fidelity: lean-source (exact, captured by V:/V::), slice-parser (exact definition range cut by factor.journal.slice lexing the definition's file and matching the form starting on its location line with its name, so several definitions on one line and semicolons inside strings or comments slice correctly; quality slice-parser), file (heuristic slice from the definition location to the next line ending in ;, quality slice, used only when the parser route is unavailable -- file gone, scan failure on raw-text forms such as STRING:, or no matching form -- and the route recorded by entries from before parser slicing), prettyprint (lossy rendering of the definition body). Provenance is explicit when a mark is set with " { $link set-journal-provenance } " or " { $link with-journal-provenance } " (verification reloads and the agent entry points mark themselves), and otherwise inferred per definition from its location: a file location records \"file\", none records \"listener\" (eval and runtime definition clear the location). The entry-level provenance is the mark, else the single inferred value over the unit, else \"mixed\"; the per-definition fields stay precise either way, except vocabulary objects, whose location is where the vocabulary was first defined rather than how this unit entered, so they inherit the unit value. Inference can misattribute a definition whose location survives from an earlier load, which is why the quality field distinguishes explicit from inferred. The marks set through this global API are global -- they describe how a definition entered the image, so they apply to every active journal -- and are set before the defining unit: a definition inside a quotation is parsed before any runtime combinator runs, so the with- forms only cover runtime definition. A journal may also carry its own marks (" { $link journal-set-provenance } "), which override the global provenance mark, or add suppression, for that journal only. The version 2 hash covers the suppressed flag and every recorded definition field, including the source body and stack effect, so rewriting any of them after the fact breaks recomputation (version 1 covered only vocab, name, provenance and source-hash per definition, and left suppressed outside). Entries without hash-version verify under version 1 exactly as written, so older journals need no migration; new entries appended to them are version 2 and chain onto the old tail. Recomputing every hash from some point on still defeats the chain alone -- it is tamper evidence, not cryptography. Truncating the head is detected by the genesis check in verify-journal-chain (factor.journal.replay), and a whole-chain rewrite is detected by checking against a tail hash kept outside the journal: journal-anchor / verify-journal-anchored there, with the anchoring procedure (daily ledger hash chain plus milestone publication) in factor/journal/ANCHORS.md. Entries after the last anchor are an unanchored interval until the next anchor is recorded. Restarting on an existing file resumes the chain: sequence and previous hash are inherited from the last entry. A missing or empty file starts from genesis; a last line that does not parse as an entry with integer seq and string hash is refused with an error, never silently restarted." } ;

HELP: stop-journal
{ $description "Stops the default journal. Other active journals keep recording; the observer is removed when the last journal stops." } ;

HELP: journal
{ $class-description "A journal object: its file (path>>), chain state (seq>>, prev-hash>>), the vocabulary name prefixes it records in full (prefixes>>), its observer errors (errors>>), its write lock (lock>>), its own provenance and suppression marks (provenance>>, suppressed?>>), and whether it is recording (active?>>). Several journals can record simultaneously, each with its own file, prefixes and hash chain; one observer dispatches every compilation unit to all of them. Entry building and appending are serialized by the journal's lock, so concurrent note calls from threads, or an observer record racing a note, produce intact lines in a valid chain. (Concurrent definition itself is already serialized by Factor: a compilation unit in one thread blocks while another unit is open, measured on 0.102; the lock covers the record paths that can genuinely race.)" } ;

HELP: <journal>
{ $values { "path" "a pathname string" } { "prefixes" "a sequence of vocabulary name prefixes" } { "journal" "a journal object" } }
{ $description "Creates a journal for path, recording vocabularies whose names start with one of prefixes in full and summarizing the rest. The chain resumes from the file's last entry; a corrupt tail is refused. The journal does not record until " { $link journal-start } "." } ;

HELP: journal-start
{ $values { "journal" "a journal object" } }
{ $description "Starts recording in this journal, alongside any others already active. Starting an already-active journal is a no-op." } ;

HELP: journal-stop
{ $values { "journal" "a journal object" } }
{ $description "Stops recording in this journal; other journals are unaffected. Stopping an inactive journal is a no-op. The chain state stays in the object, so starting again resumes where it left off." } ;

HELP: active-journals
{ $values { "journals" "a sequence of journal objects" } }
{ $description "The journals currently recording, including the default journal when it is running." } ;

HELP: default-journal
{ $values { "journal/f" "the default journal object, or f" } }
{ $description "The journal driven by the global API (" { $link start-journal } " and friends), or f when none is running." } ;

HELP: default-journal-prefixes
{ $values { "prefixes" "a sequence of vocabulary name prefixes" } }
{ $description "The prefixes the default journal records in full: music and factor.." } ;

HELP: journal-set-provenance
{ $values { "journal" "a journal object" } { "prov" "a string, or f to clear the mark" } }
{ $description "Sets this journal's own provenance mark, overriding the global mark for this journal only. Clearing it with f restores the global mark, or inference when no global mark is set." } ;

HELP: journal-set-suppressed
{ $values { "journal" "a journal object" } { "?" "a boolean" } }
{ $description "Sets this journal's own suppression mark: entries are recorded suppressed in this journal in addition to any global suppression." } ;

HELP: journal-with-provenance
{ $values { "journal" "a journal object" } { "provenance" "a string" } { "quot" "a quotation" } }
{ $description "Runs quot with this journal's own provenance mark set, restoring the previous mark afterwards. Other journals see the global mark, or inference." } ;

HELP: journal-with-suppressed
{ $values { "journal" "a journal object" } { "quot" "a quotation" } }
{ $description "Runs quot with this journal's own suppression mark set, restoring the previous mark afterwards." } ;

HELP: journal-record-note
{ $values { "journal" "a journal object" } { "note" "an assoc of JSON values" } { "provenance" "a string" } { "seq/f" "the entry sequence number, or f when the journal is not active" } }
{ $description "Records a note entry in this journal. Safe to call concurrently from threads; the journal's write lock serializes the chain." } ;

HELP: set-journal-provenance
{ $values { "provenance/f" "a string, or f to clear the mark" } }
{ $description "Sets the global provenance mark: subsequent entries in every active journal (that carries no mark of its own) get this explicit provenance (for example agent or verification) until changed or cleared with f. With no mark, provenance is inferred per definition (file / listener) and recorded with quality inferred." } ;

HELP: with-journal-provenance
{ $values { "provenance" "a string" } { "quot" "a quotation" } }
{ $description "Runs quot with this explicit provenance mark, restoring the previous mark afterwards. Covers runtime definition (eval, run-file); definitions inside the quotation itself are parsed before it runs." } ;

HELP: with-agent-provenance
{ $values { "quot" "a quotation" } }
{ $description "Runs quot with explicit provenance \"agent\". Agent-proposed definitions enter through this mark (or " { $link agent-define } " / " { $link agent-run-file } ") so they are never inferred." } ;

HELP: agent-define
{ $values { "source" "Factor source text, including its IN: line" } }
{ $description "Evaluates agent-proposed source with explicit provenance \"agent\"." } ;

HELP: agent-run-file
{ $values { "path" "a pathname string" } }
{ $description "Runs a file of agent-proposed definitions with explicit provenance \"agent\"." } ;

HELP: set-journal-suppressed
{ $values { "?" "a boolean" } }
{ $description "Sets the global suppression mark: subsequent entries in every active journal are recorded suppressed (verification-derived reloads). They are recorded, not dropped." } ;

HELP: record-journal-note
{ $values { "note" "an assoc of JSON values" } { "provenance" "a string" } { "seq/f" "the entry sequence number, or f when no journal is running" } }
{ $description "Records a note entry: an explicit-provenance journal entry with no definitions, carrying the note assoc. The agent proposal gate records each proposal and its verdict this way, accepted or rejected, so the journal holds the decision beside the definitions it admitted. The note is part of the hashed canonical form; entries written before note entries existed still recompute to their recorded hash." } ;

ARTICLE: "factor.journal" "Definition journal (J1 prototype)"
"One observer on compiler.units definition-observers dispatches each compilation unit to every active journal object; each journal appends it as one hash-chained JSON line to its own file, serialized by its write lock. Provenance is explicit when marked (globally, or per journal), otherwise inferred per definition from its location (file / listener). See " { $link start-journal } " and " { $link <journal> } "." ;

ABOUT: "factor.journal"
