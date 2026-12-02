import Mathlib

/-!
# Lei nula do ξ de Chatterjee simetrizado: fatos básicos

Sem empates e com `X` ordenado, `π` é a permutação dos postos de `Y`:

* `S π = ∑_{i+1<n} |π(i+1) − π(i)|`, de modo que `ξₙ(X,Y) = 1 − 3·S(π)/(n²−1)`;
* `ξₙ(Y,X)` usa `S π⁻¹`;
* `ξ_sym = max(ξₙ(X,Y), ξₙ(Y,X))` é função decrescente de `M π = min (S π) (S π⁻¹)`.
-/

open Finset

namespace XiSym

/-- Distância entre naturais, `|a − b|`. -/
def dist (a b : ℕ) : ℕ := max a b - min a b

/-- `S(π) = ∑_{i+1<n} |π(i+1) − π(i)|`. -/
def S {n : ℕ} (π : Equiv.Perm (Fin n)) : ℕ :=
  ∑ i : Fin n, if h : i.val + 1 < n then dist (π ⟨i.val + 1, h⟩).val (π i).val else 0

/-- `M(π) = min(S(π), S(π⁻¹))`; o teste rejeita `H₀` para `M` pequeno. -/
def M {n : ℕ} (π : Equiv.Perm (Fin n)) : ℕ := min (S π) (S π⁻¹)

/-! ## 1. Simetria da lei conjunta -/

/-- A lei conjunta de `(S(π), S(π⁻¹))` sob a uniforme em `Sₙ` é simétrica:
a bijeção `π ↦ π⁻¹` troca as coordenadas. -/
theorem joint_symm (n a b : ℕ) :
    #{π : Equiv.Perm (Fin n) | S π = a ∧ S π⁻¹ = b} =
    #{π : Equiv.Perm (Fin n) | S π = b ∧ S π⁻¹ = a} := by
  apply Finset.card_bij' (fun π _ => π⁻¹) (fun π _ => π⁻¹)
  · intro π _; simp
  · intro π _; simp
  · intro π hπ
    simp only [mem_filter, mem_univ, true_and, inv_inv] at hπ ⊢
    exact ⟨hπ.2, hπ.1⟩
  · intro π hπ
    simp only [mem_filter, mem_univ, true_and, inv_inv] at hπ ⊢
    exact ⟨hπ.2, hπ.1⟩

/-- As marginais coincidem: `S(π)` e `S(π⁻¹)` têm a mesma lei. -/
theorem marginal_le_eq (n s : ℕ) :
    #{π : Equiv.Perm (Fin n) | S π⁻¹ ≤ s} = #{π : Equiv.Perm (Fin n) | S π ≤ s} := by
  apply Finset.card_bij' (fun π _ => π⁻¹) (fun π _ => π⁻¹)
  · intro π _; simp
  · intro π _; simp
  · intro π hπ; simpa using hπ
  · intro π hπ; simpa using hπ

/-- Identidade usada pela DP da cauda (Fase 2):
`#{M ≤ s} = 2·#{S ≤ s} − #{S ≤ s, S⁻¹ ≤ s}`, escrita sem subtração. -/
theorem min_cdf_identity (n s : ℕ) :
    #{π : Equiv.Perm (Fin n) | M π ≤ s} + #{π : Equiv.Perm (Fin n) | S π ≤ s ∧ S π⁻¹ ≤ s} =
    2 * #{π : Equiv.Perm (Fin n) | S π ≤ s} := by
  have hM : (univ.filter fun π : Equiv.Perm (Fin n) => M π ≤ s) =
      (univ.filter fun π => S π ≤ s) ∪ (univ.filter fun π => S π⁻¹ ≤ s) := by
    ext π; simp [M, min_le_iff]
  have hA : (univ.filter fun π : Equiv.Perm (Fin n) => S π ≤ s ∧ S π⁻¹ ≤ s) =
      (univ.filter fun π => S π ≤ s) ∩ (univ.filter fun π => S π⁻¹ ≤ s) := by
    ext π; simp
  rw [hM, hA, card_union_add_card_inter, marginal_le_eq]
  ring

/-! ## 2. Cota inferior `S(π) ≥ n − 1` -/

lemma dist_pos {a b : ℕ} (h : a ≠ b) : 1 ≤ dist a b := by
  unfold dist; omega

lemma sum_indicator_succ_lt (n : ℕ) :
    ∑ i : Fin n, (if i.val + 1 < n then 1 else 0) = n - 1 := by
  rw [Fin.sum_univ_eq_sum_range (fun i => if i + 1 < n then 1 else 0) n]
  rcases n with _ | k
  · simp
  · rw [sum_range_succ]
    have : ∑ i ∈ range k, (if i + 1 < k + 1 then 1 else 0) = ∑ i ∈ range k, 1 := by
      apply sum_congr rfl
      intro i hi
      simp only [mem_range] at hi
      simp [show i + 1 < k + 1 by omega]
    rw [this]; simp

/-- Cada salto vale pelo menos 1 (π é injetiva), logo `S(π) ≥ n − 1`. -/
theorem S_ge (n : ℕ) (π : Equiv.Perm (Fin n)) : n - 1 ≤ S π := by
  rw [← sum_indicator_succ_lt n]
  unfold S
  apply sum_le_sum
  intro i _
  by_cases h : i.val + 1 < n
  · simp only [h, dite_true, ite_true]
    apply dist_pos
    intro heq
    have := π.injective (Fin.ext heq)
    simp [Fin.ext_iff] at this
  · simp [h]

/-- A mesma cota vale para `M`. -/
theorem M_ge (n : ℕ) (π : Equiv.Perm (Fin n)) : n - 1 ≤ M π :=
  le_min (S_ge n π) (S_ge n π⁻¹)

end XiSym
