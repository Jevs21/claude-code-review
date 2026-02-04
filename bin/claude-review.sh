#!/usr/bin/env bash
set -euo pipefail

# Defaults
model="opus"
system_prompt=""

show_help() {
    cat <<EOF
Usage: claude-review.sh -s PROMPT [OPTIONS]

Run a single Claude review on stdin input.

Options:
    -s, --system PROMPT    System prompt (required)
    -m, --model MODEL      Model: haiku, sonnet, opus (default: opus)
    -h, --help             Show this help

Examples:
    # Basic usage
    gh-pr-diff.sh <URL> | claude-review.sh -s "You are a security expert..."

    # With model selection
    gh-pr-diff.sh <URL> | claude-review.sh -m sonnet -s "Review this code..."

    # From file
    claude-review.sh -s "..." < diff.txt
EOF
}

# Parse args
while [[ $# -gt 0 ]]; do
    case "$1" in
        -s|--system)
            system_prompt="$2"
            shift 2
            ;;
        -m|--model)
            model="$2"
            shift 2
            ;;
        -h|--help)
            show_help
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
    esac
done

# Require system prompt
if [[ -z "$system_prompt" ]]; then
    echo "Error: -s/--system is required" >&2
    echo "Run 'claude-review.sh --help' for usage" >&2
    exit 1
fi

# Read stdin
input=$(cat)

# Check for empty input
if [[ -z "$input" ]]; then
    echo "Error: No input provided on stdin" >&2
    exit 1
fi

# Run Claude
echo "$input" | claude -p \
    --no-session-persistence \
    --dangerously-skip-permissions \
    --system-prompt "$system_prompt" \
    --model "$model"
