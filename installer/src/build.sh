#!/usr/bin/bash
# Turn a fedora-bootc container into an Anaconda installer environment.
# Based on the image-builder bootc-generic-iso example. Lorax normally does
# most of these steps for a Fedora boot.iso.
set -euo pipefail

: "${PAYLOAD_REF:?PAYLOAD_REF must be set}"

case "$(uname -m)" in
  x86_64) efi_packages=(grub2-efi-x64-cdboot) ;;
  aarch64) efi_packages=(grub2-efi-aa64-cdboot) ;;
  *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

dnf5 -y install \
  anaconda \
  anaconda-install-img-deps \
  anaconda-dracut \
  dracut-config-generic \
  dracut-network \
  net-tools \
  plymouth \
  default-fonts-core-sans \
  default-fonts-other-sans \
  google-noto-sans-cjk-fonts \
  "${efi_packages[@]}"

# Tools that image-builder runs inside this container to make the ISO.
dnf5 -y install \
  xorriso \
  squashfs-tools \
  isomd5sum

dnf5 clean all

mkdir -p /boot/efi
cp -ra /usr/lib/efi/*/*/EFI /boot/efi

# Boot straight into Anaconda as root.
echo "install:x:0:0:root:/root:/usr/libexec/anaconda/run-anaconda" >>/etc/passwd
echo "install::14438:0:99999:7:::" >>/etc/shadow
passwd -d root

mv /usr/share/anaconda/list-harddrives-stub /usr/bin/list-harddrives
if [[ -d /etc/yum.repos.d ]]; then
  mv /etc/yum.repos.d /etc/anaconda.repos.d
fi
ln -sf /usr/lib/systemd/system/anaconda.target /etc/systemd/system/default.target
rm -f /usr/lib/systemd/system-generators/systemd-gpt-auto-generator

ln -sf /usr/lib/systemd/system/anaconda-shell@.service /usr/lib/systemd/system/autovt@.service
mkdir -p /usr/lib/systemd/logind.conf.d
cat >/usr/lib/systemd/logind.conf.d/anaconda-shell.conf <<'EOF'
[Login]
ReserveVT=2
EOF

# Anaconda runs as root, so let PipeWire run as root for audio and screen readers.
for unit in pipewire.service pipewire.socket; do
  mkdir -p "/etc/systemd/user/${unit}.d"
  cat >"/etc/systemd/user/${unit}.d/allowroot.conf" <<'EOF'
[Unit]
ConditionUser=
EOF
done

# Rebuild the initramfs with the Anaconda dracut module.
mapfile -t kernels < <(ls /usr/lib/modules)
if [[ "${#kernels[@]}" -ne 1 ]]; then
  echo "Expected one kernel, found: ${kernels[*]}" >&2
  exit 1
fi
mkdir -p "$(realpath /root)"
DRACUT_NO_XATTR=1 dracut --force --zstd --reproducible --no-hostonly \
  --add anaconda \
  "/usr/lib/modules/${kernels[0]}/initramfs.img" "${kernels[0]}"

# Install the image from the OCI layout in the ISO (see the Containerfile).
# Do not use containers-storage: bootc then copies each layer to /var/tmp,
# which is a RAM overlay of about 1.6 GB in the live installer.
# Installed systems update from the registry.
# The installer boots with selinux=0 (see iso.yaml), because image-builder
# does not label the squashfs. Do not let Anaconda copy that to the installed
# system: set SELinux explicitly, and remove selinux from preserved_arguments.
#
# With SELinux off in the installer, Anaconda also does not label the files it
# writes after the bootc deploy (/etc/shadow, /etc/passwd, home folders), and
# logins fail on the installed system. setfiles only writes the label
# attributes, so it works with SELinux off.
cat >/usr/share/anaconda/interactive-defaults.ks <<EOF
bootc --source-imgref oci:/usr/share/supernova-dx/payload:latest --target-imgref ${PAYLOAD_REF}
selinux --enforcing

%post --erroronfail --log=/root/ks-relabel.log
paths=()
for p in /etc /var/home /var/roothome; do [ -e "\$p" ] && paths+=("\$p"); done
setfiles -F -T 0 /etc/selinux/targeted/contexts/files/file_contexts "\${paths[@]}"
%end
EOF

cat >/etc/anaconda/conf.d/90-supernova-dx.conf <<'EOF'
[Bootloader]
# The Fedora default list, without selinux.
preserved_arguments =
    cio_ignore zfcp.allow_lun_scan
    speakup_synth apic noapic apm ide noht acpi video
    pci nodmraid nompath nomodeset noiswmd fips
    biosdevname ipv6.disable net.ifnames net.ifnames.prefix
    nosmt vga rd.net.dns rd.net.dns-resolve-mode rd.net.dns-backend console
    clk_ignore_unused pd_ignore_unused arm64.nopauth systemd.tpm2_wait
EOF

mkdir -p /usr/lib/image-builder/bootc
cp /src/iso.yaml /usr/lib/image-builder/bootc/iso.yaml

# Lorax normally writes this. Without it, Fedora 45 Anaconda calls itself
# "anaconda bluesky" and shows a pre-release warning.
. /etc/os-release
cat >/.buildstamp <<EOF
[Main]
Product=Supernova DX
Version=${VERSION_ID}
BugURL=https://github.com/marcosbolanos/supernova-dx/issues
IsFinal=True
UUID=$(date -u +%Y%m%d%H%M).$(uname -m)
Variant=
EOF
