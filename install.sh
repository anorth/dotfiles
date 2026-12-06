#!/usr/bin/env bash
# Link this repo's contents into the current machine's home directory.
# Safe to re-run: existing correct links are left alone, and anything that is
# not a symlink is reported and skipped rather than overwritten.
set -euo pipefail

DOTFILES=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)

# Files to link, as "path in this repo:path under $HOME".
LINKS=(
  "bin/gflow:.local/bin/gflow"
  "bin/replace-all:.local/bin/replace-all"
  "git/gitconfig:.gitconfig"
  "git/ignore:.config/git/ignore"
  "shell/common.sh:.config/shell/common.sh"
  "shell/zshrc:.zshrc"
)

dry_run=0

usage() {
  cat <<'EOF'
Usage: install.sh [-n|--dry-run]

  -n, --dry-run   Print what would change without touching the filesystem.
EOF
}

while (($#)); do
  case $1 in
    -n | --dry-run) dry_run=1 ;;
    -h | --help)
      usage
      exit 0
      ;;
    *)
      echo "unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
  shift
done

verb=linked
if ((dry_run)); then
  verb="would link"
fi

act() {
  ((dry_run)) || "$@"
}

# link <target> <link path>
link() {
  local target=$1 path=$2
  if [[ -L $path ]]; then
    [[ $(readlink "$path") == "$target" ]] && return 0
  elif [[ -e $path ]]; then
    echo "kept $path: already exists and is not a symlink, so leaving it alone"
    return 0
  fi
  act mkdir -p -- "$(dirname -- "$path")"
  act ln -sfn -- "$target" "$path"
  echo "$verb $path -> $target"
}

# Fast-forward one checkout. A dirty tree or a failed pull is reported and
# the tree is left as it is. Never fails the installer.
update_repo() {
  local dest=$1 dirty
  if ((dry_run)); then
    echo "would update $dest"
    return 0
  fi
  if ! dirty=$(git -C "$dest" status --porcelain); then
    echo "kept $dest: could not read working tree, skipping pull"
    return 0
  fi
  if [[ -n $dirty ]]; then
    echo "kept $dest: working tree is dirty, skipping pull"
    return 0
  fi
  # A credential prompt would hang a non-interactive install. Fail instead.
  if ! GIT_TERMINAL_PROMPT=0 git -C "$dest" pull --ff-only; then
    echo "kept $dest: git pull failed, continuing with the current checkout"
    return 0
  fi
  echo "updated $dest"
}

for entry in "${LINKS[@]}"; do
  link "$DOTFILES/${entry%%:*}" "$HOME/${entry#*:}"
done

dest=$HOME/.oh-my-zsh
url=https://github.com/ohmyzsh/ohmyzsh.git
if [[ -d $dest/.git ]]; then
  update_repo "$dest"
elif [[ -e $dest || -L $dest ]]; then
  echo "kept $dest: exists but is not a git repo, skipping"
elif ((dry_run)); then
  echo "would clone $url -> $dest"
elif git clone --depth 1 "$url" "$dest"; then
  echo "cloned $dest"
else
  echo "skipped $dest: could not clone $url"
fi
