# Pendências antes de submeter

## Preencher (em vermelho no PDF)
- [x] Nome e afiliação: Dante Bertuzzi, Independent researcher
- [x] E-mail de contato: dantesbertuzzi@gmail.com
- [x] URL do repositório: https://github.com/dantebertuzzi/xi-sym
- [x] ORCID: 0009-0007-5223-2814 (dígito verificador conferido)

## Antes de submeter, obrigatório
- [ ] Revisar e marcar cada caixa de `../STATEMENTS.md` (15 enunciados). A seção "Use of AI tools" foi
  suavizada em 2026-12-02 e não afirma mais essa revisão; depois de marcar, a frase mais forte pode voltar.
- [ ] Ler a seção "Use of AI tools" e ajustar à política da revista escolhida

## Referências (conferidas em 2026-12-01)
- [x] Todas as 15 entradas têm metadados conferidos em fonte primária: Crossref (DOIs), DataCite e Dagstuhl (CPM 2021), arXiv, CRAN e docs do SciPy. Agora há DOI em todos os artigos.
- [x] Correções feitas: autores da CPM 2021 (Bulteau, Giraudo, Vialette; pp. 11:1–11:15); nome completo de Franklin (LeRoy A.); ordem dos autores do XICOR (Holmes, Chatterjee; v0.4.1, 2023); Zhang (2023) = SPL 194, artigo 109759.
- [x] Removido o "Article 39" de Phipson & Smyth, que não estava confirmado (fica o DOI).
- [x] Frase sobre XICOR e SciPy ajustada à documentação (SciPy só enumera tudo quando n! ≤ nº de reamostragens).
- [ ] **Zhang (2023), conteúdo:** só a versão HTML v3 do arXiv foi lida. Se tiver acesso, abra o PDF publicado (doi:10.1016/j.spl.2022.109759) e confirme que os Lemas 1–2 e a definição do teste são os mesmos.
- [ ] (opcional) arXiv:2406.16859 cita "Zhang, 2024, Commun. Stat. – Theory Methods" como trabalho anterior. Pode ser a versão publicada de arXiv:2302.10131; se for, troque a citação pela publicada. Não confirmado.

## Refazer antes de enviar
- [ ] Busca de novidade no arXiv dos últimos 3 meses ("Chatterjee" + "exact" / "symmetric")
- [ ] Reconfirmar no OEIS que as duas sequências seguem ausentes, e decidir se submete (`../oeis/`)

## Regenerar (se os dados mudarem)
- `julia phase4.jl` → tabelas em `out/`
- `julia paper/make_figures.jl` → `fig_size.pdf`
- `julia paper/make_tab_crit.jl` → Tabela 1 (`tab_crit_rows.tex`), Tabela 2 (`tab_size_rows.tex`) e
  linhas do apêndice (`tab_crit_full.tex`); imprime as faixas citadas no texto, para conferir
- `latexmk -pdf main.tex`

## Escolher a revista
Candidatas: Statistics & Probability Letters (onde Zhang publicou), Journal of Statistical
Computation and Simulation, Computational Statistics, Stat. Confira o limite de páginas
(o manuscrito tem 10) e o estilo de referências de cada uma.
