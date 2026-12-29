#!/usr/bin/env bash
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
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

packages=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        -n|--dry-run) DRY_RUN=1 ;;
        --unlink)     ACTION="unlink" ;;
        -h|--help)    usage; exit 0 ;;
        -*)           echo "Unknown option: $1" >&2; usage >&2; exit 1 ;;
        *)            packages+=("$1") ;;
    esac
    shift
done

if [[ ${#packages[@]} -eq 0 ]]; then
    case "$(uname -s)" in
        Darwin) packages=(common macos) ;;
        Linux)  packages=(common linux) ;;
        *)      echo "Unsupported OS: $(uname -s)" >&2; exit 1 ;;
    esac
fi

run() {
    if [[ $DRY_RUN -eq 1 ]]; then
        printf '[dry-run] %s\n' "$*"
    else
        "$@"
    fi
}

link_file() {
    local src="$1" dst="$2" rel="$3"
    local target

    if [[ -L $dst ]]; then
        target="$(readlink "$dst")"
        if [[ $target == "$src" ]]; then
            printf 'ok      ~/%s\n' "$rel"
            return
        fi
        printf 'relink  ~/%s (was -> %s)\n' "$rel" "$target"
        run ln -sfn "$src" "$dst"
        return
    fi

    if [[ -e $dst ]]; then
        local stamp
        stamp="$(date +%Y%m%d%H%M%S)"
        local backup="${dst}.bak.${stamp}"
        printf 'backup  ~/%s -> ~/%s.bak.%s\n' "$rel" "$rel" "$stamp"
        run mv "$dst" "$backup"
    fi

    local parent
    parent="$(dirname "$dst")"
    [[ -d $parent ]] || run mkdir -p "$parent"

    printf 'link    ~/%s -> %s\n' "$rel" "$src"
    run ln -s "$src" "$dst"
}

unlink_file() {
    local src="$1" dst="$2" rel="$3"

    if [[ -L $dst && $(readlink "$dst") == "$src" ]]; then
        printf 'unlink  ~/%s\n' "$rel"
        run rm "$dst"
    fi
}

for pkg in "${packages[@]}"; do
    pkg_dir="$DOTFILES_DIR/$pkg"
    if [[ ! -d $pkg_dir ]]; then
        echo "Package directory not found: $pkg_dir" >&2
        exit 1
    fi

    while IFS= read -r -d '' src; do
        rel="${src#"$pkg_dir/"}"
        dst="$HOME/$rel"
        if [[ $ACTION == "unlink" ]]; then
            unlink_file "$src" "$dst" "$rel"
        else
            link_file "$src" "$dst" "$rel"
        fi
    done < <(find "$pkg_dir" -type f ! -name '.DS_Store' -print0 | sort -z)
done
