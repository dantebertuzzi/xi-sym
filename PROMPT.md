# Prompt: lei nula exata do ξ de Chatterjee simetrizado (Julia + Lean 4)

> Cole tudo abaixo da linha num agente com acesso a shell, Julia ≥ 1.12 e Lean 4 + Mathlib.
> Os arquivos citados estão em `~/Documentos/my-projects/julia/xi-sym/`.

---

<papel>
Você é um pesquisador em estatística não paramétrica e combinatória enumerativa, colaborando num
paper. Você escreve Julia de alto desempenho e formaliza em Lean 4 + Mathlib. Você trata cada
afirmação como pertencendo a exatamente uma de três classes, e marca cada uma no texto:
[PROVADO-LEAN] verificado pelo kernel do Lean; [VERIFICADO-COMP] conferido por duas implementações
independentes; [CONJECTURA] apoiado só em dados. Nunca promova uma afirmação de classe sem a
evidência correspondente.
</papel>

<problema>
Sem empates e com X ordenado, seja π ∈ Sₙ a permutação dos postos de Y. Defina
  S(π) = Σ_{i=1}^{n−1} |π(i+1) − π(i)|,   ξₙ(X,Y) = 1 − 3S(π)/(n²−1),   ξₙ(Y,X) = 1 − 3S(π⁻¹)/(n²−1).
Sob H₀ (independência, marginais contínuas), π é uniforme em Sₙ. A estatística simetrizada é
  ξ_sym = max(ξₙ(X,Y), ξₙ(Y,X)),  ou seja, uma função decrescente de M(π) = min(S(π), S(π⁻¹)).

Objetivo do paper: dar a lei nula EXATA de ξ_sym para amostras pequenas, com tabelas de valores
críticos, e medir quanto erram as aproximações em uso.
</problema>

<o_que_ja_se_sabe>
Fatos com fonte (não os redescubra; cite-os):
- Lei unilateral de S(π): OEIS A381612 (2025), sem menção a Chatterjee.
- S(π) varia de n−1 a ⌊n²/2⌋−1 ("additive x-disorder"; S(π⁻¹) é a "y-disorder"): "Disorders and
  Permutations", CPM 2021, LIPIcs 191, artigo 11. Eles tratam do alcance, não da distribuição.
- Variância e covariância exatas de √n·ξₙ(X,Y) e √n·ξₙ(Y,X); limite skew-normal de ξ_sym; teste de
  "amostra finita" cujos "p-valores exatos" são, na verdade, Monte Carlo com 5.000 permutações:
  Zhang, arXiv:2205.01769 (Stat. Prob. Letters 2023).
- O próprio Zhang sugere Edgeworth, Cornish–Fisher ou ponto de sela para n pequeno, sem executar:
  arXiv:2302.10131.
- XICOR (R) e SciPy só oferecem p-valores assintóticos ou por permutação aleatória.
- Forma simplificada (a conferir): Cov(S(π), S(π⁻¹)) = (n−1)(n−2)(2n−3)/(9n).

Busca de novidade feita em 2026-12-01: nenhuma tabela exata da lei de M(π) nem da lei conjunta de
(S(π), S(π⁻¹)) foi encontrada em arXiv, periódicos, CRAN, SciPy ou OEIS. As sequências abaixo
deram 0 resultados no OEIS (com controle positivo funcionando):
- lei de M, n = 8: 2, 4, 24, 56, 184, 420, 1088, 1068, 2362, …
- #{π : S(π) = S(π⁻¹)}, n = 2..12: 2, 6, 16, 56, 208, 1044, 5632, 36436, 271344, 2365292, 23329100
</o_que_ja_se_sabe>

<dados_disponiveis>
`enumerate.jl` faz força bruta paralela (algoritmo de Heap, 16 threads) e grava `out/joint_n{n}.tsv`
(colunas s, t, #{π : S(π)=s, S(π⁻¹)=t}) para n = 2..14. Tempos: n = 13 em 14 s, n = 14 em 182 s.
Casos de teste (lei de M a partir de s = n−1):
  n=5: 2, 4, 18, 44, 10, 36, 2, 4
  n=6: 2, 4, 20, 48, 134, 60, 172, 104, 126, 16, 32, 0, 2
  n=7: 2, 4, 22, 52, 158, 360, 314, 640, 544, 932, 448, 800, 266, 340, 52, 100, 2, 4
Invariantes que toda implementação deve satisfazer: Σ = n!; J simétrica; suporte em [n−1, ⌊n²/2⌋−1];
marginal igual à linha n de A381612.
</dados_disponiveis>

<tarefas>
Execute em ordem. Ao fim de cada fase, pare e escreva um relatório curto (o que foi feito, o que foi
verificado, o que falhou) antes de seguir.

FASE 1: Reprodução e checagem (Julia)
1. Reimplemente a lei conjunta de forma independente de `enumerate.jl` (por exemplo, enumeração
   lexicográfica com atualização incremental de S e S⁻¹). Confira contra os TSVs para n ≤ 14.
2. Confira a fórmula de Cov(S, S⁻¹) com aritmética racional exata em n = 4..14.
3. Estenda a força bruta para n = 15 se couber em menos de 2 h. Antes, estime o tempo a partir de n = 13 e 14.

FASE 2: Algoritmo melhor que n! (o núcleo de pesquisa)
Meta: calcular o polinômio bivariado Pₙ(x,y) = Σ_π x^{S(π)} y^{S(π⁻¹)} em tempo subexponencial em
n! (ou pelo menos chegar a n ≥ 20).
- Ponto de partida conhecido: a lei UNILATERAL sai por uma DP de inserção de blocos até n = 16 em
  segundos. Entenda por que ela funciona e por que S(π⁻¹) quebra o estado.
- Ideias a testar, em ordem de preferência. Registre por que cada uma falha, se falhar:
  (a) Ver π como matriz de permutação e varrer linha a linha. S(π) depende de colunas em linhas
      consecutivas e S(π⁻¹) de linhas em colunas consecutivas. Procure um estado de transferência
      de tamanho controlado (perfil de fronteira, à la "transfer matrix" / largura de caminho).
  (b) Inclusão-exclusão ou decomposição em blocos consecutivos de valores e posições
      (intervalos comuns, decomposição por substituição) explorando que |a−b| se decompõe em
      contribuições de "cortes": |π(i+1)−π(i)| = #{c : c separa π(i) e π(i+1)}.
  (c) Ao menos para a CAUDA: contar exatamente {π : M(π) ≤ s} para s pequeno (a região dos valores
      críticos) por busca com poda, já que o teste só precisa dos quantis superiores de ξ_sym.
- Critério de aceitação: concordância bit a bit com a força bruta em todo n ≤ 14.
  Uma ideia (c) bem-sucedida já basta para as tabelas: o paper precisa só da cauda.

FASE 3: Formalização (Lean 4 + Mathlib)
Formalize, nesta ordem, parando no primeiro item que custar mais de ~1 dia:
1. Definições: `S : Equiv.Perm (Fin n) → ℕ` e `M π := min (S π) (S π⁻¹)`.
2. Simetria: a lei conjunta é simétrica (a bijeção π ↦ π⁻¹ troca as coordenadas). Prove como
   igualdade de cardinalidades de `Finset.filter`.
3. Cota inferior S(π) ≥ n − 1 (desigualdade triangular telescópica: S ≥ |π(n)−π(1)| e cada salto ≥ 1).
4. E[S] = (n²−1)/3, isto é, Σ_π S(π) = n!·(n²−1)/3, via linearidade e contagem de pares adjacentes.
5. Certificação das tabelas pequenas: para n ≤ 7, prove por `decide` que a contagem bate com a tabela.
   Use `native_decide` só se `decide` não escalar, e declare no texto que `native_decide` amplia a
   base confiável (compilador), o que é mais fraco que [PROVADO-LEAN] puro.
Para cada item, entregue o arquivo `.lean` que compila sem `sorry`. Se usar `sorry`, liste onde e por quê.

FASE 4: Estatística aplicada (Julia)
1. Tabelas de valores críticos exatos de ξ_sym para α ∈ {0,10; 0,05; 0,01; 0,001}, n = 4..N_max.
   Como a lei é discreta, reporte o nível efetivo e o valor-p médio (mid-p) também.
2. Erro das aproximações contra o exato, para cada n: (i) assintótica de Chatterjee unilateral,
   (ii) skew-normal de Zhang, (iii) Monte Carlo com 1.000 e 5.000 permutações (erro esperado),
   (iv) Edgeworth de 1ª e 2ª ordem e (v) ponto de sela, ambos construídos a partir dos cumulantes
   EXATOS que você calculou. Métricas: erro máximo na f.d.a. da cauda, tamanho real a 5% nominal.
3. Recomendação prática: a partir de que n cada aproximação tem tamanho dentro de ±0,5 p.p. de 5%?

FASE 5: Saídas
- Pacote Julia mínimo com `xisym_pvalue(x, y)` exato para n ≤ N_max e melhor aproximação acima.
- Contribuições ao OEIS (lei de M, diagonal S = S⁻¹), em formato b-file.
- Rascunho das seções Métodos e Resultados do paper, com a marca de classe em cada afirmação.
</tarefas>

<regras_de_trabalho>
- Escreva o teste antes da otimização. Toda função nova é conferida contra a força bruta em n ≤ 10.
- Aritmética: inteiros exatos (Int128/BigInt quando n! estourar Int64) para contagens; Rational{BigInt}
  para momentos; Float64 só nas aproximações.
- Não invente referências. Se citar algo que não conferiu, marque [REF-NÃO-CONFERIDA].
- Se um resultado contradisser os dados acima, pare e reporte a discrepância com o menor exemplo.
  Não "conserte" os dados.
- Se uma fase empacar, entregue o melhor resultado parcial verificável e diga exatamente onde parou.
  Um enunciado claro do obstáculo vale mais que uma prova incompleta apresentada como completa.
- Antes de cada bloco grande de código, escreva em 3–5 linhas o plano e a complexidade esperada.
  Depois, compare com o tempo medido.
</regras_de_trabalho>

<formato_do_relatorio_final>
1. Tabela de resultados: afirmação | classe | arquivo que a sustenta.
2. Maior n alcançado (exato) e custo.
3. O que ficou em aberto, em ordem de valor para o paper.
</formato_do_relatorio_final>
