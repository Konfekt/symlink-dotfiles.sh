#!/bin/bash

# From https://github.com/nhanb/dotfiles/blob/c4e70da2c728ee5495052c7bb04cb2b1b3c363e6/bootstrap/install.sh

dotdir=${XDG_CONFIG_HOME:-${HOME}/.config}
if ! [ -d "$dotdir" ]; then
  echo "No such directory: $dotdir" >&2
  exit 1
fi

# Create backup folder named different from any existing one:
# If the directory already exists, then append '.old'.
make_backup_dir() {
  if [ -d "$1" ]; then
    make_backup_dir "$1.old"
  else
    mkdir -p "$1" &&
      echo "$1"
  fi
}
backupdir=$(make_backup_dir "${dotdir}") || exit 1

dotdir=$(realpath "${dotdir}")
backupdir=$(realpath "${backupdir}")
# Relative to $HOME, so that the links survive moving $HOME.
reldir=$(realpath --relative-to="$HOME" "$dotdir")

(
cd "$dotdir" || exit 1
for name in .[!.]*; do
    # Pattern matched nothing
    [ -e "$name" ] || [ -L "$name" ] || continue
    echo "Found $name ..."

    # Ignore certain git files and folders
    case $name in
      .git|.gitignore|.gitmodules)
        echo "Ignored $name."
        continue
        ;;
    esac

    # Nothing to do if already linked.
    if [ -L "$HOME/$name" ] && [ "$(realpath "$HOME/$name")" = "$(realpath "$dotdir/$name")" ]; then
        echo "Already linked $HOME/$name."
        continue
    fi

    # If dot file already exists in "$HOME", then move it to backup folder.
    if [ -e "$HOME/$name" ] || [ -L "$HOME/$name" ]; then
        mv --verbose -- "$HOME/$name" "$backupdir/$name" || continue
        echo "Backed up $HOME/$name to $backupdir/$name."
    fi

    # create symlink
    ln --verbose --symbolic -- "$reldir/$name" "$HOME/$name" &&
      echo "Created symlink: $HOME/$name -> $dotdir/$name."
done

# Remove backup dir if unused.
rmdir "$backupdir" 2>/dev/null
)

# Set safe permissions on sensible configuration files.
chmod-safe() {
  find "$@" -type d -print0 | xargs -0 chmod --silent 700
  find "$@" -type f -print0 | xargs -0 chmod --silent 600
}

(
cd "$dotdir" &&
chmod-safe \
  ./.gnupg \
  ./.ssh \
  ./.ssl \
  ./.password-store \
)

