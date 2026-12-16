#!/bin/bash
input=$(cat)

MODEL=$(echo "$input" | jq -r '.model.display_name')
INPUT_TOKEN=$(echo "$input" | jq -r '.context_window.total_input_tokens // 0')
OUTPUT_TOKEN=$(echo "$input" | jq -r '.context_window.total_output_tokens // 0')
PCT=$(echo "$input" | jq -r '.context_window.used_percentage // 0' | cut -d. -f1)
SESSION_ID=$(echo "$input" | jq -r '.session_id')
PCT=${PCT:-0}
[ "$PCT" -lt 0 ] && PCT=0
[ "$PCT" -gt 100 ] && PCT=100

GREEN='\033[32m'; YELLOW='\033[33m'; RED='\033[31m'; CYAN='\033[36m'; RESET='\033[0m'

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

# ── Fetch extra usage (cached 5 min) ──────────────────────────────────────────
CACHE_DIR="$HOME/.claude/cache"
CACHE_FILE="$CACHE_DIR/statusline-usage-cache.json"
NEG_CACHE="$CACHE_DIR/statusline-usage-neg-cache"
mkdir -p "$CACHE_DIR"

SPENT="?"; LIMIT="?"; EXTRA_PCT=0; EXTRA_ENABLED=false
now=$(date +%s)

needs_refresh=true
if [ -f "$CACHE_FILE" ]; then
  age=$(( now - $(stat -f %m "$CACHE_FILE" 2>/dev/null || stat -c %Y "$CACHE_FILE") ))
  [ "$age" -lt 300 ] && needs_refresh=false
fi
if $needs_refresh && [ -f "$NEG_CACHE" ]; then
  neg_age=$(( now - $(stat -f %m "$NEG_CACHE" 2>/dev/null || stat -c %Y "$NEG_CACHE") ))
  [ "$neg_age" -lt 600 ] && needs_refresh=false
fi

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

USAGE_DATA=""
[ -f "$CACHE_FILE" ] && USAGE_DATA=$(cat "$CACHE_FILE")

if [ -n "$USAGE_DATA" ]; then
  EXTRA_ENABLED=$(echo "$USAGE_DATA" | jq -r '.extra_usage.is_enabled // false')
  if [ "$EXTRA_ENABLED" = "true" ]; then
    SPENT=$(echo "$USAGE_DATA" | jq -r '.extra_usage.used_credits // 0' | awk '{printf "%.2f", $1/100}')
    LIMIT=$(echo "$USAGE_DATA" | jq -r '.extra_usage.monthly_limit // 0' | awk '{printf "%.2f", $1/100}')
    EXTRA_PCT=$(echo "$USAGE_DATA" | jq -r '.extra_usage.utilization // 0' | awk '{printf "%.0f", $1}')
  fi
fi

# ── Context bar ───────────────────────────────────────────────────────────────
if   [ "$PCT" -ge 90 ]; then BAR_COLOR="$RED"
elif [ "$PCT" -ge 70 ]; then BAR_COLOR="$YELLOW"
else BAR_COLOR="$GREEN"; fi

FILLED=$((PCT / 10)); EMPTY=$((10 - FILLED))
CTX_BAR=$(printf "%${FILLED}s" | tr ' ' '█')$(printf "%${EMPTY}s" | tr ' ' '░')

# ── Spend bar (matches context bar style) ─────────────────────────────────────
if [ "$EXTRA_ENABLED" = "true" ]; then
  [ "$EXTRA_PCT" -gt 100 ] && EXTRA_PCT=100
  if   [ "$EXTRA_PCT" -ge 90 ]; then SPEND_COLOR="$RED"
  elif [ "$EXTRA_PCT" -ge 70 ]; then SPEND_COLOR="$YELLOW"
  else SPEND_COLOR="$GREEN"; fi
  SFILLED=$((EXTRA_PCT / 10)); SEMPTY=$((10 - SFILLED))
  SPEND_BAR=$(printf "%${SFILLED}s" | tr ' ' '█')$(printf "%${SEMPTY}s" | tr ' ' '░')
  SPEND_PART=" | ${SPEND_COLOR}${SPEND_BAR}${RESET} ${CYAN}\$${SPENT}/\$${LIMIT}${RESET}"
else
  SPEND_PART=""
fi

# ── Output ────────────────────────────────────────────────────────────────────
echo -e "${CYAN}[$MODEL]${RESET} | ⬆️  ${GREEN}${INPUT_TOKEN}${RESET} | ⬇️  ${YELLOW}${OUTPUT_TOKEN}${RESET}"
echo -e "${BAR_COLOR}${CTX_BAR}${RESET} ${PCT}% ctx${SPEND_PART}"
