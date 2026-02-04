# Claude Code Review

Parallel AI code reviews for GitHub PRs using three reviewers with different perspectives.

## Reviewers

| Name | Focus |
|------|-------|
| Blossom | Architecture & organization |
| Bubbles | Developer experience & edge cases |
| Buttercup | Security & performance |

All reviewers focus on low-lift, high-value fixes only.

## Requirements

- [Claude CLI](https://claude.ai/code) installed and authenticated
- [GitHub CLI](https://cli.github.com/) (`gh`) installed and authenticated

## Usage

```bash
# Review a GitHub PR
./claude-code-review.sh https://github.com/owner/repo/pull/123

# Review local staged/uncommitted changes
./claude-code-review.sh --local

# Review last commit
./claude-code-review.sh --local HEAD~1

# Review branch diff against main
./claude-code-review.sh --local main..HEAD

# With consolidated summary
./claude-code-review.sh --summary https://github.com/owner/repo/pull/123
./claude-code-review.sh --local --summary
```

## Setup Alias

Add to your `~/.zshrc` or `~/.bashrc`:

```bash
alias review='/path/to/claude-code-review/claude-code-review.sh'
```

Then use:

```bash
review https://github.com/owner/repo/pull/123
review --summary https://github.com/owner/repo/pull/123
```
