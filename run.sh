#!/usr/bin/env bash
# Core of the `judgement` composite action. Runs in the CALLER's checkout. The bundled bin/judge
# is the CODE; everything that identifies a particular judgement — the two constitutions, the
# subject, the guidance, the credentials — arrives as DATA via env (set by action.yml from the
# caller's inputs/secrets), never from this action's own checkout.
#
# Env (set by action.yml):
#   JUDGE_MODE              ondemand | board
#   JUDGE_CONSTITUTION_A/B  a URL (https://… fetched live) or inline text
#   JUDGE_SUBJECT, JUDGE_GUIDANCE
#   ANTHROPIC_API_KEY       agent credentials (blank => bin/judge degrades to needs-judgment)
#   JUDGE_AGENT_CMD         optional override of the agent behind the judge
#   JUDGE_MIN_CONFIDENCE    uncertainty floor
#   GH_TOKEN, JUDGE_MAX_BATCH  (board mode)
set -euo pipefail
action_dir="$(cd "$(dirname "$0")" && pwd)"
JUDGE="$action_dir/bin/judge"
[ -x "$JUDGE" ] || { echo "::error::judge code not found at $JUDGE"; exit 1; }
export JUDGE_AGENT_CMD JUDGE_MIN_CONFIDENCE ANTHROPIC_API_KEY 2>/dev/null || true

case "${JUDGE_MODE:-ondemand}" in
  board)
    # Write the transparency report into the CALLER's workspace (not this action's ephemeral
    # checkout) so the workflow can commit it as a published record.
    export JUDGE_REPORTS_DIR="${GITHUB_WORKSPACE:-$PWD}/reports"
    JUDGE_CMD="$JUDGE" "$action_dir/bin/judge-board"
    ;;

  ondemand)
    # A constitution that looks like a URL goes in as {url}, otherwise as {text} — bin/judge
    # fetches the live url (binding text) when only a url is given.
    side_json() { # $1 = raw constitution input
      case "$1" in
        http://*|https://*) jq -n --arg u "$1" '{url:$u, text:""}' ;;
        *)                  jq -n --arg t "$1" '{url:"", text:$t}' ;;
      esac
    }
    req="$(jq -n \
      --argjson a "$(side_json "${JUDGE_CONSTITUTION_A:-}")" \
      --argjson b "$(side_json "${JUDGE_CONSTITUTION_B:-}")" \
      --arg subject "${JUDGE_SUBJECT:-}" \
      --arg guidance "${JUDGE_GUIDANCE:-}" '
      {constitution_a:$a, constitution_b:$b, subject:$subject, guidance:$guidance,
       context:{intake:"ondemand"}}')"

    verdict_json="$(printf '%s' "$req" | "$JUDGE")"
    v="$(printf '%s' "$verdict_json" | jq -r '.verdict')"
    r="$(printf '%s' "$verdict_json" | jq -r '.reason')"
    c="$(printf '%s' "$verdict_json" | jq -r '.confidence')"

    # Expose the verdict as step outputs (multiline-safe).
    if [ -n "${GITHUB_OUTPUT:-}" ]; then
      {
        echo "verdict=$v"
        echo "confidence=$c"
        echo "reason<<__JUDGE_EOF__"; echo "$r"; echo "__JUDGE_EOF__"
      } >> "$GITHUB_OUTPUT"
    fi
    if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
      { echo "## judgement"; echo "- **verdict:** $v"; echo "- **confidence:** $c"; echo "- **reason:** $r"; } >> "$GITHUB_STEP_SUMMARY"
    fi
    printf '%s\n' "$verdict_json"
    ;;

  *) echo "::error::unknown mode '${JUDGE_MODE:-}'"; exit 1 ;;
esac
