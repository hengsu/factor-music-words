! Factor Music Words -- factor.lean.demo-sort: ordering-symbol
! demo.  <=> and +lt+/+eq+/+gt+ are modelled as Lean Ordering;
! sort-with/inv-sort-with take a comparator quotation returning
! an order symbol.  verify-factor-vocab on this vocabulary
! runs the length-preservation law and the boundary cases
! (descending comparator, stability on duplicate keys,
! empty/singleton, <=> less/equal/greater on numbers and
! strings).
USING: factor.lean.decl kernel math math.order sequences sorting ;
IN: factor.lean.demo-sort

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } { "o" "Ordering" }
              { "?" "Bool" }
              { "xs" "List Rat" } { "ys" "List Rat" } { "n" "Nat" }
              { "ps" "List (Rat × Nat)" }
              { "qs" "List (Rat × Nat)" }
              { "s" "String" } { "t" "String" } } ;

: cmp-num ( x y -- o ) <=> ;

: before? ( x y -- ? ) <=> +lt+ = ;

: desc ( xs -- ys ) [ swap <=> ] sort-with ;

: desc-inv ( xs -- ys ) [ <=> ] inv-sort-with ;

: by-first ( ps -- qs ) [ [ first ] bi@ <=> ] sort-with ;

: cmp-str ( s t -- o ) <=> ;

: sort-len ( xs -- n ) [ <=> ] sort-with length ;

LAWS: { H{ { "name" "law_sortLen" }
           { "statement" "∀ (xs : List Rat), sortLen xs = xs.length" }
           { "tactic"
             "intro xs\n  simp [sortLen, List.length_mergeSort]" } } } ;

CASES: {
    H{ { "name" "desc-case" } { "lean" "desc [3, 1, 2]" }
       { "factor" [ { 3 1 2 } desc ] } }
    H{ { "name" "desc-empty" } { "lean" "desc []" }
       { "factor" [ { } desc ] } }
    H{ { "name" "desc-single" } { "lean" "desc [5]" }
       { "factor" [ { 5 } desc ] } }
    H{ { "name" "inv-case" } { "lean" "descInv [3, 1, 2]" }
       { "factor" [ { 3 1 2 } desc-inv ] } }
    H{ { "name" "stable-case" }
       { "lean" "byFirst [⟨1, 10⟩, ⟨0, 20⟩, ⟨1, 11⟩, ⟨0, 21⟩]" }
       { "factor" [ { { 1 10 } { 0 20 } { 1 11 } { 0 21 } }
                    by-first ] } }
    H{ { "name" "cmp-num-lt" } { "lean" "cmpNum 1 2" }
       { "factor" [ 1 2 cmp-num ] } }
    H{ { "name" "cmp-num-eq" } { "lean" "cmpNum 2 2" }
       { "factor" [ 2 2 cmp-num ] } }
    H{ { "name" "cmp-num-gt" } { "lean" "cmpNum 3 2" }
       { "factor" [ 3 2 cmp-num ] } }
    H{ { "name" "cmp-str-lt" }
       { "lean" "cmpStr (str \"a\") (str \"b\")" }
       { "factor" [ "a" "b" cmp-str ] } }
    H{ { "name" "cmp-str-eq" }
       { "lean" "cmpStr (str \"a\") (str \"a\")" }
       { "factor" [ "a" "a" cmp-str ] } }
    H{ { "name" "cmp-str-gt" }
       { "lean" "cmpStr (str \"aa\") (str \"a\")" }
       { "factor" [ "aa" "a" cmp-str ] } }
    H{ { "name" "before-case" } { "lean" "before? 1 2" }
       { "factor" [ 1 2 before? ] } }
} ;
