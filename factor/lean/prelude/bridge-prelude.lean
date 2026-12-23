/-
  factor.lean bridge prelude (canonical copy).

  This file is the single source of truth for the helper definitions
  that the Factor-to-Lean bridge (factor/lean/lean.factor) relies on
  but core Lean does not provide: chunking (Factor `group`), rational
  ceiling/floor/round (Factor `ceiling`/`floor`/`round`), dictionary
  order for lists (Factor `sort` on sequences), a sortedness
  predicate for stating laws, association-list operations (Factor
  `at`/`key?`/`keys`/...), `find`, and the Stage 7d string model:
  strings are code-point lists (`List Nat`, type-environment
  pseudo-type "String"), with `str`/`unstr` boundary conversion,
  ASCII case conversion, `splitOn`/`joinWith`, `indexOpt`, and
  exact `number>string`/`string>number` for integers and
  rationals.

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
    `none`.  Likewise `index` gives f on a miss; `indexOpt` gives
    `none`.
  - Strings are code points: Factor `length`/`head` count code
    points, characters are integers (`CHAR: a` is 97), `split`
    keeps empty pieces and splits on a set of separators,
    `>upper`/`>lower` change ASCII letters only (é, ß, digits
    unchanged), and `number>string` prints rationals as mixed
    fractions (3/2 -> "1+1/2", -3/2 -> "-1-1/2").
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
    (that is Mathlib), hence this predicate.  That
    `List.mergeSort` output satisfies it is proved below
    (`sortedBy_mergeSort`), bridging core
    `List.pairwise_mergeSort` to this predicate; stability
    (equal-key elements keep their relative order) is
    `filter_mergeSort_eq` / `filter_mergeSort_key_eq`, via
    core `List.sublist_mergeSort`. -/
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

/-- Pairwise (every earlier element ≤ every later one) implies
    the adjacent-pair sortedness predicate. -/
theorem sortedBy_of_pairwise {α : Type} {le : α → α → Bool} :
    ∀ {l : List α},
      l.Pairwise (fun a b => le a b = true) → SortedBy le l
  | [], _ => trivial
  | [_], _ => trivial
  | a :: b :: rest, h =>
      ⟨(List.pairwise_cons.mp h).1 b (by simp),
       sortedBy_of_pairwise (List.pairwise_cons.mp h).2⟩

/-- mergeSort output is sorted, for a transitive total ≤.
    This bridges core `List.pairwise_mergeSort` to `SortedBy`. -/
theorem sortedBy_mergeSort {α : Type} {le : α → α → Bool}
    (htrans : ∀ a b c, le a b = true → le b c = true →
      le a c = true)
    (htotal : ∀ a b, (le a b || le b a) = true)
    (xs : List α) :
    SortedBy le (xs.mergeSort le) :=
  sortedBy_of_pairwise (List.pairwise_mergeSort htrans htotal xs)

private theorem pairwise_of_forall {α : Type} {R : α → α → Prop}
    (h : ∀ a b, R a b) : ∀ l : List α, l.Pairwise R
  | [] => List.Pairwise.nil
  | a :: l =>
      List.pairwise_cons.mpr
        ⟨fun a' _ => h a a', pairwise_of_forall h l⟩

/-- Stability, filter form: filtering mergeSort output by a
    predicate whose satisfying elements are pairwise ≤ (in
    particular, elements sharing a sort key) gives the same
    list, in the same order, as filtering the input.  Via
    core `List.sublist_mergeSort` plus the permutation
    `List.mergeSort_perm` for the length equality. -/
theorem filter_mergeSort_eq {α : Type} {le : α → α → Bool}
    (htrans : ∀ a b c, le a b = true → le b c = true →
      le a c = true)
    (htotal : ∀ a b, (le a b || le b a) = true)
    {p : α → Bool}
    (hp : ∀ a b, p a = true → p b = true → le a b = true)
    (xs : List α) :
    (xs.mergeSort le).filter p = xs.filter p := by
  have hpair : (xs.filter p).Pairwise (fun a b => le a b = true) := by
    rw [List.pairwise_filter]
    exact pairwise_of_forall (fun a b ha hb => hp a b ha hb) xs
  have hsub : List.Sublist (xs.filter p) (xs.mergeSort le) :=
    List.sublist_mergeSort htrans htotal hpair List.filter_sublist
  have hsub' : List.Sublist (xs.filter p) ((xs.mergeSort le).filter p) := by
    have h := hsub.filter p
    simpa only [List.filter_filter, Bool.and_self] using h
  have hlen : (xs.filter p).length
      = ((xs.mergeSort le).filter p).length :=
    ((List.mergeSort_perm xs le).filter p).length_eq.symm
  exact (hsub'.eq_of_length hlen).symm

/-- Stability by key: the elements with a given key keep
    their relative order under mergeSort, whenever equal
    keys compare ≤.  This is the form sort-by / sort-keys
    laws use, with `k` the key extraction. -/
theorem filter_mergeSort_key_eq {α β : Type} [BEq β]
    [LawfulBEq β] {le : α → α → Bool} {k : α → β}
    (htrans : ∀ a b c, le a b = true → le b c = true →
      le a c = true)
    (htotal : ∀ a b, (le a b || le b a) = true)
    (hle : ∀ a b, k a = k b → le a b = true)
    (c : β) (xs : List α) :
    (xs.mergeSort le).filter (fun a => k a == c)
      = xs.filter (fun a => k a == c) :=
  filter_mergeSort_eq htrans htotal
    (fun a b ha hb => hle a b (by
      have ha' : k a = c := LawfulBEq.eq_of_beq ha
      have hb' : k b = c := LawfulBEq.eq_of_beq hb
      rw [ha', hb'])) xs

/-! ## Ordering symbols (Factor `<=>`, `+lt+` / `+eq+` / `+gt+`)

    Factor's `<=>` returns an order symbol; the bridge model is
    Lean's `Ordering` (`Ordering.lt` / `.eq` / `.gt`).  A
    three-way comparison is derived from the same Bool-valued ≤
    the sort comparator table uses, so `<=>`, `sort`, `sort-by`
    and `min`/`max` all agree on the order.  Conversely
    `sort-with`'s comparator quotation returns an `Ordering`,
    and the ≤ `List.mergeSort` needs is "not greater", which
    keeps equal elements in their original order (Factor's
    `sort-with` and `inv-sort-with` are stable, measured).
    Booleans have no `<=>` in Factor (measured: `f t <=>` and
    sorting booleans both error), so the bridge reports Bool
    ordering instead of modelling it. -/

/-- Three-way comparison from a Bool-valued ≤: `lt` when `le`
    holds only one way, `eq` when it holds both ways, `gt`
    when it does not hold. -/
def ordOfLe {α : Type} (le : α → α → Bool) (a b : α) : Ordering :=
  if le a b then if le b a then Ordering.eq else Ordering.lt
  else Ordering.gt

/-- The ≤ derived from a three-way comparator: everything
    except `gt` counts as ≤, so equal elements keep their
    relative order under the stable `List.mergeSort`. -/
def leOfCompare {α : Type} (cmp : α → α → Ordering) (a b : α) : Bool :=
  match cmp a b with
  | Ordering.gt => false
  | _ => true

theorem ordOfLe_self {α : Type} {le : α → α → Bool}
    (hle : ∀ a, le a a = true) (a : α) :
    ordOfLe le a a = Ordering.eq := by
  simp [ordOfLe, hle a]

theorem ordOfLe_lt_of_le_not_le {α : Type} {le : α → α → Bool}
    {a b : α} (h1 : le a b = true) (h2 : le b a = false) :
    ordOfLe le a b = Ordering.lt := by
  simp [ordOfLe, h1, h2]

theorem ordOfLe_gt_of_not_le {α : Type} {le : α → α → Bool}
    {a b : α} (h : le a b = false) :
    ordOfLe le a b = Ordering.gt := by
  simp [ordOfLe, h]

theorem leOfCompare_self {α : Type} {cmp : α → α → Ordering}
    (h : ∀ a, cmp a a = Ordering.eq) (a : α) :
    leOfCompare cmp a a = true := by
  simp [leOfCompare, h a]

theorem leOfCompare_of_lt {α : Type} {cmp : α → α → Ordering}
    {a b : α} (h : cmp a b = Ordering.lt) :
    leOfCompare cmp a b = true := by
  simp [leOfCompare, h]

theorem leOfCompare_of_gt {α : Type} {cmp : α → α → Ordering}
    {a b : α} (h : cmp a b = Ordering.gt) :
    leOfCompare cmp a b = false := by
  simp [leOfCompare, h]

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

/-! ## Strings (Stage 7d): List Nat model -/

/-- A string literal as a code-point list. -/
def str (s : String) : List Nat := s.toList.map Char.toNat

/-- Code points back to a Lean string (boundary conversion).
    Lossy for code points that are not Unicode scalar values
    (surrogates, above U+10FFFF), which Factor strings can hold
    but Lean strings cannot: `Char.ofNat` maps those to '\x00'. -/
def unstr (s : List Nat) : String := String.ofList (s.map Char.ofNat)

theorem str_length (s : String) : (str s).length = s.length := by
  simp [str, String.length_toList]

theorem unstr_str (s : String) : unstr (str s) = s := by
  have h : (Char.ofNat ∘ Char.toNat) = id := funext Char.ofNat_toNat
  simp [unstr, str, List.map_map, h]

theorem str_append (a b : String) : str (a ++ b) = str a ++ str b := by
  simp [str, String.toList_append, List.map_append]

/-- ASCII upper-case of one code point (Factor `ch>upper`:
    only a-z change; measured é/ß/digits unchanged). -/
def upperChar (c : Nat) : Nat :=
  if 97 ≤ c ∧ c ≤ 122 then c - 32 else c

/-- ASCII lower-case of one code point (Factor `ch>lower`). -/
def lowerChar (c : Nat) : Nat :=
  if 65 ≤ c ∧ c ≤ 90 then c + 32 else c

/-- Factor `>upper` on the code-point model. -/
def upperAscii (s : List Nat) : List Nat := s.map upperChar

/-- Factor `>lower` on the code-point model. -/
def lowerAscii (s : List Nat) : List Nat := s.map lowerChar

theorem upperChar_idem (c : Nat) : upperChar (upperChar c) = upperChar c := by
  unfold upperChar
  by_cases h : 97 ≤ c ∧ c ≤ 122
  · have h2 : ¬ (97 ≤ c - 32 ∧ c - 32 ≤ 122) := by omega
    simp [h] <;> omega
  · simp [h]

theorem lowerChar_idem (c : Nat) : lowerChar (lowerChar c) = lowerChar c := by
  unfold lowerChar
  by_cases h : 65 ≤ c ∧ c ≤ 90
  · have h2 : ¬ (65 ≤ c + 32 ∧ c + 32 ≤ 90) := by omega
    simp [h] <;> omega
  · simp [h]

theorem lowerChar_upperChar (c : Nat) :
    lowerChar (upperChar c) = lowerChar c := by
  unfold upperChar lowerChar
  by_cases h1 : 97 ≤ c ∧ c ≤ 122
  · have h2 : ¬ (65 ≤ c ∧ c ≤ 90) := by omega
    have h3 : 65 ≤ c - 32 ∧ c - 32 ≤ 90 := by omega
    simp [h1, h2, h3] <;> omega
  · simp [h1]

theorem upperChar_lowerChar (c : Nat) :
    upperChar (lowerChar c) = upperChar c := by
  unfold upperChar lowerChar
  by_cases h1 : 65 ≤ c ∧ c ≤ 90
  · have h2 : ¬ (97 ≤ c ∧ c ≤ 122) := by omega
    have h3 : 97 ≤ c + 32 ∧ c + 32 ≤ 122 := by omega
    simp [h1, h2, h3]
  · simp [h1]

theorem upperAscii_idem (s : List Nat) :
    upperAscii (upperAscii s) = upperAscii s := by
  simp [upperAscii, List.map_map, upperChar_idem]

theorem lowerAscii_idem (s : List Nat) :
    lowerAscii (lowerAscii s) = lowerAscii s := by
  simp [lowerAscii, List.map_map, lowerChar_idem]

theorem lowerAscii_upperAscii (s : List Nat) :
    lowerAscii (upperAscii s) = lowerAscii s := by
  simp [upperAscii, lowerAscii, List.map_map, lowerChar_upperChar]

theorem upperAscii_length (s : List Nat) :
    (upperAscii s).length = s.length := List.length_map _

/-! ## split / join (Factor `split` / `join`) -/

/-- Split on any element of the separator set, keeping empty
    pieces (Factor `split`, measured: "a,,b" on "," gives
    ["a", "", "b"], ",a," gives ["", "a", ""], "" gives [""],
    an empty separator set gives the whole input as one piece).
    Generic over the element type, as Factor's `split` is. -/
def splitOn {α : Type} [BEq α] (seps : List α) : List α → List (List α)
  | [] => [[]]
  | c :: cs =>
      if seps.contains c then [] :: splitOn seps cs
      else match splitOn seps cs with
        | [] => [[c]]
        | p :: ps => (c :: p) :: ps

theorem splitOn_ne_nil {α : Type} [BEq α] (seps : List α) :
    ∀ s : List α, splitOn seps s ≠ []
  | [] => by simp [splitOn]
  | c :: cs => by
      simp only [splitOn]
      by_cases h : seps.contains c <;> simp [h]
      cases splitOn seps cs with
      | nil => simp
      | cons p ps => simp

/-- No piece of a split contains a separator. -/
theorem splitOn_no_sep {α : Type} [BEq α] (seps : List α) :
    ∀ (s : List α) (p : List α), p ∈ splitOn seps s →
      ∀ c ∈ p, seps.contains c = false
  | [], p, hp => by
      simp only [splitOn, List.mem_cons, List.not_mem_nil,
        or_false] at hp
      subst hp
      simp
  | c :: cs, p, hp => by
      simp only [splitOn] at hp
      by_cases h : seps.contains c
      · simp only [h, ite_true, List.mem_cons] at hp
        cases hp with
        | inl hp => subst hp; simp
        | inr hp => exact splitOn_no_sep seps cs p hp
      · simp only [h] at hp
        cases hsp : splitOn seps cs with
        | nil => exact absurd hsp (splitOn_ne_nil seps cs)
        | cons q qs =>
            simp only [hsp] at hp
            cases hp with
            | head =>
                intro x hx
                cases hx with
                | head =>
                    exact Bool.eq_false_iff.mpr (by simpa using h)
                | tail _ hx =>
                    exact splitOn_no_sep seps cs q
                      (by simp [hsp]) x hx
            | tail _ hp =>
                exact splitOn_no_sep seps cs p (by rw [hsp]; exact List.Mem.tail q hp)

/-- Join pieces with a glue sequence (Factor `join`). -/
def joinWith {α : Type} (glue : List α) : List (List α) → List α
  | [] => []
  | [p] => p
  | p :: q :: ps => p ++ glue ++ joinWith glue (q :: ps)

theorem joinWith_nil {α : Type} (glue : List α) :
    joinWith glue ([] : List (List α)) = [] := rfl

theorem joinWith_singleton {α : Type} (glue p : List α) :
    joinWith glue [p] = p := rfl

theorem joinWith_cons_cons {α : Type} (glue p q : List α)
    (ps : List (List α)) :
    joinWith glue (p :: q :: ps)
      = p ++ glue ++ joinWith glue (q :: ps) := rfl

/-- Splitting on a single separator and joining with it
    recovers the original sequence: the roundtrip that makes
    `split`/`join` usable in verified code.  (For a separator
    set with several elements, or a longer glue, the roundtrip
    does not hold in Factor either.) -/
theorem joinWith_splitOn_singleton {α : Type} [BEq α] [LawfulBEq α]
    (c : α) : ∀ s : List α, joinWith [c] (splitOn [c] s) = s
  | [] => rfl
  | a :: cs => by
      have ih := joinWith_splitOn_singleton c cs
      by_cases h : a = c
      · rw [h]
        have hcont : ([c] : List α).contains c = true := by simp
        simp only [splitOn, ite_eq_left hcont]
        cases hsp : splitOn [c] cs with
        | nil => exact absurd hsp (splitOn_ne_nil [c] cs)
        | cons p ps =>
            cases ps with
            | nil =>
                rw [joinWith_cons_cons, joinWith_singleton]
                rw [hsp, joinWith_singleton] at ih
                simp [ih]
            | cons q qs =>
                rw [joinWith_cons_cons]
                rw [hsp] at ih
                simp only [List.nil_append, List.singleton_append]
                simp [ih]
      · have hcont : ¬ ([c] : List α).contains a = true := by
          simp [h]
        simp only [splitOn, ite_eq_right hcont]
        cases hsp : splitOn [c] cs with
        | nil => exact absurd hsp (splitOn_ne_nil [c] cs)
        | cons p ps =>
            cases ps with
            | nil =>
                rw [joinWith_singleton]
                rw [hsp, joinWith_singleton] at ih
                simp [ih]
            | cons q qs =>
                rw [joinWith_cons_cons]
                rw [hsp, joinWith_cons_cons] at ih
                simp [ih]

/-! ## index (Factor `index`, f on a miss) -/

/-- Index of the first occurrence, `none` when absent
    (Factor `index` gives f on a miss). -/
def indexOpt {α : Type} [BEq α] (a : α) : List α → Option Nat
  | [] => none
  | x :: xs =>
      if x == a then some 0
      else (indexOpt a xs).map (· + 1)

/-- A found index really points at the element. -/
theorem indexOpt_getElem? {α : Type} [BEq α] [LawfulBEq α] {a : α} :
    ∀ {s : List α} {i : Nat}, indexOpt a s = some i → s[i]? = some a
  | [], _, h => by simp [indexOpt] at h
  | x :: xs, i, h => by
      simp only [indexOpt] at h
      cases hx : x == a with
      | true =>
          simp [hx] at h
          subst h
          have hxa : x = a := LawfulBEq.eq_of_beq hx
          simp [hxa]
      | false =>
          cases hi : indexOpt a xs with
          | none => simp [hx, hi] at h
          | some j =>
              simp [hx, hi] at h
              subst h
              have := indexOpt_getElem? hi
              simp [List.getElem?_cons_succ, this]

/-! ## number>string / string>number (exact subset)

    Factor `number>string` prints integers in decimal and
    rationals in mixed-fraction form (measured: 3/2 -> "1+1/2",
    -3/2 -> "-1-1/2", 1/2 -> "1/2", -1/2 -> "-1/2").
    Factor `string>number` parses those forms (and plain
    n/d), giving f on invalid input; it also parses decimals
    and exponents to floats and 0x/0b/underscore forms, which
    are outside the bridge's exact model: `parseRat` gives
    `none` there (documented divergence, see lean-docs). -/

/-- Decimal digits of a natural (Factor `number>string`). -/
def natToStr (n : Nat) : List Nat :=
  if n < 10 then [48 + n]
  else natToStr (n / 10) ++ [48 + n % 10]
termination_by n
decreasing_by omega

/-- Decimal form of an integer. -/
def intToStr (n : Int) : List Nat :=
  if n < 0 then 45 :: natToStr n.natAbs else natToStr n.natAbs

/-- Factor's mixed-fraction form of a rational. -/
def ratToStr (r : Rat) : List Nat :=
  if r.den = 1 then intToStr r.num
  else if r.num.natAbs < r.den then
    intToStr r.num ++ str "/" ++ natToStr r.den
  else
    (if r.num < 0 then str "-" else [])
      ++ natToStr (r.num.natAbs / r.den)
      ++ (if r.num < 0 then str "-" else str "+")
      ++ natToStr (r.num.natAbs % r.den)
      ++ str "/" ++ natToStr r.den

private def parseNatAux (acc : Nat) : List Nat → Option Nat
  | [] => some acc
  | c :: cs =>
      if 48 ≤ c ∧ c ≤ 57 then parseNatAux (acc * 10 + (c - 48)) cs
      else none

/-- A nonempty string of decimal digits. -/
def parseNat : List Nat → Option Nat
  | [] => none
  | c :: cs => parseNatAux 0 (c :: cs)

/-- An optionally signed decimal integer (`+42` parses in
    Factor, measured). -/
def parseInt : List Nat → Option Int
  | 43 :: cs => (parseNat cs).map Int.ofNat
  | 45 :: cs => (parseNat cs).map (fun n => -(n : Int))
  | cs => (parseNat cs).map Int.ofNat

/-- The whole-number part of a mixed fraction: `1+1` or
    `-1-1` (the separator sign matches the overall sign;
    `1-1` and `-1+1` are f in Factor, measured), or a plain
    signed integer.  Returns the signed whole part and the
    unsigned remainder numerator, if any. -/
private def parseMixedWhole : List Nat → Option (Int × Option Nat)
  | 45 :: cs =>
      match splitOn [45] cs with
      | [w] => (parseNat w).map (fun n => (-(n : Int), none))
      | [w, r] =>
          match parseNat w, parseNat r with
          | some wn, some rn => some (-(wn : Int), some rn)
          | _, _ => none
      | _ => none
  | 43 :: cs =>
      match splitOn [43] cs with
      | [w] => (parseNat w).map (fun n => ((n : Int), none))
      | [w, r] =>
          match parseNat w, parseNat r with
          | some wn, some rn => some ((wn : Int), some rn)
          | _, _ => none
      | _ => none
  | cs =>
      match splitOn [43] cs with
      | [w] => (parseNat w).map (fun n => ((n : Int), none))
      | [w, r] =>
          match parseNat w, parseNat r with
          | some wn, some rn => some ((wn : Int), some rn)
          | _, _ => none
      | _ => none

/-- Parse an integer, a plain fraction n/d, or a mixed
    fraction, exactly; `none` for anything else (Factor
    `string>number` gives f there, except for the float and
    radix forms noted above, which are out of model). -/
def parseRat (s : List Nat) : Option Rat :=
  match splitOn [47] s with
  | [whole] => (parseInt whole).map (fun n => (n : Rat))
  | [whole, den] =>
      match parseMixedWhole whole, parseNat den with
      | some (w, none), some d =>
          if d = 0 then none else some ((w : Rat) / d)
      | some (w, some r), some d =>
          if d = 0 then none
          else if w < 0 then some ((w : Rat) - (r : Rat) / d)
          else some ((w : Rat) + (r : Rat) / d)
      | _, _ => none
  | _ => none

theorem parseRat_invalid : parseRat (str "abc") = none := rfl

theorem parseRat_decimal_out_of_model :
    parseRat (str "1.5") = none := rfl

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
#print axioms sortedBy_mergeSort
#print axioms filter_mergeSort_eq
#print axioms filter_mergeSort_key_eq
#print axioms ordOfLe_self
#print axioms leOfCompare_self
#print axioms leOfCompare_of_gt
#print axioms assocKeys_length
#print axioms findOpt_pred
#print axioms str_length
#print axioms unstr_str
#print axioms upperAscii_idem
#print axioms lowerAscii_upperAscii
#print axioms splitOn_no_sep
#print axioms joinWith_splitOn_singleton
#print axioms indexOpt_getElem?
