#!/usr/bin/env bash
# Portão de verificação do projeto xi-sym.
#   scripts/verify.sh quick   (~1 s)  checagens textuais, para o hook Stop
#   scripts/verify.sh full    (~5 min) tudo que sustenta o paper
#   scripts/verify.sh hook    modo quick com saída JSON para o hook Stop (não bloqueia)
# Código de saída ≠ 0 se algum portão falhar (modos quick/full).
set -uo pipefail
cd "$(dirname "$0")/.."
mode="${1:-quick}"
fails=(); warns=(); oks=()

pass() { oks+=("$1"); }
fail() { fails+=("$1"); }
warn() { warns+=("$1"); }

# ---------------------------------------------------------------- quick
lean_files=$(ls lean/XiSym/*.lean lean/XiSym.lean 2>/dev/null | grep -v Axioms.lean)
code=$(for f in $lean_files; do grep -Hnv '^\s*--' "$f" | sed 's/--.*$//'; done)
if grep -qE '\b(sorry|admit)\b' <<<"$code"; then fail "Lean: há sorry/admit: $(grep -lE '\b(sorry|admit)\b' $lean_files | tr '\n' ' ')"; else pass "Lean: sem sorry/admit"; fi
if grep -qE '\bnative_decide\b' <<<"$code"; then fail "Lean: há native_decide"; else pass "Lean: sem native_decide"; fi
if grep -qE ':[0-9]+:\s*(private )?axiom\b' <<<"$code"; then fail "Lean: há declaração axiom"; else pass "Lean: sem axiom próprio"; fi

# Todo teorema Lean precisa constar em STATEMENTS.md (revisão humana do enunciado)
for t in $(grep -hoE '^theorem [A-Za-z0-9_]+' $lean_files | awk '{print $2}'); do
  grep -q "\`$t\`" STATEMENTS.md || fail "STATEMENTS.md não lista o teorema \`$t\`"
done
pending=$(grep -c '^- \[ \]' STATEMENTS.md 2>/dev/null || true)
[[ "${pending:-0}" -gt 0 ]] && warn "STATEMENTS.md: $pending enunciado(s) Lean sem revisão humana"

# Paper: pendências visíveis
if [[ -f paper/main.tex ]]; then
  r=$(grep -c 'textcolor{red}' paper/main.tex); [[ $r -gt 0 ]] && warn "paper: $r campo(s) em vermelho para preencher"
  t=$(grep -c 'TODO' paper/refs.bib); [[ $t -gt 0 ]] && warn "refs.bib: $t referência(s) com TODO verify"
fi

# Dados: toda tabela de cauda tem a lei correspondente no pacote
for f in out/mintail_n*.tsv; do
  n=$(basename "$f" .tsv | sed 's/mintail_n//; s/\..*//')
  [[ "$f" == *.dict.tsv ]] && continue
  [[ -f XiSym.jl/data/cdf_n$n.tsv ]] || warn "pacote sem dados de n=$n (out/ tem)"
done

# ---------------------------------------------------------------- full
if [[ "$mode" == "full" ]]; then
  echo "== full: testes do pacote"
  to=$(cd XiSym.jl && julia --project=. -e 'using Pkg; Pkg.test()' 2>&1)
  grep -q "tests passed" <<<"$to" && pass "XiSym.jl: testes passam" || fail "XiSym.jl: testes falharam"
  echo "== full: DP contra força bruta"; julia -t 4 test_pull.jl >/tmp/xisym_dp.log 2>&1 && pass "DP = força bruta (n ≤ 14)" || fail "DP difere da força bruta (ver /tmp/xisym_dp.log)"
  echo "== full: momentos e tabelas"; julia -t 1 phase4.jl >/tmp/xisym_p4.log 2>&1 && pass "momentos exatos e tabelas regeneradas" || fail "phase4.jl falhou"
  echo "== full: tabelas do paper"
  snap=$(mktemp -d); cp paper/tab_crit_rows.tex paper/tab_crit_full.tex paper/tab_size_rows.tex "$snap"/
  if julia -t 1 paper/make_tab_crit.jl >/tmp/xisym_tabs.log 2>&1; then
    stale=""
    for t in tab_crit_rows.tex tab_crit_full.tex tab_size_rows.tex; do
      cmp -s "$snap/$t" "paper/$t" || stale+=" $t"
    done
    [[ -z "$stale" ]] && pass "Tabelas 1, 2 e A1 batem com out/" \
      || fail "tabelas do paper estavam desatualizadas e foram regeneradas:$stale (confira o texto)"
  else
    fail "make_tab_crit.jl falhou (ver /tmp/xisym_tabs.log)"
  fi
  rm -rf "$snap"
  echo "== full: Zhang"
  # captura antes de testar: com pipefail, `julia | grep -q` falha por SIGPIPE mesmo quando acha a linha
  zo=$(julia -t 1 zhang_check.jl 2>&1)
  zd=$(grep -oE 'todos os s: [0-9.e+-]+' <<<"$zo" | awk '{print $4}')
  if grep -q 'Var: Lema 2 == minha fórmula, n = 2..200: true' <<<"$zo" \
     && grep -q 'Cov: Lema 1 == minha fórmula, n = 4..200: true' <<<"$zo" \
     && awk -v d="${zd:-1}" 'BEGIN{exit !(d < 1e-12)}'; then
    pass "fórmulas = Lemas 1–2 de Zhang; p-valor igual (dif. $zd)"
  else fail "zhang_check.jl: divergência (ver saída)"; fi
  echo "== full: lake build + axiomas"
  if (cd lean && timeout 1800 lake build >/tmp/xisym_lake.log 2>&1); then
    ax=$(cd lean && lake env lean XiSym/Axioms.lean 2>&1)
    if grep -qE 'sorryAx|ofReduceBool|Lean\.trustCompiler' <<<"$ax"; then fail "Lean: teorema depende de sorryAx/native_decide"
    elif grep -q 'depends on axioms' <<<"$ax" && ! grep -vE 'propext|Classical.choice|Quot.sound|depends on axioms|^$' <<<"$(grep -oE '\[.*\]' <<<"$ax" | tr -d '[] ' | tr ',' '\n')" | grep -q .; then pass "Lean: compila; só axiomas padrão"
    else fail "Lean: axiomas inesperados: $ax"; fi
  else fail "lake build falhou (ver /tmp/xisym_lake.log)"; fi
  echo "== full: paper"; (cd paper && latexmk -pdf -interaction=nonstopmode -halt-on-error main.tex >/tmp/xisym_tex.log 2>&1) && pass "paper compila" || fail "paper não compila"
  grep -qE 'undefined' paper/main.log && fail "paper: referência indefinida"
fi

# ---------------------------------------------------------------- relatório
if [[ "$mode" == "hook" ]]; then
  (( ${#fails[@]} + ${#warns[@]} == 0 )) && exit 0
  msg="verify quick:"; for x in "${fails[@]}"; do msg+=$'\n'"FALHA: $x"; done; for x in "${warns[@]}"; do msg+=$'\n'"aviso: $x"; done
  jq -n --arg m "$msg" '{systemMessage:$m}'
  exit 0
fi
for x in "${oks[@]}";   do echo "ok     $x"; done
for x in "${warns[@]}"; do echo "aviso  $x"; done
for x in "${fails[@]}"; do echo "FALHA  $x"; done
(( ${#fails[@]} == 0 ))
