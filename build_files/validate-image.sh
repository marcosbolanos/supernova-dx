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
# rpm -q --whatprovides does not accept version conditions, so compare versions here.
portal_version=$(rpm -q --qf '%{VERSION}' xdg-desktop-portal-cosmic)
if [[ $(rpm --eval "%{lua: print(rpm.vercmp('${portal_version}', '1.12.0'))}") -lt 0 ]]; then
  echo "xdg-desktop-portal-cosmic ${portal_version} is older than 1.12.0" >&2
  exit 1
fi
echo "xdg-desktop-portal-cosmic ${portal_version}"
