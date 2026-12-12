#!/usr/bin/env bash
# 自动分类未分类词条；已存在的手工子分类保持不变。
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
exec python3 "$ROOT/scripts/lib/organize_english.py" \
    "${1:-$ROOT/shared/rime-ice/tech_codes.dict.yaml}" \
    "$ROOT/backups/english-dictionary" --classify
