# Como a IA trabalha neste projeto, e de onde vêm as regras

Este documento explica as regras do `CLAUDE.md` e do harness (`scripts/`, `.claude/`), ligando
cada uma à sua fonte. Pesquisado em 2026-12-01. Para cada fonte vale distinguir o que ela
**documenta** do que é **nossa adaptação**.

## 1. O que as fontes documentam

### Levent Alpöge (Anthropic): provas assistidas por Claude e formalizadas em Lean, nov/2026
Fontes: [Wikipedia: Alpöge's proof of the Riemann hypothesis](https://en.wikipedia.org/wiki/Alp%C3%B6ge's_proof_of_the_Riemann_hypothesis),
[Wikipedia: Levent Alpöge](https://en.wikipedia.org/wiki/Levent_Alp%C3%B6ge),
[Scientific American](https://www.scientificamerican.com/article/the-ai-riemann-hypothesis-proof-is-almost-certainly-true-independent-mathematicians-attest/),
[OfficeChai](https://officechai.com/stories/levent-alpoge-riemann-hypothesis/).

- **Não há prompts, harness nem arquivo de instruções publicados.** Nada do que vem abaixo é
  "o harness do Alpöge". É o que se sabe do processo.
- **Humano guia, modelo executa.** Pelo relato do WSJ citado na Wikipedia, o Claude "did not work
  autonomously" e Alpöge "guided the model". O desenvolvimento levou ~6 semanas.
- **Do modelo simplificado à prova completa.** Pelo relato dele, em dezenas de casos o Claude
  "took an insight from a toy setting … and carried the argument over to a full proof".
- **Lean como juiz final.** A afirmação veio acompanhada de uma formalização (~17 milhões de linhas)
  em vez de um artigo legível.
- **Fidelidade do enunciado**, pelos critérios da comunidade Lean:
  1. o enunciado importa uma definição de RH já vetada no Mathlib;
  2. o código compila e foi exportado várias vezes, por voluntários diferentes;
  3. ferramentas comparadoras mostram que o código prova o enunciado sem redefini-lo;
  4. a exportação passa por todos os verificadores conhecidos, só com os três axiomas padrão.
- **Críticas:** não há prova legível; Granville e Radziwiłł criticaram a falta de compreensão
  humana. O próprio Alpöge escreveu: "the Lean is full of garbage obviously, but compiles".
  Não houve revisão por pares até 2026-12-01.

### Terence Tao
Fontes: [Terence Tao on AI: a living summary](https://teorth.github.io/tao-web/ai-views.html),
[Quanta, jun/2026](https://www.quantamagazine.org/how-terry-tao-became-an-evangelist-for-ai-in-math-20260608/).

- **Divisão de papéis:** "humans author (or carefully review) the statements of theorems while
  automation handles the proofs", com "unit tests" para definições sutis.
- **Verificação independente:** "I would caution against using AI tools without the ability to
  independently verify their output". O verificador deve ser "primarily human-coded and not subject
  to hallucinations".
- **Confiança:** "AI tools do not rate their own confidence accurately". Citações inventadas são
  comuns, e o risco é "the appearance of substance without the substance".
- **Decomposição:** projetos em lemas pequenos que se fecham um a um (PFR: 13 seções e lemas de
  ~5 linhas). A IA fica com os subproblemas fáceis, e o humano com o difícil e com o escopo.
- **Sinal de alerta:** uma sequência de sucessos fáceis sugere hipótese mal enunciada; conferir
  contraexemplos pequenos primeiro.
- **Divulgação:** tornar a declaração de uso de IA "routine rather than shameful", e verificar por
  conta própria antes de publicar.
- **"Impedance mismatch":** gerar provas ficou mais rápido que verificá-las e digeri-las.

### LeanTool (CLAUDE.md de projeto Lean)
Fonte: [GasStationManager/LeanTool CLAUDE.md](https://raw.githubusercontent.com/GasStationManager/LeanTool/main/CLAUDE.md).

- **Ciclo sorry-first:** "Start with stub implementations, with sorrys in place of proofs". Extrair
  os objetivos, testar, provar um `sorry` por vez, e repetir "until … all sorrys are replaced".

### Outras referências do mesmo período (não lidas por inteiro)
- Erdős #728, #397: informal → Aristotle (Lean) → aceito por Tao
  ([arXiv:2601.07421](https://arxiv.org/pdf/2601.07421)). Lição recorrente: a escolha de
  formalização pode mudar o que foi provado (o caso de "density" → "lower/upper density").
- Fluxos construtor/revisor com humanos responsáveis pelos enunciados: por exemplo
  [arXiv:2611.08849](https://arxiv.org/pdf/2611.08849) e
  [arXiv:2611.30361](https://arxiv.org/pdf/2611.30361) (só resumos lidos).

## 2. Como isso virou regra aqui

| Princípio (fonte) | Implementação neste projeto |
|---|---|
| Humanos revisam os enunciados (Tao; critério 1 da comunidade Lean) | `STATEMENTS.md`: cada teorema com o significado pretendido e uma caixa que só uma pessoa marca. `verify.sh` falha se um teorema não estiver listado. |
| Testes unitários para definições (Tao) | `lean/XiSym/DefTests.lean`: o exemplo do texto calculado pelo kernel. |
| Lean como juiz e só os axiomas padrão (Alpöge, Sutherland) | hook `lean_check.sh` a cada edição; `verify.sh full` roda `#print axioms` e falha com `sorryAx`/`ofReduceBool`. |
| Proibir atalhos de confiança | `sorry`, `admit`, `native_decide` e `axiom` são barrados pelo hook. |
| Sorry-first, um objetivo por vez (LeanTool, PFR) | ciclo do subagente `lean-prover`. |
| Quem prova não audita o próprio enunciado (fluxos construtor/revisor) | subagentes separados: `lean-prover` (só prova) e `statement-auditor` (só lê e critica). |
| Verificador independente, não-IA quando possível (Tao) | duas implementações por número (`independent-checker`); força bruta contra DP; Lean. |
| A IA não avalia bem a própria confiança (Tao) | classes de evidência obrigatórias no texto; o subagente `referee` procura afirmações universais. |
| Sucessos fáceis são alerta (Tao) | regra: resultado que contradiz expectativa ou fecha rápido demais pede checagem extra. Precedente: "nunca excede o nível" caiu em n = 19. |
| Legibilidade (crítica ao "full of garbage but compiles") | provas curtas e comentadas; o paper explica cada resultado em prosa, e o Lean confirma. |
| Citações inventadas (Tao) | nenhuma referência sem fonte; `TODO verify` no `refs.bib` até alguém conferir. |
| Divulgação (Tao) | seção de declaração de uso de IA no paper (pendente; ver `paper/CHECKLIST.md`). |

## 3. O que não adotamos, e por quê
- **Escala de agentes em paralelo** (por exemplo, o experimento de agosto com 60 agentes e
  650 ideias): o problema aqui é pequeno, e o gargalo é verificação, não geração.
- **Formalização gigante sem texto legível:** é justamente o ponto mais criticado no caso RH.
