#!/usr/bin/env bash
# 查看中文状态的输入分叉树；参数：--depth 8 --min-count 2。
set -euo pipefail
ROOT="$(cd -- "$(dirname -- "$0")/.." && pwd)"
exec python3 "$ROOT/scripts/lib/input_tree.py" "$ROOT/shared/input-history/input.sqlite3" "$@"
