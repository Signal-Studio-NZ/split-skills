#!/usr/bin/env bash
# Refresh the skills from the text the Split app publishes.
set -euo pipefail
cd "$(dirname "$0")/.."
BASE="${SPLIT_ORIGIN:-https://app.withsplit.com}"
curl -sf "$BASE/skills/webflow-ab-test.md" -o skills/split-webflow-ab-test/SKILL.md
curl -sf "$BASE/skills/test-cleanup.md"   -o skills/split-test-cleanup/SKILL.md
git status --short skills
