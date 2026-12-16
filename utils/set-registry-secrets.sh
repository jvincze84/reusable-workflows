#!/usr/bin/env bash
# Set the REGISTRY_USERNAME / REGISTRY_PASSWORD secrets on every repo in project-list.txt.
# Empty lines and lines starting with # are skipped.
#
# Usage:
#   ./set-registry-secrets.sh        # asks for the password (hidden input)
#   ./set-registry-secrets.sh -n     # dry run: only list the repos
#
# Environment:
#   REGISTRY_USERNAME   default: jvincze84
#   REGISTRY_PASSWORD   if set, there is no password prompt
set -euo pipefail

list="$(dirname "$0")/project-list.txt"
username="${REGISTRY_USERNAME:-jvincze84}"
password="${REGISTRY_PASSWORD:-}"
dry_run=0

die() { echo "Error: $*" >&2; exit 1; }

case "${1:-}" in
  "") ;;
  -n|--dry-run) dry_run=1 ;;
  -h|--help) sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) die "unknown argument: $1 (see --help)" ;;
esac

[[ -r "$list" ]] || die "cannot read $list"

repos=()
while read -r repo || [[ -n "$repo" ]]; do
  repo="${repo%$'\r'}"
  [[ -z "$repo" || "$repo" == \#* ]] && continue
  repos+=("$repo")
done < "$list"
(( ${#repos[@]} )) || die "no repos in $list"

if (( dry_run )); then
  echo "Would set REGISTRY_USERNAME ($username) and REGISTRY_PASSWORD on:"
  printf '  %s\n' "${repos[@]}"
  exit 0
fi

command -v gh >/dev/null || die "gh is not installed"

if [[ -z "$password" ]]; then
  read -rsp "Registry password for $username: " password || die "no password given"
  echo
fi
[[ -n "$password" ]] || die "empty password"

failed=()
for repo in "${repos[@]}"; do
  echo "== $repo"
  if ! printf '%s' "$username" | gh secret set REGISTRY_USERNAME --repo "$repo" ||
     ! printf '%s' "$password" | gh secret set REGISTRY_PASSWORD --repo "$repo"; then
    failed+=("$repo")
  fi
done

echo
echo "Done: $(( ${#repos[@]} - ${#failed[@]} ))/${#repos[@]} repos updated"
if (( ${#failed[@]} )); then
  printf 'Failed: %s\n' "${failed[@]}" >&2
  exit 1
fi
