#!/bin/bash
input=$(cat)

MODEL=$(echo "$input" | jq -r '.model.display_name')
EFFORT=$(echo "$input" | jq -r '.effort.level // empty')
CWD=$(echo "$input" | jq -r '.workspace.current_dir // empty')
SESSION_CENTS=$(echo "$input" | jq -r '(.cost.total_cost_usd // 0) * 100')
SESSION_NAME=$(echo "$input" | jq -r '.session_name // empty')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
# INPUT_TOKEN=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0')
# OUTPUT_TOKEN=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0')

GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; CYAN=$'\033[36m'; RESET=$'\033[0m'

# Color for a percentage: red from 90, yellow from 70, green below.
pct_color() {
  if   [ "$1" -ge 90 ]; then echo "$RED"
  elif [ "$1" -ge 70 ]; then echo "$YELLOW"
  else echo "$GREEN"; fi
}

# Cents to dollars, without a trailing ".00".
to_usd() {
  awk -v cents="$1" 'BEGIN { usd = sprintf("%.2f", cents / 100); sub(/\.00$/, "", usd); print usd }'
}

# Seconds since a file was last modified.
file_age() {
  echo $(( $(date +%s) - $(stat -f %m "$1" 2>/dev/null || stat -c %Y "$1") ))
}

# ── OAuth token ───────────────────────────────────────────────────────────────
get_oauth_token() {
  [ -n "$CLAUDE_CODE_OAUTH_TOKEN" ] && echo "$CLAUDE_CODE_OAUTH_TOKEN" && return
  if command -v security >/dev/null 2>&1; then
    local blob; blob=$(security find-generic-password -s "Claude Code-credentials" -w 2>/dev/null)
    local tok; tok=$(echo "$blob" | jq -r '.claudeAiOauth.accessToken // empty' 2>/dev/null)
    [ -n "$tok" ] && echo "$tok" && return
  fi
  local creds="$HOME/.claude/.credentials.json"
  if [ -f "$creds" ]; then
    local tok; tok=$(jq -r '.claudeAiOauth.accessToken // empty' "$creds" 2>/dev/null)
    [ -n "$tok" ] && echo "$tok" && return
  fi
}

# ── Fetch extra usage (cached 5 min, 10 min back-off after a failure) ─────────
CACHE_DIR="$HOME/.claude/cache"
CACHE_FILE="$CACHE_DIR/statusline-usage-cache.json"
NEG_CACHE="$CACHE_DIR/statusline-usage-neg-cache"
mkdir -p "$CACHE_DIR"

needs_refresh=true
[ -f "$CACHE_FILE" ] && [ "$(file_age "$CACHE_FILE")" -lt 300 ] && needs_refresh=false
[ -f "$NEG_CACHE" ] && [ "$(file_age "$NEG_CACHE")" -lt 600 ] && needs_refresh=false

if $needs_refresh; then
  TOKEN=$(get_oauth_token)
  if [ -n "$TOKEN" ]; then
    VER=$(claude --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    VER=${VER:-2.1.69}
    RESP=$(curl -sf --max-time 5 \
      -H "Authorization: Bearer $TOKEN" \
      -H "anthropic-beta: oauth-2025-04-20" \
      -H "User-Agent: claude-code/$VER" \
      "https://api.anthropic.com/api/oauth/usage" 2>/dev/null)
    if [ -n "$RESP" ] && echo "$RESP" | jq -e 'has("error") | not' >/dev/null 2>&1; then
      echo "$RESP" > "$CACHE_FILE"; rm -f "$NEG_CACHE"
    else
      touch "$NEG_CACHE"
    fi
  fi
fi

# ── Parts ─────────────────────────────────────────────────────────────────────
MODEL_PART="[$MODEL${EFFORT:+ · $EFFORT}]"

# Directory name and git branch, or the short commit on a detached HEAD.
DIR_PART=""
if [ -n "$CWD" ]; then
  BRANCH=$(git -C "$CWD" branch --show-current 2>/dev/null)
  [ -z "$BRANCH" ] && BRANCH=$(git -C "$CWD" rev-parse --short HEAD 2>/dev/null)
  DIR_PART=" | ${CWD##*/}${BRANCH:+ ($BRANCH)}"
fi

COST_PART=" | \$$(to_usd "$SESSION_CENTS") session"

SPEND_PART=""
if [ -f "$CACHE_FILE" ] && jq -e '.extra_usage.is_enabled' "$CACHE_FILE" >/dev/null 2>&1; then
  read -r USED LIMIT USED_PCT < <(jq -r \
    '.extra_usage | "\(.used_credits // 0) \(.monthly_limit // 0) \(.utilization // 0 | round)"' "$CACHE_FILE")
  SPEND_PART=" | $(pct_color "$USED_PCT")\$$(to_usd "$USED")/\$$(to_usd "$LIMIT")${RESET}"
fi

# TOKEN_PART=" | ⬆️  ${GREEN}${INPUT_TOKEN}${RESET} | ⬇️  ${YELLOW}${OUTPUT_TOKEN}${RESET}"
NAME_PART=${SESSION_NAME:+" | $SESSION_NAME"}

# ── Output ────────────────────────────────────────────────────────────────────
# The session name goes last, so a narrow terminal cuts it before the numbers.
# It is free text, so print it with %s to keep backslashes literal.
CTX_PART=" | $(pct_color "$PCT")${PCT}%${RESET} ctx"
printf '%s\n' "${CYAN}${MODEL_PART}${RESET}${DIR_PART}${CTX_PART}${COST_PART}${SPEND_PART}${TOKEN_PART}${NAME_PART}"
