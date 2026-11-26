#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "$0")/.." && pwd)"
install_root="$(mktemp -d /tmp/muzzle_install_regression.XXXXXX)"
symlink_root="$(mktemp -d /tmp/muzzle_install_symlink.XXXXXX)"
broken_source="$(mktemp -d /tmp/muzzle_install_source.XXXXXX)"

cleanup() {
	rm -rf "$install_root" "$symlink_root" "$broken_source"
}
trap cleanup EXIT

preview="$(bash "$repo_root/scripts/install.sh" --prefix "$install_root" --dry-run)"
[[ "$preview" == *"lib/muzzle/1.1.3"* ]] || { echo "Expected install dry-run to show the versioned destination." >&2; exit 1; }

bash "$repo_root/scripts/install.sh" --prefix "$install_root" >/dev/null
[[ -L "$install_root/bin/muzzle" && -f "$install_root/lib/muzzle/1.1.3/muzzle.kujo" ]] || { echo "Expected versioned files and launcher symlink." >&2; exit 1; }

version_output="$(KUJO_BIN="${KUJO_BIN:-kujo}" "$install_root/bin/muzzle" --version)"
[[ "$version_output" == *"Muzzle v1.1.3"* ]] || { echo "Expected installed launcher to resolve its versioned runtime." >&2; exit 1; }

# Installed failures must include the streaming scanner, not just launch help.
mkdir "$install_root/project"
(
	cd "$install_root/project"
	"$install_root/bin/muzzle" init >/dev/null
	printf 'echo "TOKEN=private-value"; exit 4\n' > .muzzle/workflows/fail.sh
	set +e
	failure_output="$("$install_root/bin/muzzle" run fail --json)"
	failure_code=$?
	set -e
	[[ "$failure_code" -eq 4 && "$failure_output" == *'[REDACTED'* && "$failure_output" != *'private-value'* ]] || exit 1
)

set +e
bash "$repo_root/scripts/install.sh" --prefix "$install_root" >/dev/null 2>&1
repeat_code=$?
set -e
[[ "$repeat_code" -eq 3 ]] || { echo "Expected installer to refuse replacement without --force." >&2; exit 1; }

mkdir -p "$symlink_root/prefix/lib/muzzle" "$symlink_root/outside"
ln -s "$symlink_root/outside" "$symlink_root/prefix/lib/muzzle/1.1.3"
set +e
bash "$repo_root/scripts/install.sh" --prefix "$symlink_root/prefix" --force >/dev/null 2>&1
symlink_code=$?
set -e
[[ "$symlink_code" -eq 3 ]] || { echo "Expected installer to reject a symlinked version root." >&2; exit 1; }
[[ -z "$(find "$symlink_root/outside" -mindepth 1 -print -quit)" ]] || { echo "Expected symlink rejection before external writes." >&2; exit 1; }

mkdir -p "$symlink_root/parent-prefix"
ln -s "$symlink_root/outside" "$symlink_root/parent-prefix/lib"
set +e
bash "$repo_root/scripts/install.sh" --prefix "$symlink_root/parent-prefix" --force >/dev/null 2>&1
parent_code=$?
set -e
[[ "$parent_code" -eq 3 && -z "$(find "$symlink_root/outside" -mindepth 1 -print -quit)" ]] || {
	echo "Expected installer to refuse symlinked library parents before writing." >&2
	exit 1
}

cp -R "$repo_root/muzzle" "$repo_root/muzzle.kujo" "$repo_root/src" "$repo_root/schemas" "$repo_root/scripts" "$broken_source/"
rm "$broken_source/src/redact_log.awk"
printf 'custom settings\n' > "$install_root/lib/muzzle/1.1.3/custom.txt"
previous_link="$(readlink "$install_root/bin/muzzle")"
previous_entry="$(cksum < "$install_root/lib/muzzle/1.1.3/muzzle")"
set +e
bash "$broken_source/scripts/install.sh" --prefix "$install_root" --force >/dev/null 2>&1
broken_code=$?
set -e
[[ "$broken_code" -ne 0 && "$(readlink "$install_root/bin/muzzle")" == "$previous_link" ]] || exit 1
[[ "$(cksum < "$install_root/lib/muzzle/1.1.3/muzzle")" == "$previous_entry" ]] || exit 1
[[ -f "$install_root/lib/muzzle/1.1.3/src/redact_log.awk" ]] || exit 1
[[ -z "$(find "$install_root/lib/muzzle" -maxdepth 1 -name '.install*' -print -quit)" ]] || exit 1
bash "$repo_root/scripts/install.sh" --prefix "$install_root" --force >/dev/null
[[ "$(cat "$install_root/lib/muzzle/1.1.3/custom.txt")" == "custom settings" ]] || exit 1

echo "Muzzle install regression checks passed."
