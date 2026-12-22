USING: help.markup help.syntax ;
IN: factor.journal

HELP: start-journal
{ $values { "path" "a pathname string" } }
{ $description "Registers the journal observer and appends one JSON line per compilation unit that touches project vocabularies (name prefixes in " { $link journal-project-prefixes } ", default " { $snippet "\"music\"" } " and " { $snippet "\"factor.\"" } ") to the file at path. Each entry carries a sequence number, timestamp, previous-entry hash and its own hash (FNV-1a chain; tamper evidence, not cryptography), provenance and its quality, a suppressed flag, the project definitions (vocabulary, name, kind, forgotten flag, stack effect, source with acquisition route and quality mark, provenance and its quality), and a per-vocabulary count summary of non-project definitions. Units with neither are skipped. Observer failures are caught, kept in " { $link journal-errors } ", and never break the compilation unit. Starting clears any provenance and suppression marks." }
{ $notes "Source routes, in decreasing fidelity: lean-source (exact, captured by V:/V::), file (slice from the definition location to the next line ending in ;, a heuristic), prettyprint (lossy rendering of the definition body). Provenance is explicit when a mark is set with " { $link set-journal-provenance } " or " { $link with-journal-provenance } " (verification reloads and the agent entry points mark themselves), and otherwise inferred per definition from its location: a file location records \"file\", none records \"listener\" (eval and runtime definition clear the location). The entry-level provenance is the mark, else the single inferred value over the unit, else \"mixed\"; the per-definition fields stay precise either way, except vocabulary objects, whose location is where the vocabulary was first defined rather than how this unit entered, so they inherit the unit value. Inference can misattribute a definition whose location survives from an earlier load, which is why the quality field distinguishes explicit from inferred. Marks are global and set before the defining unit: a definition inside a quotation is parsed before any runtime combinator runs, so the with- forms only cover runtime definition. Restarting on an existing file resumes the chain: sequence and previous hash are inherited from the last entry. A missing or empty file starts from genesis; a last line that does not parse as an entry with integer seq and string hash is refused with an error, never silently restarted." } ;

HELP: stop-journal
{ $description "Removes the journal observer." } ;

HELP: set-journal-provenance
{ $values { "provenance/f" "a string, or f to clear the mark" } }
{ $description "Marks subsequent entries with this explicit provenance (for example agent or verification) until changed or cleared with f. With no mark, provenance is inferred per definition (file / listener) and recorded with quality inferred." } ;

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
{ $description "Marks subsequent entries suppressed (verification-derived reloads). They are recorded, not dropped." } ;

HELP: record-journal-note
{ $values { "note" "an assoc of JSON values" } { "provenance" "a string" } { "seq/f" "the entry sequence number, or f when no journal is running" } }
{ $description "Records a note entry: an explicit-provenance journal entry with no definitions, carrying the note assoc. The agent proposal gate records each proposal and its verdict this way, accepted or rejected, so the journal holds the decision beside the definitions it admitted. The note is part of the hashed canonical form; entries written before note entries existed still recompute to their recorded hash." } ;

ARTICLE: "factor.journal" "Definition journal (J1 prototype)"
"One observer on compiler.units definition-observers records each compilation unit as one hash-chained JSON line. Provenance is explicit when marked, otherwise inferred per definition from its location (file / listener). See " { $link start-journal } "." ;

ABOUT: "factor.journal"
