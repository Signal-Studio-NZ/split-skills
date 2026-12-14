#!/usr/bin/env bash
# Refresh the skills from the text the Split app publishes.
set -euo pipefail
cd "$(dirname "$0")/.."
BASE="${SPLIT_ORIGIN:-https://app.withsplit.com}"
curl -sf "$BASE/skills/webflow.md"        -o skills/split-webflow/SKILL.md
curl -sf "$BASE/skills/webflow-custom.md" -o skills/split-webflow-custom/SKILL.md
curl -sf "$BASE/skills/custom-site.md"    -o skills/split-custom-site/SKILL.md
curl -sf "$BASE/skills/test-cleanup.md"   -o skills/split-test-cleanup/SKILL.md
git status --short skills
