#!/bin/bash
# ask.sh — lanza una pregunta a varios modelos/bots a la vez y guarda las respuestas.
#
#   ./ask.sh "tu pregunta"                 # todos
#   ./ask.sh -e amp,gemini-flash "..."     # solo esos
#   ./ask.sh -l                            # lista motores
#
# Los motores remotos se llaman por SSH a un script auxiliar en tu server
# (AI_SERVER / AI_HELPER). Las claves API viven en ese server, no aquí.
set -uo pipefail
cd "$(dirname "$0")"

SERVER="${AI_SERVER:-user@example.com}"
HELPER="${AI_HELPER:-ai_panel_ask.sh}"

LOCAL=(copilot amp opencode ollama-qwen)
REMOTE=(deepseek-flash deepseek-pro gemini-flash groq-oss120b
        openrouter-nemotron openrouter-ling
        hermes-sysadmin hermes-secretary hermes-finance openhands)
ALL=("${LOCAL[@]}" "${REMOTE[@]}")

die() { echo "$*" >&2; exit 1; }

if [ "${1:-}" = "-l" ] || [ "${1:-}" = "--list" ]; then
  printf '%-20s %s\n' "LOCAL (solo si estan aqui)" ""
  printf '%-20s\n' "${LOCAL[@]}"
  printf '%-20s %s\n' "REMOTO (server)" ""
  printf '%-20s\n' "${REMOTE[@]}"
  exit 0
fi

if [ "${1:-}" = "-e" ] || [ "${1:-}" = "--engines" ]; then
  [ $# -ge 3 ] || die "uso: $0 -e motor1,motor2 \"pregunta\""
  IFS=',' read -r -a PICK <<< "$2"
  PROMPT="$3"
else
  PICK=("${ALL[@]}")
  PROMPT="${1:-}"
fi
[ -n "${PROMPT:-}" ] || die "falta la pregunta"

STAMP=$(date +%Y%m%d-%H%M%S)
OUT="out/$STAMP"
mkdir -p "$OUT"

run_one() {
  local e="$1" p="$2" f="out/$STAMP/$1.md"
  {
    echo "# $e"
    echo
    echo "## Pregunta"
    echo
    echo "$p"
    echo
    echo "## Respuesta"
    echo
    case "$e" in
      copilot)      command -v copilot >/dev/null || { echo "SKIP: copilot no instalado"; exit 0; }
                    timeout 600 copilot -s -p "$p" 2>&1 ;;
      amp)          command -v amp >/dev/null || { echo "SKIP: amp no instalado"; exit 0; }
                    timeout 600 amp -x "$p" 2>&1 ;;
      opencode)     command -v opencode >/dev/null || { echo "SKIP: opencode no instalado"; exit 0; }
                    timeout 600 opencode run "$p" 2>&1 | sed -E 's/\x1B\[[0-9;]*[mK]//g' ;;
      ollama-qwen)
        if ! ollama list 2>/dev/null | grep -q 'Qwen2.5-32B-Instruct-abliterated'; then
          echo "SKIP: modelo no instalado en Ollama"; exit 0; fi
        M='hf.co/mradermacher/Qwen2.5-32B-Instruct-abliterated-GGUF:Q4_K_M' P="$p" \
        python3 -c 'import json,os;print(json.dumps({"model":os.environ["M"],"messages":[{"role":"user","content":os.environ["P"]}],"stream":False,"options":{"num_predict":2000}}))' \
        | curl -s -m 900 http://localhost:11434/api/chat -d @- \
        | python3 -c 'import json,sys;d=json.load(sys.stdin);print(d.get("message",{}).get("content","") or d)' ;;
      *)
        local b64
        b64=$(printf '%s' "$p" | base64 -w0)
        ssh -o ConnectTimeout=10 "$SERVER" "$HELPER $e $b64" 2>&1 ;;
    esac
  } > "$f" 2>&1
}

echo "Pregunta: $PROMPT"
echo "Motores: ${PICK[*]}"
echo

for e in "${PICK[@]}"; do
  run_one "$e" "$PROMPT" &
done
wait

echo
echo "================ RESPUESTAS ================"
for e in "${PICK[@]}"; do
  echo
  echo "---------- $e ----------"
  sed -n '/^## Respuesta$/,$p' "$OUT/$e.md" | tail -n +3 | sed '/^$/N;/^\n$/D'
done
echo
echo "Guardado en $OUT/"
