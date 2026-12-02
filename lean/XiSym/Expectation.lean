import XiSym.Basic

/-!
# `E[S] = (n² − 1)/3`

Forma inteira: `3 · ∑_π S(π) = n! · (n² − 1)`.

Plano (sem contar fibras):
1. para `j ≠ k`, `∑_π |π j − π k|` não depende do par (reindexação `π ↦ π * σ`);
2. `∑_π ∑_{j,k} |π j − π k| = n! · D`, `D = ∑_{a,b<n} |a − b|` (reindexação por `π`);
3. `3D + n = n³` (indução);
4. `n(n−1) T = n! D` e `∑_π S π = (n−1) T`.
-/

open Finset

namespace XiSym

/-- `D n = ∑_{a,b<n} |a − b|`. -/
def D (n : ℕ) : ℕ := ∑ a ∈ range n, ∑ b ∈ range n, dist a b

lemma dist_comm (a b : ℕ) : dist a b = dist b a := by unfold dist; omega

lemma two_mul_sum_dist_last (n : ℕ) : 2 * ∑ a ∈ range n, dist a n = n * (n + 1) := by
  induction n with
  | zero => simp
  | succ k ih =>
    have h : ∑ a ∈ range k, dist a (k + 1) = ∑ a ∈ range k, dist a k + k := by
      have : ∀ a ∈ range k, dist a (k + 1) = dist a k + 1 := by
        intro a ha; simp only [mem_range] at ha; unfold dist; omega
      rw [sum_congr rfl this, sum_add_distrib]; simp
    rw [sum_range_succ, h]
    have : dist k (k + 1) = 1 := by unfold dist; omega
    rw [this]; nlinarith [ih]

/-- `3 · D n + n = n³`, isto é, `D n = (n+1) n (n−1) / 3`. -/
theorem three_D (n : ℕ) : 3 * D n + n = n ^ 3 := by
  induction n with
  | zero => simp [D]
  | succ k ih =>
    have hsplit : D (k + 1) = D k + 2 * ∑ a ∈ range k, dist a k := by
      unfold D
      rw [sum_range_succ]
      simp only [sum_range_succ]
      rw [sum_add_distrib]
      have hsym : ∑ b ∈ range k, dist k b = ∑ a ∈ range k, dist a k :=
        sum_congr rfl fun b _ => dist_comm k b
      rw [hsym]
      have : dist k k = 0 := by unfold dist; omega
      rw [this]; ring
    rw [hsplit, two_mul_sum_dist_last]
    nlinarith [ih]

/-- Existe `σ` levando o par ordenado `(j', k')` em `(j, k)`. -/
lemma exists_perm_pair {n : ℕ} {j k j' k' : Fin n} (h : j ≠ k) (h' : j' ≠ k') :
    ∃ σ : Equiv.Perm (Fin n), σ j' = j ∧ σ k' = k := by
  set m := Equiv.swap j' j k' with hm
  have hmj : m ≠ j := by
    intro e
    have : Equiv.swap j' j k' = Equiv.swap j' j j' := by rw [Equiv.swap_apply_left]; exact e
    exact h' (Equiv.injective _ this).symm
  refine ⟨Equiv.swap m k * Equiv.swap j' j, ?_, ?_⟩
  · simp only [Equiv.Perm.mul_apply, Equiv.swap_apply_left]
    exact Equiv.swap_apply_of_ne_of_ne (Ne.symm hmj) h
  · simp only [Equiv.Perm.mul_apply, ← hm, Equiv.swap_apply_left]

/-- Para `j ≠ k`, `∑_π f (π j) (π k)` não depende do par. -/
lemma sum_pair_const {n : ℕ} (f : Fin n → Fin n → ℕ) {j k j' k' : Fin n}
    (h : j ≠ k) (h' : j' ≠ k') :
    ∑ π : Equiv.Perm (Fin n), f (π j) (π k) = ∑ π : Equiv.Perm (Fin n), f (π j') (π k') := by
  obtain ⟨σ, hj, hk⟩ := exists_perm_pair h h'
  rw [← Equiv.sum_comp (Equiv.mulRight σ) (fun π => f (π j') (π k'))]
  simp [Equiv.Perm.mul_apply, hj, hk]

/-- Reindexação: para cada `π`, `∑_{j,k} |π j − π k| = ∑_{a,b} |a − b|`. -/
lemma sum_all_pairs (n : ℕ) (π : Equiv.Perm (Fin n)) :
    ∑ j : Fin n, ∑ k : Fin n, dist (π j).val (π k).val = D n := by
  rw [Equiv.sum_comp π (fun a => ∑ k : Fin n, dist a.val (π k).val)]
  have : ∀ a : Fin n, ∑ k : Fin n, dist a.val (π k).val = ∑ b : Fin n, dist a.val b.val :=
    fun a => Equiv.sum_comp π (fun b => dist a.val b.val)
  simp only [this]
  unfold D
  rw [Fin.sum_univ_eq_sum_range (fun a => ∑ b : Fin n, dist a b) n]
  apply sum_congr rfl
  intro a _
  exact Fin.sum_univ_eq_sum_range (fun b => dist a b) n

/-- **`E[S] = (n² − 1)/3`**, na forma inteira `3 · ∑_π S(π) = n! · (n² − 1)`. -/
theorem sum_S (n : ℕ) : 3 * ∑ π : Equiv.Perm (Fin n), S π = n.factorial * (n ^ 2 - 1) := by
  rcases n with _ | _ | m
  · decide
  · decide
  -- n = m + 2
  set N := m + 2 with hN
  have h10 : (⟨1, by omega⟩ : Fin N) ≠ ⟨0, by omega⟩ := by simp
  set T := ∑ π : Equiv.Perm (Fin N), dist (π ⟨1, by omega⟩).val (π ⟨0, by omega⟩).val with hT
  -- (i) ∑ S = (N − 1) T
  have h1 : ∑ π : Equiv.Perm (Fin N), S π = (N - 1) * T := by
    unfold S
    rw [sum_comm]
    rw [← sum_indicator_succ_lt N, sum_mul]
    apply sum_congr rfl
    intro i _
    by_cases hi : i.val + 1 < N
    · simp only [hi, dite_true, ite_true, one_mul]
      have hne : (⟨i.val + 1, hi⟩ : Fin N) ≠ i := by simp [Fin.ext_iff]
      exact sum_pair_const (fun a b => dist a.val b.val) hne h10
    · simp [hi]
  -- (ii) N (N − 1) T = N! D
  have h2 : N * ((N - 1) * T) = N.factorial * D N := by
    have hall : ∑ π : Equiv.Perm (Fin N), ∑ j : Fin N, ∑ k : Fin N,
        dist (π j).val (π k).val = N.factorial * D N := by
      simp only [sum_all_pairs, sum_const, card_univ, Fintype.card_perm, Fintype.card_fin,
        smul_eq_mul]
    rw [← hall, sum_comm]
    have hrow : ∀ j : Fin N, ∑ π : Equiv.Perm (Fin N), ∑ k : Fin N, dist (π j).val (π k).val
        = (N - 1) * T := by
      intro j
      rw [sum_comm]
      have : ∀ k : Fin N, ∑ π : Equiv.Perm (Fin N), dist (π j).val (π k).val
          = if k = j then 0 else T := by
        intro k
        by_cases hk : k = j
        · subst hk; simp [dist]
        · simp only [hk, ite_false]
          exact sum_pair_const (fun a b => dist a.val b.val) (Ne.symm hk) h10
      simp only [this]
      rw [sum_ite, sum_const_zero, zero_add, sum_const, smul_eq_mul]
      congr 1
      rw [filter_ne', card_erase_of_mem (mem_univ j), card_univ, Fintype.card_fin]
    simp only [hrow, sum_const, card_univ, Fintype.card_fin, smul_eq_mul]
  -- (iii) aritmética
  have h3 := three_D N
  have hpos : 0 < N := by omega
  have hsq : 1 ≤ N ^ 2 := Nat.one_le_pow _ _ hpos
  apply Nat.eq_of_mul_eq_mul_left hpos
  rw [h1]
  -- N · 3 (N−1) T = 3 N! D  e  3D = N³ − N
  have e1 : N * (3 * ((N - 1) * T)) = 3 * (N.factorial * D N) := by rw [← h2]; ring
  rw [e1]
  have e2 : 3 * D N = N ^ 3 - N := by omega
  calc 3 * (N.factorial * D N) = N.factorial * (3 * D N) := by ring
    _ = N.factorial * (N ^ 3 - N) := by rw [e2]
    _ = N * (N.factorial * (N ^ 2 - 1)) := by
      rw [show N ^ 3 - N = N * (N ^ 2 - 1) by
        rw [Nat.mul_sub, mul_one]; ring_nf]
      ring

end XiSym
