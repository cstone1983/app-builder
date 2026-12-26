#!/usr/bin/env bash
# Fetches one commit of a private repo with a read-only deploy key.
#   DEPLOY_KEY=<private key> fetch-private.sh <owner/repo> <branch or commit> <new dir>
# The key is piped to an ssh-agent that ends with this script; it is never written to a file. Nothing
# about the source is printed (git would otherwise show the commit's title).
set -euo pipefail
repo=$1 ref=$2 dir=$3
[ -n "${DEPLOY_KEY:-}" ] || { echo "the deploy key secret for $repo is missing"; exit 1; }
[[ "$ref" =~ ^[A-Za-z0-9._/][A-Za-z0-9._/-]*$ ]] || { echo "ref has unexpected characters"; exit 1; }

eval "$(ssh-agent -s)" >/dev/null
trap 'ssh-agent -k >/dev/null 2>&1 || true' EXIT
printf '%s\n' "$DEPLOY_KEY" | ssh-add -q - 2>/dev/null || { echo "the deploy key for $repo can't be read"; exit 1; }
unset DEPLOY_KEY

# GitHub's published host key (https://api.github.com/meta), so the fetch can't be answered by anyone else.
hosts=$(mktemp)
echo "github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl" > "$hosts"
export GIT_SSH_COMMAND="ssh -F /dev/null -o BatchMode=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$hosts"

git init -q "$dir"
git -C "$dir" fetch -q --depth 1 --no-tags "git@github.com:$repo.git" "$ref"
git -C "$dir" checkout -q --detach FETCH_HEAD
rm -f "$hosts"
echo "fetched $repo at $(git -C "$dir" rev-parse HEAD)"
