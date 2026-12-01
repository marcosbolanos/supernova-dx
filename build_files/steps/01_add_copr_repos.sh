#!/usr/bin/bash
set -euo pipefail

# See docs/repositories.md for the Fedora 45 audit and package ownership.
dnf5 install -y 'dnf5-command(copr)'
for repo in ganto/lxc4 ublue-os/packages karmab/kcli gmaglione/podman-bootc; do
  dnf5 -y copr enable "$repo"
done
