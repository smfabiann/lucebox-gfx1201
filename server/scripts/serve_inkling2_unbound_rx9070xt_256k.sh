#!/usr/bin/env bash
set -euo pipefail

# Serve Abiray's Inkling-2-Mini-Unbound-Uncensored-v3.1-GSQ-RCO-IQ3_XXS on a single
# AMD Radeon RX 9070 XT (gfx1201, 16 GB VRAM) at 256k q8_0 KV cache (100% GPU, zero CPU offload).
#
# Display / VRAM note:
#   Tested with monitors disconnected from the RX 9070 XT (display driven by the Ryzen iGPU),
#   leaving ~16,247 MiB of free VRAM on hip:0 for model weights, KV cache, and prefill workspace.
#
# Presets (override via environment variables):
#   Balanced 256k (default): 2,332-2,567 tok/s prefill, 50.9-73.3 tok/s decode, ~331 MiB free at 47k peak
#   Max 288k context:        MAX_CTX=294912 CHUNK=256 WF_CHUNK=256  (1,611-1,789 tok/s pp, ~73 MiB free)
#   Max prefill 224k:        MAX_CTX=229376 CHUNK=512 WF_CHUNK=""   (2,968-3,066 tok/s pp, ~485 MiB free)
#   Max prefill 192k:        MAX_CTX=196608 CHUNK=512 WF_CHUNK=""   (2,753-3,066 tok/s pp, ~987 MiB free)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LUCE_SERVER_BIN="${LUCE_SERVER_BIN:-$REPO_ROOT/server/build-hip/luce_server}"

MODEL="${MODEL:-}"
if [ $# -gt 0 ] && [[ "$1" != -* ]]; then
  MODEL="$1"
  shift
fi

if [ -z "$MODEL" ]; then
  echo "Usage: $0 /path/to/Inkling-2-Mini-Unbound-Uncensored-v3.1-GSQ-RCO-IQ3_XXS.gguf [extra luce_server flags...]" >&2
  echo "   or: MODEL=/path/to/model.gguf $0 [extra luce_server flags...]" >&2
  exit 1
fi

HOST="${HOST:-127.0.0.1}"
PORT="${PORT:-8080}"
TARGET_DEVICE="${TARGET_DEVICE:-hip:0}"
MAX_CTX="${MAX_CTX:-262144}"
CHUNK="${CHUNK:-512}"
WF_CHUNK="${WF_CHUNK-512}"

CMD=(
  "$LUCE_SERVER_BIN"
  "$MODEL"
  --profile none
  --no-draft
  --target-device "$TARGET_DEVICE"
  --cache-type-k q8_0
  --cache-type-v q8_0
  --chunk "$CHUNK"
  --max-ctx "$MAX_CTX"
  --host "$HOST"
  --port "$PORT"
  "$@"
)

if [ -n "$WF_CHUNK" ]; then
  exec env LUCE_INKLING2_WF_CHUNK="$WF_CHUNK" "${CMD[@]}"
else
  exec "${CMD[@]}"
fi
