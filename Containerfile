FROM scratch as ctx
# COPY build_files /
# COPY system_files /system_files

COPY build.sh /build.sh

## 1. BUILD ARGS
# These allow changing the produced image by passing different build args to adjust
# the source from which your image is built.
# Build args can be provided on the commandline when building locally with:
#   podman build -f Containerfile --build-arg FEDORA_VERSION=40 -t local-image

# SOURCE_IMAGE arg can be anything from ublue upstream which matches your desired version:
# See list here: https://github.com/orgs/ublue-os/packages?repo_name=main
# - "silverblue"
# - "kinoite"
# - "sericea"
# - "onyx"
# - "lazurite"
# - "vauxite"
# - "base"
#
#  "aurora", "bazzite", "bluefin" or "ucore" may also be used but have different suffixes.

# ARG SOURCE_IMAGE="sericea"
# ARG SOURCE_IMAGE="aurora-dx"
# ARG SOURCE_IMAGE="aurora"
# ARG SOURCE_IMAGE="sway-atomic"
# ARG SOURCE_IMAGE="kinoite"
# ARG SOURCE_IMAGE="bazzite"
# ARG SOURCE_IMAGE="bluefin"

## SOURCE_SUFFIX arg should include a hyphen and the appropriate suffix name
# These examples all work for silverblue/kinoite/sericea/onyx/lazurite/vauxite/base
# - "-main"
# - "-nvidia"
# - "-asus"
# - "-asus-nvidia"
# - "-surface"
# - "-surface-nvidia"
#
# aurora, bazzite and bluefin each have unique suffixes. Please check the specific image.
# ucore has the following possible suffixes
# - stable
# - stable-nvidia
# - stable-zfs
# - stable-nvidia-zfs
# - (and the above with testing rather than stable)
# ARG SOURCE_SUFFIX="-nvidia-open"
# EC: for kinoite and bazzite
# ARG SOURCE_SUFFIX="-nvidia"

## SOURCE_TAG arg must be a version built for the specific image: eg, 39, 40, gts, latest
# ARG SOURCE_TAG="latest"


### 2. SOURCE IMAGE
## this is a standard Containerfile FROM using the build ARGs above to select the right upstream image
# FROM ghcr.io/ublue-os/${SOURCE_IMAGE}${SOURCE_SUFFIX}:${SOURCE_TAG}
# FROM ghcr.io/ublue-os/kinoite-nvidia:latest
# FROM ghcr.io/ublue-os/aurora-dx-nvidia-open:latest
# FROM ghcr.io/ublue-os/aurora-nvidia-open:stable-daily-20260306
# FROM ghcr.io/wayblueorg/hyprland-nvidia:latest

FROM ghcr.io/ublue-os/aurora-nvidia-open:latest
# FROM ghcr.io/secureblue/sericea-nvidia-open-hardened:latest

### 3. MODIFICATIONS
## make modifications desired in your image and install packages by modifying the build.sh script
## the following RUN directive does all the things required to run "build.sh" as recommended.


## 2026.01.29 - added to install insync in the image
RUN rpm --import https://d2t3ff60b2tol4.cloudfront.net/repomd.xml.key
COPY etc/yum.repos.d/insync.repo /etc/yum.repos.d/insync.repo

COPY etc/yum.repos.d/teamviewer.repo /etc/yum.repos.d/teamviewer.repo
RUN rm -rf /opt && mkdir -p /opt/teamviewer && \
    rpm --import https://linux.teamviewer.com/pubkey/currentkey.asc && \
    dnf5 -y install --setopt=tsflags=noscripts teamviewer && \
    ln -sf /opt/teamviewer/tv_bin/script/teamviewer /usr/bin/teamviewer && \
    rm -f /etc/yum.repos.d/teamviewer.repo

## 2026.01.29 - added to install 1password in the image
# rpm import seems to fail
# remove old key
RUN rpm --import https://downloads.1password.com/linux/keys/1password.asc
# COPY etc/pki/rpm-gpg/1password.asc /etc/pki/rpm-gpg/1password.asc
COPY etc/yum.repos.d/1password.repo /etc/yum.repos.d/1password.repo
# RUN sh -c 'echo -e "[1password]\nname=1Password Stable Channel\nbaseurl=https://downloads.1password.com/linux/rpm/stable/\$basearch\nenabled=1\ngpgcheck=1\nrepo_gpgcheck=1\ngpgkey=\"https://downloads.1password.com/linux/keys/1password.asc\"" > /etc/yum.repos.d/1password.repo'

# MKDIR /custom-rpm
# COPY custom-rpm/kyodialog-9.3-0.x86_64.rpm /custom-rpm/kyodialog-9.3-0.x86_64.rpm
# COPY custom-rpm/insync-3.9.4.60020-fc40.x86_64.rpm /custom-rpm/insync-3.9.4.60020-fc40.x86_64.rpm
# COPY custom-rpm/ARES-Commander-2026-26.3.1.4145-x86_64.rpm /custom-rpm/ARES-Commander-2026-26.3.1.4145-x86_64.rpm
# COPY custom-rpm/expressvpn-3.69.0.0-1.x86_64.rpm /custom-rpm/expressvpn-3.69.0.0-1.x86_64.rpm



# RUN mkdir -p /var/lib/alternatives && \
    # /tmp/build.sh

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

RUN bootc container lint

## NOTES:
# - /var/lib/alternatives is required to prevent failure with some RPM installs
# - All RUN commands must end with ostree container commit
#   see: https://coreos.github.io/rpm-ostree/container/#using-ostree-container-commit
