# Build repositories

Audited on 2026-12-01 for Fedora 45 x86_64 using the COPR project API and
published RPM primary metadata. A configured chroot alone does not guarantee
that its packages install; the image build must resolve dependencies successfully.

| COPR | Decision | Packages / reason |
| --- | --- | --- |
| [ganto/lxc4](https://copr.fedorainfracloud.org/coprs/ganto/lxc4/) | Keep | Fedora 45 metadata contains `incus`, `incus-agent`, and `lxc`; also supplies their companion packages. |
| [ublue-os/packages](https://copr.fedorainfracloud.org/coprs/ublue-os/packages/) | Keep | Fedora 45 metadata contains `ublue-os-libvirt-workarounds`. |
| [karmab/kcli](https://copr.fedorainfracloud.org/coprs/karmab/kcli/) | Keep | Fedora 45 metadata contains `kcli`. |
| [gmaglione/podman-bootc](https://copr.fedorainfracloud.org/coprs/gmaglione/podman-bootc/) | Keep | Fedora 45 metadata contains `podman-bootc`. |
| [ganto/umoci](https://copr.fedorainfracloud.org/coprs/ganto/umoci/) | Remove | No requested package names in Fedora 45 metadata. The existing installation obtains `umoci` from Fedora. |
| [ublue-os/staging](https://copr.fedorainfracloud.org/coprs/ublue-os/staging/) | Remove | No directly requested packages in Fedora 45 metadata. No demonstrated need for its broad package overrides. |
| [hikariknight/looking-glass-kvmfr](https://copr.fedorainfracloud.org/coprs/hikariknight/looking-glass-kvmfr/) | Remove | No Looking Glass kernel-module package requested by this image. |

All seven projects advertised a Fedora 45 x86_64 chroot and served primary
metadata at audit time. The retained repositories contain the named packages.
Recheck package availability and dependencies whenever changing Fedora releases.
Do not use another Fedora release's COPR chroot to bypass a missing build.

Docker CE and VS Code use the repository files under `system_files/yum.repos.d`.
RPM Fusion free and nonfree release packages are installed for the image's Fedora
version to supply `ffmpeg`, `ffmpeg-libs`, and `fdk-aac`. The base's `ffmpeg-free`
is explicitly swapped for full FFmpeg. Cleanup disables RPM Fusion in the
finished image; subsequent image builds configure it again.

The unavailable `mozilla-fira-mono-fonts` selection is replaced by Fedora's
`fira-code-fonts`, a related programming font with ligatures, not an exact rename.

Other repositories are inherited from the Fedora COSMIC base. Required packages
must resolve without `--skip-unavailable`; missing dependencies block publishing.

# Validation and provenance

Every build checks shell syntax, ShellCheck, and the `packages.json` schema before
building the image. Package lists accept literal RPM names, reject duplicates,
and cannot include and exclude the same package. The image verifies that every
included package is installed, every excluded package is absent, and the COSMIC
portal provides version 1.12.0 or newer, then runs `bootc container lint`.

CI resolves the base tag to a digest and passes that exact reference to the
Containerfile. The `image-provenance-RUN_ID-ATTEMPT` artifact retains for 90 days:

- `build.json`: base tag and digest reference, source commit, and CI run ID.
- `requested-packages.json`: package selections for the build.
- `rpms.tsv`: installed names, epochs, versions, releases, architectures, vendors.
- `image-inspect.json`: local built image ID and metadata.

A failed image build can have a partial artifact containing only its inputs.
RPM inventories and inspection data are collected only after a successful build.
The base digest identifies the input image, not a lockfile for mutable RPM repos.
Local builds default to the current base tag; pass `--build-arg BASE_IMAGE=...@sha256:...`
when reproducing a CI base image.
