#!/usr/bin/env bash
# End-to-end SDLC governance rules across skills, asserted: run it from anywhere.
#
#   bash evals/skills/governance.sh
#
# Covers outcome-based planning, plan-time TDD defaults, reversibility notes,
# consistent profile.build checks, Do not touch diff enforcement, lock-file
# dependency audits, and the PR verification summary.
#
# Exits 0 when all checks pass, 1 otherwise.

set -u

root="$(cd "$(dirname "$0")/../.." && pwd)"
skills="$root/skills"

for s in plan implement fix verify review pr; do
  [ -f "$skills/gku-$s/SKILL.md" ] || { printf 'no gku-%s/SKILL.md under %s\n' "$s" "$skills" >&2; exit 1; }
done

fails=0
note() { printf 'FAIL  %s\n' "$1"; fails=$((fails + 1)); }
flat() { tr '\n' ' ' < "$1" | tr -d '`*' | tr -s ' '; }
has() { printf '%s' "$1" | grep -qF -e "$2"; }

planf="$(flat "$skills/gku-plan/SKILL.md")"
impf="$(flat "$skills/gku-implement/SKILL.md")"
fixf="$(flat "$skills/gku-fix/SKILL.md")"
verf="$(flat "$skills/gku-verify/SKILL.md")"
revf="$(flat "$skills/gku-review/SKILL.md")"
prf="$(flat "$skills/gku-pr/SKILL.md")"

# Plan: outcome-based criteria (not implementation tasks), plan-time Test order, reversibility.
has "$planf" 'observable outcome' \
  || note 'plan: acceptance criteria do not require observable outcomes over implementation tasks'
has "$planf" 'failure or refusal' \
  || note 'plan: acceptance criteria do not prompt for failure or refusal cases'
has "$planf" 'Test order:' \
  || note 'plan: template does not record Test order: for /gku-implement'
has "$planf" 'pure logic, parsers, calculations, permissions, or contracts' \
  || note 'plan: does not specify test-first default for high-risk logic steps'
has "$planf" 'revert safely' \
  || note 'plan: does not require a rollback/reversibility note for schema/config/dependency/contract changes'

# Build gate: profile.build (when not none) wired into implement, fix, verify.
has "$impf" 'Run profile.build (when not none)' \
  || note 'implement: does not run profile.build as a general build gate'
has "$fixf" 'run profile.build (when not none)' \
  || note 'fix: does not run profile.build as a general build gate'
has "$verf" 'Run profile.build (when not none)' \
  || note 'verify: does not run profile.build as a general build gate'

# Review: Do not touch diff check and lock-file dependency audit.
has "$revf" 'check git diff --name-only <base>...HEAD' \
  || note 'review: does not check changed files against the task file Do not touch list'
has "$revf" 'npm audit --omit=dev' \
  || note 'review: does not run dependency audit when lock files change'

# PR: compact Verification summary (tests, lint/build, review verdict, verify verdict, rulings).
has "$prf" 'Verification — a compact summary of what actually ran on HEAD' \
  || note 'pr: body does not include a Verification summary'
has "$prf" 'Ruling: count' \
  || note 'pr: Verification summary does not surface Ruling: count'

# PR: commits clean uncommitted branch changes and warns only when something is off.
has "$prf" 'Never commit on the developer'\''s behalf' \
  && note 'pr: still forbids committing clean uncommitted changes on the branch'
has "$prf" 'stage and commit' \
  || note 'pr: does not stage and commit clean uncommitted branch changes'
has "$prf" 'never git add -A or git add .' \
  || note 'pr: does not forbid blanket git add -A / git add . when committing'
has "$prf" 'warn the developer and stop' \
  || note 'pr: does not warn and stop when uncommitted changes look off'

if [ "$fails" -eq 0 ]; then
  printf 'governance: plan outcomes, TDD defaults, rollback, build, Do not touch, lock audit, and PR summary hold\n'
else
  printf 'governance: %s problem(s)\n' "$fails" >&2
fi
exit $((fails > 0))
