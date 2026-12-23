! Factor Music Words -- factor.lean.demo-sort: ordering-symbol
! demo.  <=> and +lt+/+eq+/+gt+ are modelled as Lean Ordering;
! sort-with/inv-sort-with take a comparator quotation returning
! an order symbol.  sort-keys/sort-values (and inv- forms)
! sort an Assoc alist by first/second, stable on duplicates;
! natural-sort is Factor's deprecated alias of sort (measured
! lexicographic: "a10" before "a2"), so it sorts as sort does.
! verify-factor-vocab on this vocabulary runs the
! length-preservation laws and the boundary cases (descending
! comparator, stability on duplicate keys/values,
! empty/singleton, <=> less/equal/greater on numbers and
! strings, natural-sort alias order).
USING: factor.lean.decl kernel math math.order sequences sorting ;
IN: factor.lean.demo-sort

LEAN-TYPES: { { "x" "Rat" } { "y" "Rat" } { "o" "Ordering" }
              { "?" "Bool" }
              { "xs" "List Rat" } { "ys" "List Rat" } { "n" "Nat" }
              { "ps" "List (Rat × Nat)" }
              { "qs" "List (Rat × Nat)" }
              { "s" "String" } { "t" "String" }
              { "table" "Assoc Rat Nat" }
              { "names" "Assoc String Rat" }
              { "words" "List String" } } ;

: cmp-num ( x y -- o ) <=> ;

: before? ( x y -- ? ) <=> +lt+ = ;

: desc ( xs -- ys ) [ swap <=> ] sort-with ;

: desc-inv ( xs -- ys ) [ <=> ] inv-sort-with ;

: by-first ( ps -- qs ) [ [ first ] bi@ <=> ] sort-with ;

: cmp-str ( s t -- o ) <=> ;

: sort-len ( xs -- n ) [ <=> ] sort-with length ;

: by-key ( table -- table' ) sort-keys ;

: by-value ( table -- table' ) sort-values ;

: by-key-inv ( table -- table' ) inv-sort-keys ;

: by-value-inv ( table -- table' ) inv-sort-values ;

: by-name ( names -- names' ) sort-keys ;

: nat-sort ( words -- words' ) natural-sort ;

: inv-by-first ( ps -- qs ) [ first ] inv-sort-by ;

: asc ( xs -- ys ) sort ;

LAWS: {
  H{ { "name" "law_sortLen" }
     { "statement" "∀ (xs : List Rat), sortLen xs = xs.length" }
     { "tactic"
       "intro xs\n  simp [sortLen, List.length_mergeSort]" } }
  H{ { "name" "law_byKey_length" }
     { "statement" "∀ (table : List (Rat × Nat)), (byKey table).length = table.length" }
     { "tactic"
       "intro table\n  simp [byKey, List.length_mergeSort]" } }
  H{ { "name" "law_byValue_length" }
     { "statement" "∀ (table : List (Rat × Nat)), (byValue table).length = table.length" }
     { "tactic"
       "intro table\n  simp [byValue, List.length_mergeSort]" } }
  H{ { "name" "law_natSort_length" }
     { "statement" "∀ (words : List (List Nat)), (natSort words).length = words.length" }
     { "tactic"
       "intro words\n  simp [natSort, List.length_mergeSort]" } }
  H{ { "name" "law_invByFirst_length" }
     { "statement" "∀ (ps : List (Rat × Nat)), (invByFirst ps).length = ps.length" }
     { "tactic"
       "intro ps\n  simp [invByFirst, List.length_mergeSort]" } }
  H{ { "name" "law_asc_sorted" }
     { "statement" "∀ (xs : List Rat), SortedBy (fun a b => decide (a ≤ b)) (asc xs)" }
     { "tactic"
       "intro xs\n  apply sortedBy_mergeSort\n  · intro a b c hab hbc\n    simp only [decide_eq_true_eq] at hab hbc ⊢\n    exact Rat.le_trans hab hbc\n  · intro a b\n    by_cases h : a ≤ b\n    · simp [h]\n    · simp [Std.le_of_not_ge h]" } }
  H{ { "name" "law_byKey_sorted" }
     { "statement" "∀ (table : List (Rat × Nat)), SortedBy (fun a b => decide (a.1 ≤ b.1)) (byKey table)" }
     { "tactic"
       "intro table\n  apply sortedBy_mergeSort\n  · intro a b c hab hbc\n    simp only [decide_eq_true_eq] at hab hbc ⊢\n    exact Rat.le_trans hab hbc\n  · intro a b\n    by_cases h : a.1 ≤ b.1\n    · simp [h]\n    · simp [Std.le_of_not_ge h]" } }
  H{ { "name" "law_byKey_stable" }
     { "statement" "∀ (table : List (Rat × Nat)) (c : Rat), (byKey table).filter (fun p => p.1 == c) = table.filter (fun p => p.1 == c)" }
     { "tactic"
       "intro table c\n  apply filter_mergeSort_key_eq\n  · intro a b d hab hbc\n    simp only [decide_eq_true_eq] at hab hbc ⊢\n    exact Rat.le_trans hab hbc\n  · intro a b\n    by_cases h : a.1 ≤ b.1\n    · simp [h]\n    · simp [Std.le_of_not_ge h]\n  · intro a b hab\n    simp [hab]" } }
} ;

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
    H{ { "name" "by-key-stable" }
       { "lean" "byKey [⟨2, 20⟩, ⟨1, 10⟩, ⟨2, 21⟩, ⟨1, 11⟩]" }
       { "factor" [ { { 2 20 } { 1 10 } { 2 21 } { 1 11 } }
                    by-key ] } }
    H{ { "name" "by-value-stable" }
       { "lean" "byValue [⟨20, 2⟩, ⟨10, 1⟩, ⟨21, 2⟩, ⟨11, 1⟩]" }
       { "factor" [ { { 20 2 } { 10 1 } { 21 2 } { 11 1 } }
                    by-value ] } }
    H{ { "name" "by-key-inv-case" }
       { "lean" "byKeyInv [⟨2, 20⟩, ⟨1, 10⟩, ⟨2, 21⟩]" }
       { "factor" [ { { 2 20 } { 1 10 } { 2 21 } } by-key-inv ] } }
    H{ { "name" "by-value-inv-case" }
       { "lean" "byValueInv [⟨20, 2⟩, ⟨10, 1⟩, ⟨21, 2⟩]" }
       { "factor" [ { { 20 2 } { 10 1 } { 21 2 } }
                    by-value-inv ] } }
    H{ { "name" "by-key-empty" } { "lean" "byKey []" }
       { "factor" [ { } by-key ] } }
    H{ { "name" "by-name-case" }
       { "lean" "(byName [⟨str \"b\", 2⟩, ⟨str \"a\", 1⟩]).map (fun p => (unstr p.1, p.2))" }
       { "factor" [ { { "b" 2 } { "a" 1 } } by-name ] } }
    H{ { "name" "nat-sort-alias" }
       { "lean" "(natSort [str \"a10\", str \"a2\", str \"a1\"]).map unstr" }
       { "factor" [ { "a10" "a2" "a1" } nat-sort ] } }
    H{ { "name" "inv-by-first-case" }
       { "lean" "invByFirst [⟨1, 10⟩, ⟨3, 30⟩, ⟨2, 20⟩]" }
       { "factor" [ { { 1 10 } { 3 30 } { 2 20 } }
                    inv-by-first ] } }
} ;
