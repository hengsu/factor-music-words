USING: help.markup help.syntax ;
IN: factor.caps.project

ARTICLE: "factor.caps.project" "Caps declarations for the project"
"The " { $vocab-link "factor.caps.project" } " vocabulary holds generated needs/fails declarations for every public word of the main project vocabularies, with a needs ceiling per vocabulary, derived from " { $vocab-link "factor.caps.leaves" } " by generate.factor in the same directory. The declarations are static contract: if code later reaches a new leaf, " { $link caps-violations } " names the under-declared words until the change is reviewed and the generator re-run. Pure vocabularies (music, music.forms, music.notation.microtonal, music.notation.percussion, music.notation.pitches, music.notation.sounding) carry an empty ceiling. Demo vocabularies are excluded because the caps demo under-declares deliberately." ;

ABOUT: "factor.caps.project"
