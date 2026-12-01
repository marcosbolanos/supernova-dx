ARG BASE_IMAGE=quay.io/fedora-ostree-desktops/cosmic-atomic:45

# Allow build scripts to be referenced without being copied into the final image
FROM scratch AS ctx
COPY build_files /
COPY packages.json /
COPY system_files/yum.repos.d /system_files

# Base Image
FROM ${BASE_IMAGE}

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
  --mount=type=cache,dst=/var/cache \
  --mount=type=cache,dst=/var/log \
  --mount=type=tmpfs,dst=/tmp \
  bash /ctx/build.sh


### LINTING
## Verify final image and contents are correct.
RUN bootc container lint
