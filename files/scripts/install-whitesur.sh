#!/usr/bin/env bash
# Build-time only (BlueBuild script module, runs as root inside the image build).
# Installs WhiteSur GTK + icon themes system-wide.
set -euo pipefail

# shortcut: tracks master; pin both refs to a commit SHA after the first green build.
GTK_REF="master"
ICON_REF="master"
WORK="$(mktemp -d)"

# which: WhiteSur's lib-core.sh runs `which sudo`; gtk-update-icon-cache: the icon installer calls it;
# ncurses: `clear`/`tput` for its terminal output.
dnf install -y git sassc glib2-devel which gtk-update-icon-cache ncurses

# The build container has no login user and no terminal. WhiteSur's lib-core.sh resolves the user
# with `getent passwd "$USER"` under `set -e`, and its error handler calls `clear`; without USER and
# TERM both fail and the installer exits without a message.
export USER=root HOME=/root TERM=xterm-256color

git clone --depth 1 --branch "$GTK_REF" https://github.com/vinceliuice/WhiteSur-gtk-theme.git "$WORK/gtk"
git clone --depth 1 --branch "$ICON_REF" https://github.com/vinceliuice/WhiteSur-icon-theme.git "$WORK/icons"

# Space Black: dark variant only. The installers can exit without a message, so name the failing step.
# Traced to its own fd: WhiteSur redirects stderr (exec 2>) to a log it deletes on exit.
# On failure the last traced commands show where it stopped.
exec 9> "$WORK/gtk-trace.log"
BASH_XTRACEFD=9 bash -x "$WORK/gtk/install.sh" -d /usr/share/themes -c dark \
  || { rc=$?; echo "ERROR: WhiteSur GTK install.sh failed (exit $rc). Last traced commands:" >&2
       tail -n 60 "$WORK/gtk-trace.log" >&2; exit "$rc"; }
"$WORK/icons/install.sh" -d /usr/share/icons \
  || { rc=$?; echo "ERROR: WhiteSur icon install.sh failed (exit $rc)" >&2; exit "$rc"; }

# Fail the build if the names used in zz1-eldeniz.gschema.override are missing.
for d in /usr/share/themes/WhiteSur-Dark /usr/share/icons/WhiteSur-dark; do
  [[ -d "$d" ]] || { echo "ERROR: expected $d after install; check theme names" >&2; ls /usr/share/themes /usr/share/icons >&2; exit 1; }
done

# Build tools stay installed: removing them could also remove packages the base image already had.
rm -rf "$WORK"
