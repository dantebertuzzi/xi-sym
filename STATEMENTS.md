# Revisão humana dos enunciados Lean

O Lean garante que **a prova prova o enunciado escrito**, não que o enunciado escrito é o que se
queria dizer. Este arquivo lista toda definição e todo teorema de `lean/`, com o significado
pretendido, para uma pessoa conferir. Só uma pessoa marca `[x]`. Agentes podem anotar
"pré-revisão (IA)", mas nunca marcam a caixa.

Regras:
- Teorema novo em `lean/` ⇒ entrada nova aqui. `scripts/verify.sh` falha se faltar.
- Mudou o enunciado ⇒ desmarque a caixa e explique a mudança na entrada.
- Na dúvida sobre o significado, escreva um teste em `lean/XiSym/DefTests.lean`.

---

## Ponte dados → permutação (fora do Lean)

- [ ] **Correspondência estatística.** Sem empates, ordenando os pares por X, π(i) é o posto de Y
  na posição i. Então ξₙ(X,Y) = 1 − 3·S(π)/(n²−1). Ordenando por Y, os postos de X formam π⁻¹, logo
  ξₙ(Y,X) = 1 − 3·S(π⁻¹)/(n²−1). Sob independência com marginais contínuas, π é uniforme em Sₙ.
  *Onde:* §2 do paper, `xisym` em `XiSym.jl/src/XiSym.jl`. *Pré-revisão (IA):* conferido contra a
  definição (1) de Zhang (arXiv:2205.01769v3).

## Definições (`lean/XiSym/Basic.lean`, `Tables.lean`, `Expectation.lean`)

- [ ] `dist a b := max a b - min a b`. Significa |a − b| em ℕ.
- [ ] `S π := ∑ i : Fin n, if h : i+1 < n then dist (π ⟨i+1,h⟩) (π i) else 0`. Significa
  S(π) = Σ_{i=1}^{n−1} |π(i+1) − π(i)|. Os valores são 0-based, o que não muda as diferenças.
  *Testes:* `DefTests.lean` (exemplo do texto: S = 5, S⁻¹ = 6).
- [ ] `M π := min (S π) (S π⁻¹)`. Significa M(π), e ξ_sym = 1 − 3M/(n²−1).
- [ ] `minCount n s := #{π | M π = s}` e `minLaw n k := [minCount n (n−1+j) | j < k]`. Significa
  a linha n da lei de M, a partir de s = n − 1.
- [ ] `D n := ∑_{a,b<n} dist a b`. Significa Σ_{a,b<n} |a − b|.

## Teoremas

- [ ] `joint_symm`: `#{S π = a ∧ S π⁻¹ = b} = #{S π = b ∧ S π⁻¹ = a}`. A lei conjunta de
  (S(π), S(π⁻¹)) é simétrica (Proposição 1 do paper).
- [ ] `marginal_le_eq`: `#{S π⁻¹ ≤ s} = #{S π ≤ s}`. S(π) e S(π⁻¹) têm a mesma lei.
- [ ] `min_cdf_identity`: `#{M ≤ s} + #{S ≤ s ∧ S⁻¹ ≤ s} = 2·#{S ≤ s}`. A redução ao "canto" que
  a DP usa (Proposição 2, eq. 2). *Atenção:* é o resultado que justifica o algoritmo.
- [ ] `S_ge`: `n − 1 ≤ S π`. A subtração em ℕ trunca, mas em n = 0 o enunciado vale trivialmente.
- [ ] `M_ge`: `n − 1 ≤ M π`.
- [ ] `three_D`: `3·D n + n = n³`. Significa D(n) = (n³ − n)/3.
- [ ] `sum_S`: `3·∑_π S π = n!·(n² − 1)`. Significa E[S] = (n² − 1)/3 sob a uniforme, **para n ≥ 1**. *Atenção:*
  `n^2 - 1` é subtração em ℕ; para n ≥ 1 coincide com a inteira, e em n = 0 os dois lados valem 0
  (a identidade vale, mas a leitura como E[S] não: E[S] = 0 ≠ −1/3). O paper diz "for every n ≥ 1".
- [ ] `minLaw_3`, `minLaw_4`, `minLaw_5`, `minLaw_6`, `minLaw_7`: as linhas n = 3..7 da lei de M, conferidas pelo kernel com
  `decide`. *Conferir:* que as listas batem com `out/joint_n*.tsv` e com a Tabela do paper.
- [ ] `minLaw_3_total`, `minLaw_4_total`, `minLaw_5_total`, `minLaw_6_total`, `minLaw_7_total` (`TablesTotal.lean`): `(minLaw n k).sum = n!`, com
  k = 2, 5, 8, 13, 18 para n = 3..7. Diz que as k linhas listadas cobrem todas as n! permutações,
  logo são a lei inteira de M (não há valor de M além de n−1+k−1). *Conferir:* que k bate com o
  número de linhas da Tabela do paper. *Pré-revisão (IA):* 2+4 = 6, 2+4+16+0+2 = 24.
