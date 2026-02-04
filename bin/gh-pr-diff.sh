#!/usr/bin/env bash
#
# gh-pr-diff.sh - Fetch GitHub PR diffs using GitHub CLI
#
# Usage:
#   gh-pr-diff.sh <PR_URL>
#   gh-pr-diff.sh -r owner/repo <PR_NUMBER>

set -euo pipefail

show_help() {
    cat << 'EOF'
gh-pr-diff.sh - Fetch GitHub PR diffs using GitHub CLI

USAGE:
    gh-pr-diff.sh <PR_URL>
    gh-pr-diff.sh -r <owner/repo> <PR_NUMBER>

OPTIONS:
    -r, --repo <owner/repo>    Repository (required with PR number)
    -h, --help                 Show this help message

EXAMPLES:
    gh-pr-diff.sh https://github.com/owner/repo/pull/123
    gh-pr-diff.sh -r owner/repo 123
EOF
}

error() {
    echo "Error: $1" >&2
    exit 1
}

# Parse PR URL: extracts owner/repo and PR number
parse_pr_url() {
    local url="$1"
    if [[ "$url" =~ ([^/]+)/([^/]+)/pull/([0-9]+) ]]; then
        REPO="${BASH_REMATCH[1]}/${BASH_REMATCH[2]}"
        PR_NUMBER="${BASH_REMATCH[3]}"
        return 0
    fi
    return 1
}

main() {
    local repo=""

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -h|--help) show_help; exit 0 ;;
            -r|--repo) repo="$2"; shift 2 ;;
            -*) error "Unknown option: $1" ;;
            *) break ;;
        esac
    done

    [[ $# -eq 0 ]] && error "Missing PR URL or number. Use -h for help."

    local pr_input="$1"

    if parse_pr_url "$pr_input"; then
        repo="$REPO"
    elif [[ "$pr_input" =~ ^[0-9]+$ ]]; then
        [[ -z "$repo" ]] && error "Use -r owner/repo with PR number"
        PR_NUMBER="$pr_input"
    else
        error "Ensure your PR URL is correct, and you have access."
    fi

    gh pr diff "$PR_NUMBER" --repo "$repo" || \
        error "Ensure your PR URL is correct, and you have access."
}

main "$@"
