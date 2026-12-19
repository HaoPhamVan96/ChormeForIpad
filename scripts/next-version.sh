#!/usr/bin/env bash
# Tính version kế tiếp từ tag v* mới nhất + nội dung commit (giống Conventional Commits):
#   BREAKING CHANGE / "!:" / [major]  -> tăng major
#   feat: / [minor]                    -> tăng minor
#   còn lại (fix:, chore:, ...)        -> tăng patch
# Chưa có tag nào -> 1.0.0. Tham số 1 (patch|minor|major) ép kiểu tăng.
set -euo pipefail

FORCE="${1:-}"
LAST="$(git tag -l 'v[0-9]*' --sort=-v:refname | head -n1)"

if [ -z "$LAST" ]; then
  echo "1.0.0"
  exit 0
fi

IFS=. read -r MA MI PA <<<"${LAST#v}"
RANGE="$LAST..HEAD"
LOG="$(git log --format='%s%n%b' "$RANGE" 2>/dev/null || true)"

BUMP="patch"
if echo "$LOG" | grep -Eq '^[a-z]+(\(.+\))?!:|BREAKING CHANGE|\[major\]'; then
  BUMP="major"
elif echo "$LOG" | grep -Eq '^feat(\(.+\))?:|\[minor\]'; then
  BUMP="minor"
fi
[ -n "$FORCE" ] && BUMP="$FORCE"

case "$BUMP" in
  major) echo "$((MA + 1)).0.0" ;;
  minor) echo "$MA.$((MI + 1)).0" ;;
  *)     echo "$MA.$MI.$((PA + 1))" ;;
esac
