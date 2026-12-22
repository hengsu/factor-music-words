! Demo vocabulary for factor.journal.verify: declarations live
! in the file, so the queue verifies it from its name alone.
USING: factor.lean.decl kernel math ;
IN: factor.journal.verify.demo

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } } ;

: demo-double ( x -- y ) dup + ;

LAWS: { H{ { "name" "law_demo_double" }
           { "statement" "∀ (x : Rat), demoDouble x = x + x" } } } ;

CASES: { H{ { "name" "demo-double-case" }
            { "lean" "demoDouble (3/2)" }
            { "factor" [ 3/2 demo-double ] } } } ;
