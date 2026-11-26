#!/usr/bin/env bash
set -euo pipefail

VERSION="1.1.3"
PREFIX="${PREFIX:-/usr/local}"
DRY_RUN=0
FORCE=0

usage() {
	cat <<'EOF'
Usage: scripts/install.sh [--prefix <path>] [--dry-run] [--force]

Installs Muzzle into <prefix>/lib/muzzle/1.1.3 and creates
<prefix>/bin/muzzle. The default prefix is /usr/local.
EOF
}

while [[ $# -gt 0 ]]; do
	case "$1" in
		--prefix)
			[[ $# -ge 2 ]] || { echo "Error: --prefix requires a path." >&2; exit 2; }
			PREFIX="$2"
			shift 2
			;;
		--dry-run) DRY_RUN=1; shift ;;
		--force) FORCE=1; shift ;;
		-h|--help) usage; exit 0 ;;
		*) echo "Error: unknown option '$1'." >&2; usage >&2; exit 2 ;;
	esac
done

case "$PREFIX" in
	/*) ;;
	*) echo "Error: --prefix must be an absolute path." >&2; exit 2 ;;
esac

SOURCE_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
INSTALL_BASE="${PREFIX%/}/lib/muzzle"
INSTALL_ROOT="${INSTALL_BASE}/${VERSION}"
BIN_DIR="${PREFIX%/}/bin"
LINK_PATH="${BIN_DIR}/muzzle"

for managed_path in "${PREFIX%/}/lib" "$INSTALL_BASE" "$INSTALL_ROOT" "$INSTALL_ROOT/src" "$INSTALL_ROOT/schemas" "$BIN_DIR"; do
	if [[ -L "$managed_path" ]]; then
		echo "Error: refusing symlinked installation path: ${managed_path}" >&2
		exit 3
	fi
	if [[ -e "$managed_path" && ! -d "$managed_path" ]]; then
		echo "Error: installation path is not a directory: ${managed_path}" >&2
		exit 3
	fi
done
if [[ -d "$LINK_PATH" ]]; then
	echo "Error: launcher path is a directory: ${LINK_PATH}" >&2
	exit 3
fi
if [[ "$FORCE" -ne 1 ]]; then
	for destination in "$LINK_PATH" "$INSTALL_ROOT"; do
		if [[ -e "$destination" || -L "$destination" ]]; then
			echo "Error: ${destination} already exists; use --force to replace it." >&2
			exit 3
		fi
	done
fi
if [[ "$DRY_RUN" -eq 1 ]]; then
	printf 'Would stage Muzzle %s at %q and publish launcher %q\n' "$VERSION" "$INSTALL_ROOT" "$LINK_PATH"
	exit 0
fi

mkdir -p "$INSTALL_BASE" "$BIN_DIR"
lock_dir="${INSTALL_BASE}/.install.lock"
if ! mkdir "$lock_dir"; then
	echo "Error: cannot acquire Muzzle installation lock at ${lock_dir}." >&2
	exit 3
fi

stage=""
link_stage=""
published_version=0
complete=0
cleanup_installation() {
	local status=$?
	if [[ "$complete" -eq 0 && -n "$stage" ]]; then
		# If publication stopped midway, leave the previous directory and
		# launcher usable. Retain the backup when rollback itself fails.
		if [[ "$published_version" -eq 1 ]]; then
			if ! mv "$INSTALL_ROOT" "$stage/failed-release"; then
				echo "Error: could not roll back Muzzle installation. Staging area: ${stage}" >&2
				rmdir "$lock_dir" || true
				return 1
			fi
		fi
		if [[ -d "$stage/previous" ]] && ! mv "$stage/previous" "$INSTALL_ROOT"; then
			echo "Error: could not restore former Muzzle installation from ${stage}/previous." >&2
			rmdir "$lock_dir" || true
			return 1
		fi
	fi
	if [[ -n "$stage" ]]; then rm -rf -- "$stage"; fi
	if [[ -n "$link_stage" ]]; then rm -rf -- "$link_stage"; fi
	rmdir "$lock_dir"
	return "$status"
}
trap cleanup_installation EXIT
trap 'exit 130' HUP INT TERM

# Staging and the library destination share a filesystem, as do the launcher
# staging directory and the launcher. The existing launcher is replaced last.
stage="$(mktemp -d "${INSTALL_BASE}/.install.XXXXXXXX")"
link_stage="$(mktemp -d "${BIN_DIR}/.muzzle-link.XXXXXXXX")"
staged_version="$stage/release"
mkdir "$staged_version"
if [[ -d "$INSTALL_ROOT" ]]; then
	if [[ "$FORCE" -ne 1 ]]; then
		echo "Error: ${INSTALL_ROOT} already exists." >&2
		exit 3
	fi
	# Preserve custom extras already present on a force reinstall without
	# following private symlinks within the version directory.
	cp -pPR "$INSTALL_ROOT/." "$staged_version/"
fi
mkdir -p "$staged_version/src" "$staged_version/schemas"

install_managed_file() {
	local mode="$1" source="$2" destination="$3"
	if [[ -d "$destination" && ! -L "$destination" ]]; then
		echo "Error: managed file path is a directory: ${destination##*/}" >&2
		return 3
	fi
	rm -f -- "$destination"
	install -m "$mode" "$source" "$destination"
}

install_managed_file 0755 "$SOURCE_ROOT/muzzle" "$staged_version/muzzle"
install_managed_file 0644 "$SOURCE_ROOT/muzzle.kujo" "$staged_version/muzzle.kujo"
for source_file in "$SOURCE_ROOT"/src/*.kujo; do
	install_managed_file 0644 "$source_file" "$staged_version/src/${source_file##*/}"
done
install_managed_file 0755 "$SOURCE_ROOT/src/muzzle_exec.sh" "$staged_version/src/muzzle_exec.sh"
install_managed_file 0644 "$SOURCE_ROOT/src/redact_log.awk" "$staged_version/src/redact_log.awk"
for schema_file in "$SOURCE_ROOT"/schemas/*.json; do
	install_managed_file 0644 "$schema_file" "$staged_version/schemas/${schema_file##*/}"
done
ln -s "$INSTALL_ROOT/muzzle" "$link_stage/muzzle"

if [[ -d "$INSTALL_ROOT" ]]; then mv "$INSTALL_ROOT" "$stage/previous"; fi
mv "$staged_version" "$INSTALL_ROOT"
published_version=1
if [[ "$FORCE" -eq 1 ]]; then
	mv -f "$link_stage/muzzle" "$LINK_PATH"
else
	if [[ -e "$LINK_PATH" || -L "$LINK_PATH" ]]; then
		echo "Error: launcher appeared during installation: ${LINK_PATH}" >&2
		exit 3
	fi
	ln -s "$INSTALL_ROOT/muzzle" "$LINK_PATH"
fi
complete=1

echo "Installed Muzzle ${VERSION} at ${INSTALL_ROOT}"
echo "Launcher: ${LINK_PATH}"
