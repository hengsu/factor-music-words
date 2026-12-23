! Factor Music Words -- factor.lean.demo-two-output: multiple
! output slots (ISSUES 9).  A word with two or more outputs
! returns a right-nested pair in Lean; call sites push the
! projections back as separate stack values.  qr/qr-sum show
! the definition and caller shapes, triple shows three
! outputs, dup-each a recursive two-output word, and
! segments/factor-phrase/expand-phrase are the
! music.optimize phrase factorisation over List Rat (the
! real one is over Phrase, and its expand-phrase reuses the
! slot name indices for List Nat where factor-phrase's
! indices are List (Option Nat) in the model, since index
! gives f on a miss; here the expand input is idxs).
! verify-factor-vocab on this vocabulary runs the laws and
! cases below, including the factor/expand round trip as a
! case and as a concrete law.
USING: arrays factor.lean.decl grouping kernel locals math
sequences ;
IN: factor.lean.demo-two-output

LEAN-TYPES: { { "a" "Int" } { "b" "Int" } { "q" "Int" }
              { "r" "Int" } { "s" "Int" }
              { "w" "Rat" } { "x" "Rat" } { "y" "Rat" }
              { "z" "Rat" } { "s2" "Rat" }
              { "xs" "List Rat" } { "ys" "List Rat" }
              { "zs" "List Rat" } { "h" "Rat" }
              { "phrase" "List Rat" } { "n" "Nat" }
              { "segs" "List (List Rat)" }
              { "acc" "List (List Rat)" }
              { "elt" "List Rat" }
              { "seq" "List (List Rat)" }
              { "table" "List (List Rat)" }
              { "indices" "List (Option Nat)" }
              { "idxs" "List Nat" } } ;

: qr ( a b -- q r ) /mod ;

: qr-sum ( a b -- s ) qr + ;

: qr-fst ( a b -- q ) qr drop ;

: triple ( w -- x y z ) dup dup ;

: triple-sum ( w -- s2 ) triple + + ;

<PRIVATE
:: (prefix-both) ( ys zs h -- ys' zs' )
    ys h prefix zs h prefix ;
PRIVATE>

:: dup-each ( xs -- ys zs )
    xs empty? [ { } { } ]
    [ xs rest dup-each xs first (prefix-both) ] if ;

: segments ( phrase n -- segs ) group ;

<PRIVATE
:: (adjoin-distinct) ( acc elt -- acc' )
    elt acc member? [ acc ] [ acc elt suffix ] if ;

: (distinct) ( seq -- seq' )
    { } [ (adjoin-distinct) ] reduce ;
PRIVATE>

:: factor-phrase ( phrase n -- table indices )
    phrase n segments :> segs
    segs (distinct) :> table
    table segs [ table index ] map ;

:: expand-phrase ( table idxs -- phrase )
    idxs [ table nth ] map concat ;

LAWS: {
  H{ { "name" "law_qr" }
     { "statement"
       "∀ (a b : Int), qr a b = (Int.tdiv a b, Int.tmod a b)" }
     { "tactic" "intro a b; rfl" } }
  H{ { "name" "law_qrSum" }
     { "statement"
       "∀ (a b : Int), qrSum a b = Int.tdiv a b + Int.tmod a b" }
     { "tactic" "intro a b; simp [qrSum, qr]" } }
  H{ { "name" "law_triple" }
     { "statement" "∀ (w : Rat), triple w = (w, w, w)" }
     { "tactic" "intro w; rfl" } }
  H{ { "name" "law_dupEach_nil" }
     { "statement" "dupEach [] = ([], [])" } }
  H{ { "name" "law_factorPhrase_empty" }
     { "statement"
       "∀ (n : Nat), factorPhrase [] n = ([], [])" }
     { "tactic"
       "intro n\n  cases n with\n  | zero => simp [factorPhrase, segments, distinct, chunk]\n  | succ n => simp [factorPhrase, segments, distinct, chunk]" } }
  H{ { "name" "law_expandPhrase_nil" }
     { "statement"
       "∀ (table : List (List Rat)), expandPhrase table [] = []" }
     { "tactic" "intro table; simp [expandPhrase]" } }
  H{ { "name" "law_factor_expand_roundtrip" }
     { "statement"
       "expandPhrase (factorPhrase [1, 2, 1, 3, 1, 2] 1).1 ((factorPhrase [1, 2, 1, 3, 1, 2] 1).2.map (fun o => o.getD 0)) = [1, 2, 1, 3, 1, 2]" }
     { "tactic"
       "simp [factorPhrase, segments, distinct, adjoinDistinct, expandPhrase, chunk, indexOpt]" } }
} ;

CASES: {
    H{ { "name" "qr-case" } { "lean" "qr 17 5" }
       { "factor" [ 17 5 qr 2array ] } }
    H{ { "name" "qr-neg-case" } { "lean" "qr (-17) 5" }
       { "factor" [ -17 5 qr 2array ] } }
    H{ { "name" "qr-sum-case" } { "lean" "qrSum 17 5" }
       { "factor" [ 17 5 qr-sum ] } }
    H{ { "name" "qr-fst-case" } { "lean" "qrFst 17 5" }
       { "factor" [ 17 5 qr-fst ] } }
    H{ { "name" "triple-sum-case" }
       { "lean"
         "(triple 5).1 + (triple 5).2.1 + (triple 5).2.2" }
       { "factor" [ 5 triple + + ] } }
    H{ { "name" "dup-each-case" } { "lean" "dupEach [1, 2, 3]" }
       { "factor" [ { 1 2 3 } dup-each 2array ] } }
    H{ { "name" "factor-phrase-case" }
       { "lean" "factorPhrase [1, 2, 1] 1" }
       { "factor" [ { 1 2 1 } 1 factor-phrase 2array ] } }
    H{ { "name" "expand-phrase-case" }
       { "lean" "expandPhrase [[1], [2]] [0, 1, 0]" }
       { "factor" [ { { 1 } { 2 } } { 0 1 0 } expand-phrase ] }
       { "shape" "list" } }
    H{ { "name" "roundtrip-case" }
       { "lean"
         "expandPhrase (factorPhrase [1, 2, 1, 3, 1, 2] 1).1 ((factorPhrase [1, 2, 1, 3, 1, 2] 1).2.map (fun o => o.getD 0))" }
       { "factor"
         [ { 1 2 1 3 1 2 } 1 factor-phrase expand-phrase ] } }
} ;
