import XiSym.Tables

/-!
# Completude das tabelas pequenas

As linhas de `minLaw n k` somam `n!`, logo são a lei inteira de `M`.

Fica num arquivo separado de `Tables.lean` de propósito: `minLaw_7` (`decide +kernel`) passa de
10 GB de RAM ao ser recompilado. Aqui só se usa o enunciado já certificado, sem refazer a conta.
Não edite `Tables.lean` sem necessidade, porque qualquer mudança nele força essa recompilação.
-/

namespace XiSym

theorem minLaw_3_total : (minLaw 3 2).sum = Nat.factorial 3 := by rw [minLaw_3]; rfl
theorem minLaw_4_total : (minLaw 4 5).sum = Nat.factorial 4 := by rw [minLaw_4]; rfl
theorem minLaw_5_total : (minLaw 5 8).sum = Nat.factorial 5 := by rw [minLaw_5]; rfl
theorem minLaw_6_total : (minLaw 6 13).sum = Nat.factorial 6 := by rw [minLaw_6]; rfl
theorem minLaw_7_total : (minLaw 7 18).sum = Nat.factorial 7 := by rw [minLaw_7]; rfl

end XiSym
