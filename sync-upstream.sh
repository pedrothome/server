#!/usr/bin/env bash
# Sync this fork with upstream while keeping local changes on `mine`.
#
# Model: `master` is a pristine mirror of upstream/master (never commit to it);
# `mine` is the deployment branch and receives upstream via merge (not rebase),
# so history is preserved and each conflict is resolved only once.
set -euo pipefail
cd "$(dirname "$0")"

if [[ -n "$(git status --porcelain)" ]]; then
    echo "ERROR: working tree not clean; commit or stash first." >&2
    exit 1
fi

branch=$(git branch --show-current)

echo "==> Fetching upstream..."
git fetch upstream

behind=$(git rev-list --count master..upstream/master)
if [[ "$behind" -eq 0 ]]; then
    echo "==> master already up to date with upstream."
else
    echo "==> Fast-forwarding master ($behind new commits)..."
    git checkout master
    git merge --ff-only upstream/master
    git push origin master
fi

echo "==> Merging master into mine..."
git checkout mine
if ! git merge master --no-edit; then
    cat >&2 <<'EOF'
!! Merge conflict. Resolve it, then:
     git add <files> && git commit
     docker compose config -q   # validate before deploying
     git push origin mine
EOF
    exit 1
fi

echo "==> Validating compose config..."
docker compose config -q
echo "==> Pushing mine..."
git push origin mine

git checkout "$branch" 2>/dev/null || true
echo "==> Done. Review changes and apply with: docker compose up -d"
