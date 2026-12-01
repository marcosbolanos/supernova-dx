#!/usr/bin/bash
set -euo pipefail
# Copy Files to Image
cp /ctx/packages.json /tmp/packages.json
cp /ctx/system_files/* /etc/yum.repos.d/

# Validate before extracting arrays: process substitutions do not propagate jq errors.
bash /ctx/validate-packages.sh /tmp/packages.json
jq -r ".include[]" /tmp/packages.json > /tmp/included-packages
jq -r ".exclude[]" /tmp/packages.json > /tmp/excluded-packages

# Build the single package list requested for this image.
readarray -t INCLUDED_PACKAGES < /tmp/included-packages

# Update the system CA certificates
dnf5 -y --refresh upgrade ca-certificates

# The full FFmpeg and FDK AAC packages come from RPM Fusion, not Fedora.
FEDORA_VERSION=$(rpm -E %fedora)
dnf5 -y install \
  "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${FEDORA_VERSION}.noarch.rpm" \
  "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${FEDORA_VERSION}.noarch.rpm"

# Replace the base image's restricted FFmpeg and its conflicting libraries.
# Keep --allowerasing scoped to this deliberate codec replacement.
if rpm -q ffmpeg-free >/dev/null 2>&1; then
  dnf5 -y swap ffmpeg-free ffmpeg --allowerasing
fi

# COSMIC 1.12 fixes the duplicate_frame race that freezes screen sharing.
# https://github.com/pop-os/cosmic-protocols/pull/92
# Fedora 45 provides the fix in stable; keep this minimum version requirement.
dnf5 -y --refresh install \
  'xdg-desktop-portal-cosmic >= 1.12.0'

# Install Packages
if [[ "${#INCLUDED_PACKAGES[@]}" -gt 0 ]]; then
  dnf5 -y install "${INCLUDED_PACKAGES[@]}"
else
  echo "No packages to install."
fi

# Build the single exclusion list requested for this image.
readarray -t REQUESTED_EXCLUSIONS < /tmp/excluded-packages
EXCLUDED_PACKAGES=()
for package in "${REQUESTED_EXCLUSIONS[@]}"; do
  if rpm -q "$package" >/dev/null 2>&1; then
    EXCLUDED_PACKAGES+=("$package")
  fi
done

# remove any excluded packages which are still present on image
if [[ "${#EXCLUDED_PACKAGES[@]}" -gt 0 ]]; then
  dnf5 -y remove "${EXCLUDED_PACKAGES[@]}"
else
  echo "No packages to remove."
fi
