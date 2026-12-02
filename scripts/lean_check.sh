#!/usr/bin/env bash
# Hook PostToolUse (Edit|Write): compila o arquivo .lean editado e barra sorry/native_decide/axiom.
# Lê o JSON do hook em stdin; também aceita o caminho como $1 (uso manual).
# Saída: JSON com "decision":"block" e o motivo quando há problema (o modelo vê e corrige);
#        nada quando está tudo certo.
set -uo pipefail

f="${1:-}"
if [[ -z "$f" ]]; then
  f=$(jq -r '.tool_response.filePath // .tool_input.file_path // empty')
fi
[[ "$f" == *.lean ]] || exit 0
[[ -f "$f" ]] || exit 0

root="$(cd "$(dirname "$0")/.." && pwd)/lean"
case "$f" in "$root"/*) ;; *) exit 0 ;; esac
# Axioms.lean só imprime axiomas; Smoke/scratch não são do projeto
[[ "$(basename "$f")" == "Axioms.lean" ]] && exit 0

problems=()

# 1. Proibições textuais (ignora linhas de comentário)
code=$(grep -nv '^\s*--' "$f" | sed 's/--.*$//')
grep -qE '\bsorry\b'         <<<"$code" && problems+=("contém 'sorry' (prova pendente não é aceita como resultado)")
grep -qE '\bnative_decide\b' <<<"$code" && problems+=("usa 'native_decide' (amplia a base confiável; use decide ou decide +kernel)")
grep -qE '^\s*(axiom|private axiom)\b' <<<"$code" && problems+=("declara 'axiom' (proibido: só os três axiomas padrão do Lean)")
grep -qE '\badmit\b'         <<<"$code" && problems+=("contém 'admit'")

# 2. Compilação
# Teto de memória: sem ele, recompilar Tables.lean (minLaw_7, >10 GB) congelou o PC em 2026-12-01.
# Com o cgroup, o pior caso é o Lean ser morto, não o sistema travar.
out=$(cd "$root" && systemd-run --user --scope --quiet -p MemoryMax=6G -p MemorySwapMax=0 \
        timeout 600 lake env lean "$f" 2>&1)
rc=$?
if [[ $rc -eq 137 || $rc -eq 143 ]] || grep -qE '^Terminado|^Killed' <<<"$out"; then
  problems+=("estourou o teto de 6 GB de RAM e foi encerrado. Não aumente o teto; separe a parte pesada (ver TablesTotal.lean)")
fi
errs=$(grep -E ':[0-9]+:[0-9]+: error' <<<"$out" | head -15)
if [[ $rc -ne 0 || -n "$errs" ]]; then
  problems+=("não compila:"$'\n'"${errs:-$(tail -15 <<<"$out")}")
fi

if (( ${#problems[@]} )); then
  msg="Lean check falhou em $(basename "$f"):"
  for p in "${problems[@]}"; do msg+=$'\n'"- $p"; done
  msg+=$'\n'"Corrija antes de seguir. Não altere enunciados de teoremas para fazer a prova passar sem registrar isso em STATEMENTS.md."
  jq -n --arg r "$msg" '{decision:"block", reason:$r}'
fi
exit 0
