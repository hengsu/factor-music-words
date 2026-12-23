USING: help.markup help.syntax ;
IN: factor.journal.ffi

HELP: ffi-scan-text
{ $values { "text" "Factor source text" }
  { "vocab" "vocabulary in force before any IN:, or f" }
  { "path" "pathname string recorded on each entry" }
  { "assoc" "assoc with entries and libraries" } }
{ $description "Lex one source text with Factor's own lexer and inventory its FFI declarations. Entries cover FUNCTION:, FUNCTION-ALIAS:, CALLBACK:, C-GLOBAL:, &:, DLL\"...\" and INITIALIZE-ALIEN:, each an assoc with kind, name (the Factor word name; the C name for FUNCTION:), c-name, signature (normalised: return type, C name, parameter list as written), return-type, parameters, library (the LIBRARY: in force, or f), vocab (IN: in force, else the given vocab), path, line, lean-boundary (always \"unverified\": the declaration is a claim about a C signature, not a check of it, and the Lean bridge has no translation for an alien call) and boundary-note. Libraries cover LIBRARY: and C-LIBRARY: with kind, name, mapping (the C-LIBRARY: object as written, else f), vocab, path and line; only LIBRARY: sets the current library. C type declarations (TYPEDEF:, C-TYPE:, STRUCT:, UNION:, ENUM:) define no callable boundary and are not inventoried. Comments, string bodies and POSTPONE:/CHAR:/\\ literals never produce entries; a declaration inside << >> or a quotation does, matching the parser." }
{ $notes "Throws on a malformed declaration or an unterminated string or bracketed form, rather than half-recording it. Source lexing is deliberate: a runtime scan would have to load every vocabulary first (side effects, platform libraries, unloadable vocabularies silently missing) and guess declarations back out of alien-invoke quotations, since no word property records a FUNCTION: declaration." } ;

HELP: ffi-inventory
{ $values { "root" "project root pathname string" }
  { "assoc" "inventory assoc" } }
{ $description "Inventory every .factor file under root, recursively (.git and node_modules excluded), reading files only -- nothing is loaded or executed. The assoc holds root, files-scanned, entries and libraries (as in ffi-scan-text, in path then source order; a file with no IN: gets its vocabulary from its path under root), errors (path/message pairs for files that failed to scan; the rest still count), count, count-by-library and count-by-kind. A library key of \"(none)\" counts entries declared before any LIBRARY:." } ;

HELP: ffi-inventory.
{ $values { "root" "project root pathname string" } }
{ $description "Print ffi-inventory: the total, counts by library and by kind, one line per entry (library, kind, name, signature, vocabulary, path:line), then any scan errors." } ;

ARTICLE: "factor.journal.ffi" "FFI inventory"
"The " { $vocab-link "factor.journal.ffi" } " vocabulary enumerates every alien boundary declared in project source -- " { $link ffi-inventory } " over a tree, " { $link ffi-scan-text } " over one text, " { $link ffi-inventory. } " to print it -- so the set of unverified boundaries facing the Lean bridge is data, not folklore. At the time of writing the project declares none: the inventory of the repository root is empty, and the only FUNCTION:/LIBRARY: text in the tree is the introductory book's worked example, which is Markdown, not a vocabulary. The scanner exists so that stays checkable as the project grows."
{ $subsections ffi-scan-text ffi-inventory ffi-inventory. } ;

ABOUT: "factor.journal.ffi"
