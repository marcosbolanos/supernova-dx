#!/usr/bin/bash
set -euo pipefail

# Run each build script step by step
echo "Adding needed COPR repos: "
/ctx/steps/01_add_copr_repos.sh

echo "Installing packages: "
/ctx/steps/02_install_packages.sh

echo "Running cleanup: "
/ctx/steps/03_cleanup.sh

# Assert required packages survived installation and cleanup.
bash /ctx/validate-image.sh
