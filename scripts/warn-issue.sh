#!/usr/bin/env bash
# Usage: warn-issue.sh "<title>" <body-file>
# Creates one open issue per title, or comments on it if it already exists.
set -euo pipefail
title=$1; body=$2
num=$(gh issue list --state open --search "in:title \"$title\"" --json number,title -q ".[] | select(.title==\"$title\") | .number" | head -n1)
if [ -n "$num" ]; then gh issue comment "$num" --body-file "$body"; else gh issue create --title "$title" --body-file "$body"; fi
