USING: help.markup help.syntax ;
IN: factor.journal.status

HELP: word-status
{ $values { "word" "a word object" } { "assoc" "status assoc" } }
{ $description "One-screen status of a word, joining what crossref, the definition journal and the verification queue each know: vocabulary, name, exists flag, stack effect, definition location (where), current source with acquisition route and quality (lean-source exact, slice-parser exact range, prettyprint lossy), referrers in the loaded image (crossref smart-usage), recent journal changes (at most five, newest last) from every active journal, the vocabulary's verification state (as in verify-status), and the declared laws and cases mentioning the word (by Factor name or its camelCase Lean name). Unknowns are explicit: no journal running, a vocabulary the verify queue does not know (state unknown), and no declarations each carry a note instead of an empty section." }
{ $notes "Referrers are image-based, like SwiftForth WHERE: only loaded code is searched, and computing the usage index can take seconds on a large image. Journal history covers only units the journal recorded (project vocabularies in full); a word defined before the journal started has no changes to show. Law and case matching is textual mention, not dependency analysis." } ;

HELP: word-status-from
{ $values { "word" "a word object" } { "path" "a journal pathname string" }
  { "assoc" "status assoc" } }
{ $description "As word-status, with journal history read from the journal file at path whether or not a journal is running on it. A missing or unreadable file is reported as a note." } ;

HELP: word-status/named
{ $values { "vocab" "a vocabulary name string" }
  { "name" "a word name string" } { "assoc" "status assoc" } }
{ $description "word-status by vocabulary and name. A word that does not exist is reported with exists=f; journal, verification and laws-cases sections are still filled from the names alone." } ;

HELP: word-status/named-from
{ $values { "vocab" "a vocabulary name string" }
  { "name" "a word name string" }
  { "path" "a journal pathname string" }
  { "assoc" "status assoc" } }
{ $description "word-status/named with journal history read from path." } ;

HELP: word-status.
{ $values { "word" "a word object" } }
{ $description "Print word-status, one section per line." } ;

HELP: word-status/named.
{ $values { "vocab" "a vocabulary name string" }
  { "name" "a word name string" } }
{ $description "Print the status of the named word, or that it is not defined, with journal and verification sections." } ;

ARTICLE: "factor.journal.status" "Word status"
"The " { $vocab-link "factor.journal.status" } " vocabulary is the SwiftForth WHERE/LOCATE analogue for the definition journal: " { $link word-status } " joins a word's current definition, its referrers in the loaded image, its recent journal changes, its vocabulary's verification state, and the laws and cases mentioning it into one assoc, with " { $link word-status. } " printing it. Unknowns (no journal running, vocabulary never queued, no declarations) are stated rather than smoothed over."
{ $subsections word-status word-status-from word-status/named word-status/named-from word-status. word-status/named. } ;

ABOUT: "factor.journal.status"
