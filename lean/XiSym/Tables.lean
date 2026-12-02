import XiSym.Basic

/-!
# Certificação das tabelas pequenas da lei de `M`

`minLaw n k` é a lista `#{π ∈ Sₙ : M π = s}` para `s = n−1, …, n−1+k−1`.
Os valores conferem com a força bruta e a DP em Julia (`enumerate.jl`, `corner_dp.jl`).
-/

open Finset

namespace XiSym

def minCount (n s : ℕ) : ℕ := #{π : Equiv.Perm (Fin n) | M π = s}

def minLaw (n k : ℕ) : List ℕ := (List.range k).map fun j => minCount n (n - 1 + j)

/-- `n = 3`, verificado pelo kernel (`decide`). -/
theorem minLaw_3 : minLaw 3 2 = [2, 4] := by decide

/-- `n = 4`, verificado pelo kernel (`decide`). -/
theorem minLaw_4 : minLaw 4 5 = [2, 4, 16, 0, 2] := by decide

/-- `n = 5`, verificado pelo kernel (`decide`). -/
theorem minLaw_5 : minLaw 5 8 = [2, 4, 18, 44, 10, 36, 2, 4] := by decide

set_option maxRecDepth 100000 in
/-- `n = 6`, verificado pelo kernel (`decide`, ~20 s). -/
theorem minLaw_6 : minLaw 6 13 = [2, 4, 20, 48, 134, 60, 172, 104, 126, 16, 32, 0, 2] := by decide

set_option maxRecDepth 100000 in
set_option maxHeartbeats 0 in
/-- `n = 7`, verificado pelo kernel (`decide +kernel`, ~2 min). Sem `native_decide`. -/
theorem minLaw_7 : minLaw 7 18 =
    [2, 4, 22, 52, 158, 360, 314, 640, 544, 932, 448, 800, 266, 340, 52, 100, 2, 4] := by
  decide +kernel

end XiSym
