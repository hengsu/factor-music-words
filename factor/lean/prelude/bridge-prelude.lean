/-
  factor.lean bridge prelude (canonical copy).

  This file is the single source of truth for the helper definitions
  that the Factor-to-Lean bridge (factor/lean/lean.factor) relies on
  but core Lean does not provide: chunking (Factor `group`), rational
  ceiling/floor/round (Factor `ceiling`/`floor`/`round`), dictionary
  order for lists (Factor `sort` on sequences), a sortedness
  predicate for stating laws, association-list operations (Factor
  `at`/`key?`/`keys`/...), and `find`.

  The bridge embeds this file verbatim at the top of every generated
  Lean file, preceded by a comment carrying a hash of its contents,
  so generated files stay self-contained (no imports).  The property
  theorems below are the L1-style verification of the prelude parts
  themselves (design LEAN-BRIDGE-DESIGN.md §13.3): they are checked
  by CI through run-tests.sh, which requires at least one
  `#print axioms` line and no `sorryAx`.

  Semantics were measured against Factor 0.100 on 2026-12-17:
  - `group` chunks into pieces of length n, last piece may be short,
    empty input gives no pieces; n = 0 or negative is an error in
    Factor, here `chunk 0 xs = []` (the bridge only ever passes a
    Nat count; the n = 0 divergence is documented in lean-docs).
  - `round` rounds half away from zero (5/2 -> 3, -5/2 -> -3).
  - `mod` is the truncated remainder (sign of the dividend), and
    `/i` is truncated division; see `ratMod` and the bridge's use of
    `Int.tmod`/`Int.tdiv`.
  - `at` on a missing key gives `f` in Factor; here `assocAt` gives
    `none`.  With duplicate keys the first entry wins, as in Factor.
  - `find` gives `f f` when nothing matches; here `findOpt` gives
    `none`.
-/

/-! ## chunk (Factor `group`) -/

/-- Split a list into consecutive chunks of length `n`; the last
    chunk may be shorter.  `chunk 0 xs = []` (Factor errors). -/
def chunk {α : Type} : Nat → List α → List (List α)
  | 0, _ => []
  | _, [] => []
  | n + 1, x :: xs => (x :: xs.take n) :: chunk (n + 1) (xs.drop n)
termination_by _ xs => xs.length
decreasing_by
  simp only [List.length_drop, List.length_cons]
  omega

theorem chunk_zero {α : Type} (xs : List α) : chunk 0 xs = [] := by
  cases xs <;> simp [chunk]

theorem chunk_nil {α : Type} (n : Nat) : chunk n ([] : List α) = [] := by
  cases n <;> simp [chunk]

/-- Concatenating the chunks recovers the original list (for n > 0).
    This is the property that makes `group` usable in verified code:
    no elements are lost, duplicated, or reordered.
    (Proved by induction on a length bound, since `chunk` recurses
    on `xs.drop n`, not on a subterm.) -/
theorem flatten_chunk {α : Type} (n : Nat) (hn : 0 < n) (xs : List α) :
    (chunk n xs).flatten = xs := by
  have aux : ∀ (k : Nat) (xs : List α), xs.length ≤ k →
      (chunk n xs).flatten = xs := by
    intro k
    induction k with
    | zero =>
        intro xs hk
        cases xs with
        | nil => simp [chunk_nil]
        | cons y ys => simp at hk
    | succ k ih =>
        intro xs hk
        cases n with
        | zero => omega
        | succ m =>
            cases xs with
            | nil => simp [chunk_nil]
            | cons x xs =>
                simp only [chunk, List.flatten_cons, List.cons_append]
                rw [ih (xs.drop m) (by
                      simp only [List.length_drop, List.length_cons] at hk ⊢
                      omega),
                    List.take_append_drop]
  exact aux xs.length xs (Nat.le_refl _)

/-- Every chunk has length at most `n`. -/
theorem chunk_length_le {α : Type} (n : Nat) (xs : List α) (c : List α)
    (h : c ∈ chunk n xs) : c.length ≤ n := by
  have aux : ∀ (k : Nat) (xs : List α), xs.length ≤ k →
      c ∈ chunk n xs → c.length ≤ n := by
    intro k
    induction k with
    | zero =>
        intro xs hk h
        cases xs with
        | nil => simp [chunk_nil] at h
        | cons y ys => simp at hk
    | succ k ih =>
        intro xs hk h
        cases n with
        | zero => simp [chunk_zero] at h
        | succ m =>
            cases xs with
            | nil => simp [chunk_nil] at h
            | cons x xs =>
                simp only [chunk, List.mem_cons] at h
                cases h with
                | inl h =>
                    subst h
                    simp only [List.length_cons]
                    have := List.length_take_le m xs
                    omega
                | inr h =>
                    exact ih (xs.drop m) (by
                      simp only [List.length_drop, List.length_cons] at hk ⊢
                      omega) h
  exact aux xs.length xs (Nat.le_refl _) h

/-- No chunk is empty (for n > 0). -/
theorem chunk_nonempty {α : Type} (n : Nat) (hn : 0 < n)
    (xs : List α) (c : List α) (h : c ∈ chunk n xs) : c ≠ [] := by
  have aux : ∀ (k : Nat) (xs : List α), xs.length ≤ k →
      c ∈ chunk n xs → c ≠ [] := by
    intro k
    induction k with
    | zero =>
        intro xs hk h
        cases xs with
        | nil => simp [chunk_nil] at h
        | cons y ys => simp at hk
    | succ k ih =>
        intro xs hk h
        cases n with
        | zero => omega
        | succ m =>
            cases xs with
            | nil => simp [chunk_nil] at h
            | cons x xs =>
                simp only [chunk, List.mem_cons] at h
                cases h with
                | inl h => subst h; simp
                | inr h =>
                    exact ih (xs.drop m) (by
                      simp only [List.length_drop, List.length_cons] at hk ⊢
                      omega) h
  exact aux xs.length xs (Nat.le_refl _) h

/-! ## Rational ceiling / floor / round / trunc

    Core Lean has no Rat ceiling or floor.  These are defined from
    the numerator and denominator (denominator is always positive),
    using floored integer division (`Int.ediv`, written `/`). -/

/-- Greatest integer ≤ x (Factor `floor`). -/
def ratFloor (x : Rat) : Int := x.num / (x.den : Int)

/-- Smallest integer ≥ x (Factor `ceiling`). -/
def ratCeil (x : Rat) : Int := -((-x.num) / (x.den : Int))

/-- Truncation toward zero (Factor `>integer`). -/
def ratTrunc (x : Rat) : Int :=
  if 0 ≤ x then ratFloor x else ratCeil x

/-- Round half away from zero (Factor `round`, measured:
    5/2 -> 3, 7/2 -> 4, -5/2 -> -3, -7/2 -> -4).
    Written via floor and the remainder of num / den so that the
    tie case is explicit: with q = ratFloor x and r = num % den
    (0 ≤ r < den), the fraction is r/den; below half rounds to q,
    above half to q + 1, and exactly half rounds away from zero
    (q + 1 for x ≥ 0, q for x < 0, since q is then the integer
    further from zero). -/
def ratRound (x : Rat) : Int :=
  if 2 * (x.num % (x.den : Int)) < (x.den : Int) then ratFloor x
  else if 2 * (x.num % (x.den : Int)) = (x.den : Int)
    then (if 0 ≤ x then ratFloor x + 1 else ratFloor x)
  else ratFloor x + 1

/-- Absolute value (Factor `abs` on rationals; core Lean has no
    `abs` for Rat). -/
def ratAbs (x : Rat) : Rat := if 0 ≤ x then x else -x

/-- Absolute value on integers (Factor `abs`). -/
def intAbs (n : Int) : Int := if 0 ≤ n then n else -n

/-- Sign as -1 / 0 / 1 (Factor `signum`). -/
def ratSignum (x : Rat) : Int :=
  if x < 0 then -1 else if x = 0 then 0 else 1

/-- Sign as -1 / 0 / 1 (Factor `signum`). -/
def intSignum (n : Int) : Int :=
  if n < 0 then -1 else if n = 0 then 0 else 1

/-- Sign as 0 / 1 (Factor `signum` on naturals). -/
def natSignum (n : Nat) : Int := if n = 0 then 0 else 1

/-- Truncated remainder on rationals (Factor `mod`, measured:
    7/2 mod 2 = 3/2, and on integers -7 mod 2 = -1, i.e. the sign
    follows the dividend).  Factor errors on a zero divisor; here
    `ratMod x 0 = x` because `x / 0 = 0` in Lean. -/
def ratMod (x y : Rat) : Rat := x - (ratTrunc (x / y) : Rat) * y

/-- Whether a rational is an integer (Factor `integer?` on a
    rational value; Factor rationals auto-reduce, so this is
    denominator = 1). -/
def ratIsInteger (x : Rat) : Bool := x.den == 1

private theorem den_pos_int (x : Rat) : (0 : Int) < x.den := by
  have h := x.den_pos
  omega

/-- ratFloor x ≤ x. -/
theorem ratFloor_le (x : Rat) : (ratFloor x : Rat) ≤ x := by
  rw [Rat.le_iff]
  simp only [Rat.num_intCast, Rat.den_intCast, ratFloor,
    Int.natCast_one, Int.mul_one]
  exact Int.ediv_mul_le x.num (Int.ne_of_gt (den_pos_int x))

/-- x < ratFloor x + 1. -/
theorem lt_ratFloor_add_one (x : Rat) :
    x < ((ratFloor x + 1 : Int) : Rat) := by
  rw [Rat.lt_iff]
  simp only [Rat.num_intCast, Rat.den_intCast, Int.natCast_one,
    Int.mul_one]
  have h := Int.mul_ediv_add_emod x.num (x.den : Int)
  have hr := Int.emod_nonneg x.num (Int.ne_of_gt (den_pos_int x))
  have hrlt := Int.emod_lt x.num (Int.ne_of_gt (den_pos_int x))
  simp only [Int.natAbs_natCast] at hrlt
  have hcomm : (x.num / (x.den : Int) + 1) * (x.den : Int)
      = (x.den : Int) * (x.num / (x.den : Int)) + x.den := by
    rw [Int.add_mul, Int.one_mul, Int.mul_comm]
  unfold ratFloor
  omega

/-- x ≤ ratCeil x. -/
theorem le_ratCeil (x : Rat) : x ≤ (ratCeil x : Rat) := by
  rw [Rat.le_iff]
  simp only [Rat.num_intCast, Rat.den_intCast, Int.natCast_one,
    Int.mul_one, ratCeil]
  have h := Int.ediv_mul_le (-x.num) (Int.ne_of_gt (den_pos_int x))
  have hcomm : -((-x.num) / (x.den : Int)) * (x.den : Int)
      = -(((-x.num) / (x.den : Int)) * (x.den : Int)) := Int.neg_mul _ _
  omega

/-- ratCeil x - 1 < x. -/
theorem ratCeil_sub_one_lt (x : Rat) :
    ((ratCeil x - 1 : Int) : Rat) < x := by
  rw [Rat.lt_iff]
  simp only [Rat.num_intCast, Rat.den_intCast, Int.natCast_one,
    Int.mul_one, ratCeil]
  have h := Int.mul_ediv_add_emod (-x.num) (x.den : Int)
  have hr := Int.emod_nonneg (-x.num) (Int.ne_of_gt (den_pos_int x))
  have hrlt := Int.emod_lt (-x.num) (Int.ne_of_gt (den_pos_int x))
  simp only [Int.natAbs_natCast] at hrlt
  have hcomm : (-((-x.num) / (x.den : Int)) - 1) * (x.den : Int)
      = -((x.den : Int) * ((-x.num) / (x.den : Int))) - x.den := by
    rw [Int.sub_mul, Int.one_mul, Int.neg_mul, Int.mul_comm]
  omega

/-- ratRound lands on ratFloor x or ratFloor x + 1. -/
theorem ratRound_eq_floor_or_succ (x : Rat) :
    ratRound x = ratFloor x ∨ ratRound x = ratFloor x + 1 := by
  unfold ratRound
  split
  · exact Or.inl rfl
  · split
    · split
      · exact Or.inr rfl
      · exact Or.inl rfl
    · exact Or.inr rfl

/-- Below half (fraction r/den < 1/2) rounds down to the floor. -/
theorem ratRound_of_lt_half (x : Rat)
    (h : 2 * (x.num % (x.den : Int)) < (x.den : Int)) :
    ratRound x = ratFloor x := by
  unfold ratRound
  simp [h]

/-- Above half rounds up to floor + 1. -/
theorem ratRound_of_gt_half (x : Rat)
    (h : (x.den : Int) < 2 * (x.num % (x.den : Int))) :
    ratRound x = ratFloor x + 1 := by
  unfold ratRound
  have h1 : ¬ 2 * (x.num % (x.den : Int)) < (x.den : Int) := by omega
  have h2 : ¬ 2 * (x.num % (x.den : Int)) = (x.den : Int) := by omega
  simp [h1, h2]

/-- Exactly half, nonnegative: rounds up (away from zero).
    This is the measured Factor tie behaviour, 5/2 -> 3. -/
theorem ratRound_tie_nonneg (x : Rat) (hx : 0 ≤ x)
    (h : 2 * (x.num % (x.den : Int)) = (x.den : Int)) :
    ratRound x = ratFloor x + 1 := by
  unfold ratRound
  simp [h, hx]

/-- Exactly half, negative: rounds to the floor, which is the
    integer further from zero (measured: -5/2 -> -3). -/
theorem ratRound_tie_neg (x : Rat) (hx : ¬ 0 ≤ x)
    (h : 2 * (x.num % (x.den : Int)) = (x.den : Int)) :
    ratRound x = ratFloor x := by
  unfold ratRound
  simp [h, hx]

/-- The remainder decomposition behind ratMod: x is the truncated
    quotient times y plus the remainder. -/
theorem ratMod_add (x y : Rat) :
    ratMod x y + (ratTrunc (x / y) : Rat) * y = x := by
  unfold ratMod
  exact Rat.sub_add_cancel

/-! ## Dictionary order and sortedness -/

/-- Dictionary (lexicographic) order on lists, from an element
    order `le` given as a Bool-valued ≤.  Equality of elements is
    detected as `le` holding both ways, so `le` should be a total
    preorder for the expected behaviour.  This is Factor's `<=>`
    order on sequences (and on strings, which are code-point
    sequences). -/
def lexLe {α : Type} (le : α → α → Bool) : List α → List α → Bool
  | [], _ => true
  | _ :: _, [] => false
  | a :: as, b :: bs =>
      if le a b && !le b a then true
      else if le b a && !le a b then false
      else lexLe le as bs

theorem lexLe_nil {α : Type} (le : α → α → Bool) (ys : List α) :
    lexLe le [] ys = true := rfl

theorem lexLe_cons_nil {α : Type} (le : α → α → Bool)
    (a : α) (as : List α) :
    lexLe le (a :: as) [] = false := rfl

/-- Dictionary order is reflexive when the element order is. -/
theorem lexLe_refl {α : Type} {le : α → α → Bool}
    (hle : ∀ a, le a a = true) : ∀ xs : List α, lexLe le xs xs = true
  | [] => rfl
  | a :: as => by
      simp only [lexLe, hle a, Bool.not_true, Bool.and_false,
        Bool.false_eq_true, ite_false]
      exact lexLe_refl hle as

/-- Dictionary order is total when the element order is. -/
theorem lexLe_total {α : Type} {le : α → α → Bool}
    (hle : ∀ a b, le a b = true ∨ le b a = true) :
    ∀ xs ys : List α, lexLe le xs ys = true ∨ lexLe le ys xs = true
  | [], _ => Or.inl rfl
  | _ :: _, [] => Or.inr rfl
  | a :: as, b :: bs => by
      simp only [lexLe]
      by_cases h1 : le a b && !le b a
      · simp [h1]
      · by_cases h2 : le b a && !le a b
        · simp [h1, h2]
        · simp only [h1, h2, Bool.false_eq_true, ite_false]
          exact lexLe_total hle as bs

/-- Dictionary order on code-point lists (strings) is reflexive. -/
theorem lexLe_nat_refl (xs : List Nat) :
    lexLe (fun a b => decide (a ≤ b)) xs xs = true :=
  lexLe_refl (fun a => by simp) xs

/-- Dictionary order on code-point lists (strings) is total. -/
theorem lexLe_nat_total (xs ys : List Nat) :
    lexLe (fun a b => decide (a ≤ b)) xs ys = true
      ∨ lexLe (fun a b => decide (a ≤ b)) ys xs = true :=
  lexLe_total (fun a b => by
    by_cases h : a ≤ b
    · exact Or.inl (by simp [h])
    · exact Or.inr (by simp [Nat.le_of_not_le h])) xs ys

/-- Sortedness with respect to a Bool-valued ≤, for stating laws
    about `sort` output.  Core Lean has no `List.Sorted`
    (that is Mathlib), hence this predicate.  Note: that
    `List.mergeSort` output satisfies this predicate is NOT proved
    here -- core Lean provides `List.length_mergeSort` but no
    sortedness lemmas for mergeSort, and proving it from the
    split/merge implementation is out of scope for the prelude.
    Sortedness of generated `sort` words is therefore checked
    differentially (L2), not by proof, for now. -/
def SortedBy {α : Type} (le : α → α → Bool) : List α → Prop
  | [] => True
  | [_] => True
  | a :: b :: rest => le a b = true ∧ SortedBy le (b :: rest)

theorem sortedBy_nil {α : Type} (le : α → α → Bool) :
    SortedBy le ([] : List α) := trivial

theorem sortedBy_singleton {α : Type} (le : α → α → Bool) (a : α) :
    SortedBy le [a] := trivial

theorem sortedBy_cons_cons {α : Type} {le : α → α → Bool}
    {a b : α} {rest : List α} :
    SortedBy le (a :: b :: rest)
      ↔ le a b = true ∧ SortedBy le (b :: rest) :=
  Iff.rfl

/-! ## Association lists (Factor assocs, alist form)

    Factor assocs may be hashtables or association lists; the bridge
    model is the association list `List (K × V)` (type-environment
    pseudo-type `Assoc K V`).  A hashtable must be converted to an
    alist at the boundary.  Duplicate keys: the first entry wins,
    as measured in Factor. -/

/-- Look up a key; `none` when absent (Factor `at` gives `f`). -/
def assocAt {α β : Type} [BEq α] (k : α) : List (α × β) → Option β
  | [] => none
  | (k', v) :: rest => if k == k' then some v else assocAt k rest

/-- Whether a key is present (Factor `key?`). -/
def assocKey {α β : Type} [BEq α] (k : α) (l : List (α × β)) : Bool :=
  (assocAt k l).isSome

/-- Keys in order, duplicates included (Factor `keys`). -/
def assocKeys {α β : Type} (l : List (α × β)) : List α :=
  l.map Prod.fst

/-- Values in order (Factor `values`). -/
def assocValues {α β : Type} (l : List (α × β)) : List β :=
  l.map Prod.snd

/-- Map over key/value pairs (Factor `assoc-map`; the quotation
    takes key and value and leaves a new key and value). -/
def assocMap {α β γ δ : Type} (f : α → β → γ × δ)
    (l : List (α × β)) : List (γ × δ) :=
  l.map (fun p => f p.1 p.2)

/-- Filter by a key/value predicate (Factor `assoc-filter`). -/
def assocFilter {α β : Type} (p : α → β → Bool)
    (l : List (α × β)) : List (α × β) :=
  l.filter (fun kv => p kv.1 kv.2)

theorem assocAt_nil {α β : Type} [BEq α] (k : α) :
    assocAt k ([] : List (α × β)) = none := rfl

theorem assocKeys_length {α β : Type} (l : List (α × β)) :
    (assocKeys l).length = l.length := List.length_map _

theorem assocValues_length {α β : Type} (l : List (α × β)) :
    (assocValues l).length = l.length := List.length_map _

theorem assocMap_length {α β γ δ : Type} (f : α → β → γ × δ)
    (l : List (α × β)) :
    (assocMap f l).length = l.length := List.length_map _

theorem assocFilter_length_le {α β : Type} (p : α → β → Bool)
    (l : List (α × β)) :
    (assocFilter p l).length ≤ l.length :=
  List.length_filter_le _ _

/-! ## find -/

/-- First element satisfying `p`, with its index (Factor `find`
    leaves index and element, or `f f` when nothing matches;
    here `none`). -/
def findOpt {α : Type} (p : α → Bool) : List α → Option (Nat × α)
  | [] => none
  | x :: xs =>
      if p x then some (0, x)
      else (findOpt p xs).map (fun q => (q.1 + 1, q.2))

/-- A found element really satisfies the predicate. -/
theorem findOpt_pred {α : Type} {p : α → Bool} :
    ∀ {l : List α} {i : Nat} {a : α},
      findOpt p l = some (i, a) → p a = true
  | [], _, _, h => by simp [findOpt] at h
  | x :: xs, i, a, h => by
      simp only [findOpt] at h
      by_cases hx : p x
      · simp only [hx, ite_true, Option.some.injEq, ] at h
        obtain ⟨-, rfl⟩ := h
        exact hx
      · simp only [hx] at h
        cases h' : findOpt p xs with
        | none => simp [h'] at h
        | some q =>
            cases q with
            | mk qi qa =>
                simp only [h', Option.map_some] at h
                obtain ⟨-, rfl⟩ := h
                exact findOpt_pred h'

/-! ## Axiom audit (CI requires these lines, with no sorryAx) -/

#print axioms flatten_chunk
#print axioms chunk_length_le
#print axioms ratFloor_le
#print axioms lt_ratFloor_add_one
#print axioms le_ratCeil
#print axioms ratCeil_sub_one_lt
#print axioms ratRound_tie_nonneg
#print axioms ratRound_tie_neg
#print axioms lexLe_nat_total
#print axioms assocKeys_length
#print axioms findOpt_pred
