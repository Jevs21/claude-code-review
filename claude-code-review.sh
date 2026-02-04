#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$SCRIPT_DIR/bin"
REVIEWERS_DIR="$SCRIPT_DIR/reviewers"

# Defaults
do_summary=false
pr_url=""

show_help() {
    cat <<EOF
Usage: claude-code-review.sh [OPTIONS] <PR_URL>

Run parallel code reviews from three perspectives.

Options:
    --summary    Consolidate all reviews into a final summary
    -h, --help   Show this help

Examples:
    claude-code-review.sh https://github.com/owner/repo/pull/123
    claude-code-review.sh --summary https://github.com/owner/repo/pull/123
EOF
}

# Parse args
while [[ $# -gt 0 ]]; do
    case "$1" in
        --summary)
            do_summary=true
            shift
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        -*)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
        *)
            pr_url="$1"
            shift
            ;;
    esac
done

if [[ -z "$pr_url" ]]; then
    echo "Error: PR URL required" >&2
    echo "Run 'claude-code-review.sh --help' for usage" >&2
    exit 1
fi

# Fetch diff once
diff=$("$BIN_DIR/gh-pr-diff.sh" "$pr_url")

if [[ -z "$diff" ]]; then
    echo "Error: No diff returned for $pr_url" >&2
    exit 1
fi

# Create temp files for output
tmp_blossom=$(mktemp)
tmp_bubbles=$(mktemp)
tmp_buttercup=$(mktemp)
tmp_summary=""

cleanup() {
    rm -f "$tmp_blossom" "$tmp_bubbles" "$tmp_buttercup" "$tmp_summary"
}
trap cleanup EXIT

# Progress display helpers
spinner_chars='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
spinner_idx=0

status_blossom="pending"
status_bubbles="pending"
status_buttercup="pending"

show_progress() {
    local spin_char="${spinner_chars:$spinner_idx:1}"
    spinner_idx=$(( (spinner_idx + 1) % ${#spinner_chars} ))

    local blossom_icon="⏳"
    local bubbles_icon="⏳"
    local buttercup_icon="⏳"

    [[ "$status_blossom" == "done" ]] && blossom_icon="✓"
    [[ "$status_bubbles" == "done" ]] && bubbles_icon="✓"
    [[ "$status_buttercup" == "done" ]] && buttercup_icon="✓"

    printf "\r%s  Blossom %s  Bubbles %s  Buttercup %s  " "$spin_char" "$blossom_icon" "$bubbles_icon" "$buttercup_icon"
}

# Run all three reviews in parallel
echo "$diff" | "$REVIEWERS_DIR/blossom.sh" > "$tmp_blossom" 2>&1 &
pid_blossom=$!

echo "$diff" | "$REVIEWERS_DIR/bubbles.sh" > "$tmp_bubbles" 2>&1 &
pid_bubbles=$!

echo "$diff" | "$REVIEWERS_DIR/buttercup.sh" > "$tmp_buttercup" 2>&1 &
pid_buttercup=$!

# Wait with progress display
while true; do
    # Check each process
    if [[ "$status_blossom" == "pending" ]] && ! kill -0 "$pid_blossom" 2>/dev/null; then
        status_blossom="done"
    fi
    if [[ "$status_bubbles" == "pending" ]] && ! kill -0 "$pid_bubbles" 2>/dev/null; then
        status_bubbles="done"
    fi
    if [[ "$status_buttercup" == "pending" ]] && ! kill -0 "$pid_buttercup" 2>/dev/null; then
        status_buttercup="done"
    fi

    show_progress

    # Exit when all done
    if [[ "$status_blossom" == "done" && "$status_bubbles" == "done" && "$status_buttercup" == "done" ]]; then
        break
    fi

    sleep 0.1
done

# Clear progress line
printf "\r%-60s\r" ""

# Output results
echo "═══════════════════════════════════════════════════════════════════════════════"
echo "BLOSSOM (Architecture & Organization)"
echo "═══════════════════════════════════════════════════════════════════════════════"
cat "$tmp_blossom"
echo ""

echo "═══════════════════════════════════════════════════════════════════════════════"
echo "BUBBLES (Developer Experience & Edge Cases)"
echo "═══════════════════════════════════════════════════════════════════════════════"
cat "$tmp_bubbles"
echo ""

echo "═══════════════════════════════════════════════════════════════════════════════"
echo "BUTTERCUP (Security & Performance)"
echo "═══════════════════════════════════════════════════════════════════════════════"
cat "$tmp_buttercup"

# Generate summary if requested
if [[ "$do_summary" == true ]]; then
    echo ""
    echo "═══════════════════════════════════════════════════════════════════════════════"
    echo "CONSOLIDATED SUMMARY"
    echo "═══════════════════════════════════════════════════════════════════════════════"

    summary_prompt='You are synthesizing three code reviews into a final consolidated summary.

Your task:
1. Identify points of AGREEMENT - issues flagged by multiple reviewers carry more weight
2. Note any DISAGREEMENTS or different perspectives between reviewers
3. Produce a FINAL PRIORITIZED LIST of all unique issues, ordered by importance

Format:
## Consensus Issues (Multiple Reviewers Agreed)
- List issues mentioned by 2+ reviewers, noting who agreed

## Additional Issues
- List issues mentioned by only one reviewer

## Final Priority List
1. [Critical] ...
2. [High] ...
3. [Medium] ...
4. [Low] ...

If reviewers found no issues, state that clearly. Be concise.'

    combined_reviews="=== BLOSSOM (Architecture & Organization) ===
$(cat "$tmp_blossom")

=== BUBBLES (Developer Experience & Edge Cases) ===
$(cat "$tmp_bubbles")

=== BUTTERCUP (Security & Performance) ===
$(cat "$tmp_buttercup")"

    # Run summary with spinner
    tmp_summary=$(mktemp)
    echo "$combined_reviews" | "$BIN_DIR/claude-review.sh" -s "$summary_prompt" > "$tmp_summary" 2>&1 &
    pid_summary=$!

    while kill -0 "$pid_summary" 2>/dev/null; do
        spin_char="${spinner_chars:$spinner_idx:1}"
        spinner_idx=$(( (spinner_idx + 1) % ${#spinner_chars} ))
        printf "\r%s  Generating summary...  " "$spin_char"
        sleep 0.1
    done
    printf "\r%-40s\r" ""

    wait "$pid_summary"
    cat "$tmp_summary"
fi
