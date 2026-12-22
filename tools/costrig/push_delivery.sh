# push_delivery.sh <folder of the packs> "<message>" [branch]: the folder, as it stands, becomes the next commit of the delivery branch.
# Never forced, and it stops when anything is missing (an empty commit name in "git push origin :branch" asks for the branch to be DELETED).
set -eu
B=${3:-delivery-2026-12-22}; R=$(git -C "$(dirname "$0")" rev-parse --show-toplevel); cd "$R"
git fetch -q origin "+refs/heads/$B:refs/remotes/origin/$B"; P=$(git rev-parse --verify "refs/remotes/origin/$B^{commit}")
export GIT_INDEX_FILE=$(mktemp -u); for f in "$1"/*; do h=$(git hash-object -w "$f"); git update-index --add --cacheinfo "100644,$h,$(basename "$f")"; done
T=$(git write-tree); rm -f "$GIT_INDEX_FILE"; unset GIT_INDEX_FILE; [ "$(git ls-tree --name-only "$T" | wc -l)" -ge "$(git ls-tree --name-only "$P" | wc -l)" ] || { echo "fewer files than before: stopped"; exit 1; }
C=$(git commit-tree "$T" -p "$P" -m "$2"); [ -n "$C" ]; git push -q origin "$C:refs/heads/$B"; git ls-remote origin "$B"
