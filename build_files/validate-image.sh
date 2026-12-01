#!/usr/bin/bash
set -euo pipefail

bash /ctx/validate-packages.sh /ctx/packages.json
jq -r '.include[]' /ctx/packages.json > /tmp/required-packages
while IFS= read -r package; do
  rpm -q "$package"
done < /tmp/required-packages
jq -r '.exclude[]' /ctx/packages.json > /tmp/forbidden-packages
while IFS= read -r package; do
  if rpm -q "$package" >/dev/null 2>&1; then
    echo "Excluded package is still installed: $package" >&2
    exit 1
  fi
done < /tmp/forbidden-packages
rpm -q --whatprovides 'xdg-desktop-portal-cosmic >= 1.12.0'
