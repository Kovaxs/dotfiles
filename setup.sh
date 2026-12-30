#!/bin/sh
set -eu

DOTFILES_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
DRY_RUN=0
ACTION="link"

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS] [PACKAGES...]

Symlink dotfiles from common/ plus the current OS package (macos/ or linux/)
into \$HOME. Existing real files are backed up before linking.

Options:
  -n, --dry-run   Show what would change without modifying \$HOME
  --unlink        Remove symlinks in \$HOME that point into this repo
  -h, --help      Show this help message
EOF
}

arg_count=$#
i=0
while [ "$i" -lt "$arg_count" ]; do
    arg="$1"
    shift
    i=$((i + 1))
    case "$arg" in
        -n|--dry-run) DRY_RUN=1 ;;
        --unlink)     ACTION="unlink" ;;
        -h|--help)    usage; exit 0 ;;
        --)
            while [ "$i" -lt "$arg_count" ]; do
                arg="$1"
                shift
                i=$((i + 1))
                set -- "$@" "$arg"
            done
            ;;
        -*)
            printf 'Unknown option: %s\n' "$arg" >&2
            usage >&2
            exit 1
            ;;
        *)
            set -- "$@" "$arg"
            ;;
    esac
done

if [ $# -eq 0 ]; then
    case "$(uname -s)" in
        Darwin) set -- common macos ;;
        Linux)  set -- common linux ;;
        *)      printf 'Unsupported OS: %s\n' "$(uname -s)" >&2; exit 1 ;;
    esac
fi

run() {
    if [ "$DRY_RUN" -eq 1 ]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

link_file() {
    _src="$1"
    _dst="$2"
    _rel="$3"

    if [ -L "$_dst" ]; then
        _target="$(readlink "$_dst")"
        if [ "$_target" = "$_src" ]; then
            printf 'ok      ~/%s\n' "$_rel"
            return
        fi
        printf 'relink  ~/%s (was -> %s)\n' "$_rel" "$_target"
        run ln -sfn "$_src" "$_dst"
        return
    fi

    if [ -e "$_dst" ]; then
        _stamp="$(date +%Y%m%d%H%M%S)"
        _backup="${_dst}.bak.${_stamp}"
        printf 'backup  ~/%s -> ~/%s.bak.%s\n' "$_rel" "$_rel" "$_stamp"
        run mv "$_dst" "$_backup"
    fi

    _parent="$(dirname "$_dst")"
    [ -d "$_parent" ] || run mkdir -p "$_parent"

    printf 'link    ~/%s -> %s\n' "$_rel" "$_src"
    run ln -s "$_src" "$_dst"
}

unlink_file() {
    _src="$1"
    _dst="$2"
    _rel="$3"

    if [ -L "$_dst" ] && [ "$(readlink "$_dst")" = "$_src" ]; then
        printf 'unlink  ~/%s\n' "$_rel"
        run rm "$_dst"
    fi
}

for pkg in "$@"; do
    pkg_dir="$DOTFILES_DIR/$pkg"
    if [ ! -d "$pkg_dir" ]; then
        printf 'Package directory not found: %s\n' "$pkg_dir" >&2
        exit 1
    fi

    find "$pkg_dir" -type f ! -name '.DS_Store' | sort | while IFS= read -r src; do
        rel="${src#"$pkg_dir/"}"
        dst="$HOME/$rel"
        if [ "$ACTION" = "unlink" ]; then
            unlink_file "$src" "$dst" "$rel"
        else
            link_file "$src" "$dst" "$rel"
        fi
    done
done
