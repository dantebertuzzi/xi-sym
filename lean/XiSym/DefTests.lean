import XiSym.Basic

/-!
# Testes unitários das definições

Conferem que `S` e `M` em Lean calculam o mesmo que a definição estatística, nos exemplos do
texto (Tao: definições sutis ganham "testes unitários"). Lean usa valores 0-based (`Fin n`).
Como `S` só depende de diferenças, o resultado é o mesmo da versão 1-based do paper.
-/

namespace XiSym

/-- Exemplo do texto: π = (2, 4, 3, 1) em notação 1-based, isto é, (1, 3, 2, 0) em 0-based. -/
def ex4 : Equiv.Perm (Fin 4) := ⟨![1, 3, 2, 0], ![3, 0, 2, 1], by decide, by decide⟩

-- S(π) = |4−2| + |3−4| + |1−3| = 5
example : S ex4 = 5 := by decide
-- π⁻¹ = (4, 1, 3, 2) em notação 1-based, logo S(π⁻¹) = 3 + 2 + 1 = 6
example : S ex4⁻¹ = 6 := by decide
example : M ex4 = 5 := by decide

/-- Identidade e reversão atingem o mínimo n − 1 (o "2" no início de cada linha da tabela). -/
example : S (1 : Equiv.Perm (Fin 5)) = 4 := by decide
def rev5 : Equiv.Perm (Fin 5) := ⟨![4, 3, 2, 1, 0], ![4, 3, 2, 1, 0], by decide, by decide⟩
example : S rev5 = 4 := by decide
example : M rev5 = 4 := by decide

/-- Uma permutação com saltos grandes: (1, 5, 2, 4, 3) em 1-based, logo S = 4 + 3 + 2 + 1 = 10. -/
def zig5 : Equiv.Perm (Fin 5) := ⟨![0, 4, 1, 3, 2], ![0, 2, 4, 3, 1], by decide, by decide⟩
example : S zig5 = 10 := by decide

/-- Primeiro teste em que `M` vem de `π⁻¹`: (3, 6, 1, 5, 2, 4) em 1-based, logo S = 3+5+4+3+2 = 17;
π⁻¹ = (3, 5, 1, 6, 4, 2), logo S⁻¹ = 2+4+5+2+2 = 15. (Sugerido pela auditoria de enunciados.) -/
def ex6 : Equiv.Perm (Fin 6) := ⟨![2, 5, 0, 4, 1, 3], ![2, 4, 0, 5, 3, 1], by decide, by decide⟩
example : S ex6 = 17 := by decide
example : S ex6⁻¹ = 15 := by decide
example : M ex6 = 15 := by decide

/-- Casos de borda n = 0, 1, 2. -/
example : ∀ π : Equiv.Perm (Fin 0), S π = 0 := by decide
example : ∀ π : Equiv.Perm (Fin 1), S π = 0 := by decide
example : ∀ π : Equiv.Perm (Fin 2), S π = 1 := by decide

end XiSym
