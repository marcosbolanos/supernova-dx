#!/bin/bash

#!/usr/bin/bash
# Copy Files to Image
cp /ctx/packages.json /tmp/packages.json
cp /ctx/system_files/* /etc/yum.repos.d/

# Build the single package list requested for this image.
readarray -t INCLUDED_PACKAGES < <(jq -r "(.include // []) | sort | unique[]" /tmp/packages.json)

# Update the system CA certificates
dnf5 -y --refresh upgrade ca-certificates

# COSMIC 1.12 fixes the duplicate_frame race that freezes screen sharing.
# https://github.com/pop-os/cosmic-protocols/pull/92
# Remove --enablerepo=updates-testing once Fedora stable provides >= 1.12.0.
dnf5 -y --refresh --enablerepo=updates-testing install \
  'xdg-desktop-portal-cosmic >= 1.12.0'

# Install Packages
if [[ "${#INCLUDED_PACKAGES[@]}" -gt 0 ]]; then
  dnf -y install "${INCLUDED_PACKAGES[@]}" --skip-unavailable
else
  echo "No packages to install."
fi

# Build the single exclusion list requested for this image.
readarray -t EXCLUDED_PACKAGES < <(jq -r "(.exclude // []) | sort | unique[]" /tmp/packages.json)

if [[ "${#EXCLUDED_PACKAGES[@]}" -gt 0 ]]; then
  readarray -t EXCLUDED_PACKAGES < <(rpm -qa --queryformat='%{NAME}\n' "${EXCLUDED_PACKAGES[@]}")
fi

# remove any excluded packages which are still present on image
if [[ "${#EXCLUDED_PACKAGES[@]}" -gt 0 ]]; then
  dnf -y remove "${EXCLUDED_PACKAGES[@]}"
else
  echo "No packages to remove."
fi

echo "::endgroup::"
