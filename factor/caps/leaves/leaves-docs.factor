USING: help.markup help.syntax ;
IN: factor.caps.leaves

ARTICLE: "factor.caps.leaves" "Caps leaf annotations"
"The " { $vocab-link "factor.caps.leaves" } " vocabulary annotates the standard-library leaf words this project calls (console and file io, clock, threads, processes, environment, in-place mutation) plus failure-only leaves (division, indexing), so the " { $vocab-link "factor.caps" } " checker can propagate needs/fails through real call graphs. Randomness leaves are annotated although no project word calls them yet. No project word calls a network or FFI leaf, so none is annotated. Slot setters are generated per tuple and cannot be listed, so mutation through a setter alone still looks pure: that is a stated limit." ;

ABOUT: "factor.caps.leaves"
