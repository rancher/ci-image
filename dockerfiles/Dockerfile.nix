FROM registry.suse.com/bci/bci-base:15.7@sha256:ae5e41724bc6ebc30d641e509a06f62807aa7799259debad7c4f06cd7b1008c6

LABEL org.opencontainers.image.source="https://github.com/rancher/ci-image" \
      org.opencontainers.image.title="Rancher nix CI image" \
      org.opencontainers.image.description="Nix environment"

ARG TARGETARCH
ENV ARCH=$TARGETARCH
ENV GH_TELEMETRY=false
ENV DO_NOT_TRACK=true
ENV PATH="/var/ci-tools/active:${PATH}"

RUN zypper -n refresh && \
    zypper -n install \
        gettext-runtime \
        ca-certificates \
        docker \
        gawk \
        git-core \
        gzip \
        jq \
        make \
        tar \
        zip \
        unzip \
        zstd \
        wget \
        xz \
        sudo \
        vim \
    && \
    zypper -n clean -a && \
    rm -rf /var/log/{lastlog,tallylog,zypper.log,zypp/history,YaST2}

# Create runner group (GID 121) and user (UID 1001) early for use in tool installations.
# /var/ci-tools/ is set up with setgid (2755) so subdirectories inherit the runner group.
# This allows any user added to the runner group to access tools extracted to /var/ci-tools/.
RUN groupadd -g 121 runner && \
    useradd -u 1001 -g 121 -m runner && \
    mkdir -p /var/ci-tools && \
    chown root:runner /var/ci-tools && \
    chmod 2755 /var/ci-tools

# cosign v3.1.4
RUN case "${ARCH}" in \
        amd64) CHECKSUM="424e2c97d0b45fd7a6b608a87f090f35633f4c23ece5f092d48bba11aaf4bbfa" ;; \
        arm64) CHECKSUM="ade83b7aac62e131cacfe96d958948b2150cc9efec46a570a2649b8e27dedad2" ;; \
        *) echo "Unsupported: ${ARCH}"; exit 1 ;; \
    esac && \
    export TMP_DIR=$(mktemp -d) && \
    case "${ARCH}" in \
        amd64) DOWNLOAD_URL="https://github.com/sigstore/cosign/releases/download/v3.1.4/cosign-linux-amd64" ;; \
        arm64) DOWNLOAD_URL="https://github.com/sigstore/cosign/releases/download/v3.1.4/cosign-linux-arm64" ;; \
    esac && \
    curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors "${DOWNLOAD_URL}" > "${TMP_DIR}/cosign" && \
    printf "%s  %s\n" "${CHECKSUM}" "${TMP_DIR}/cosign" > "${TMP_DIR}/checksum.sha256" && \
    sha256sum -c "${TMP_DIR}/checksum.sha256" && \
    install "${TMP_DIR}/cosign" "/usr/local/bin/cosign" && \
    rm -rf "${TMP_DIR}"

# gh v2.106.1
RUN case "${ARCH}" in \
        amd64) CHECKSUM="1bbab1a7006c882dcfb729ea48dd592958b0a681b38da26692018f941955266d" ;; \
        arm64) CHECKSUM="b661012cb007e5bb27ddc95946c1a4280d266f93af0c99cae7623b7480b72024" ;; \
        *) echo "Unsupported: ${ARCH}"; exit 1 ;; \
    esac && \
    export TMP_DIR=$(mktemp -d) && \
    export TMP_FILE="${TMP_DIR}/gh.tar.gz" && \
    case "${ARCH}" in \
        amd64) DOWNLOAD_URL="https://github.com/cli/cli/releases/download/v2.106.1/gh_2.106.1_linux_amd64.tar.gz"; EXTRACT="gh_2.106.1_linux_amd64/bin/gh" ;; \
        arm64) DOWNLOAD_URL="https://github.com/cli/cli/releases/download/v2.106.1/gh_2.106.1_linux_arm64.tar.gz"; EXTRACT="gh_2.106.1_linux_arm64/bin/gh" ;; \
    esac && \
    curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors "${DOWNLOAD_URL}" > "${TMP_FILE}" && \
    printf "%s  %s\n" "${CHECKSUM}" "${TMP_FILE}" > "${TMP_DIR}/checksum.sha256" && \
    sha256sum -c "${TMP_DIR}/checksum.sha256" && \
    tar xzf "${TMP_FILE}" -C "${TMP_DIR}" && \
    install "${TMP_DIR}/${EXTRACT}" "/usr/local/bin/gh" && \
    rm -rf "${TMP_DIR}"

# helmv3 v3.21.3
RUN case "${ARCH}" in \
        amd64) CHECKSUM="15e041a93a590dce8100f39385cd98c84a765c9e36aeeb9e2dc6ff9e4769e2e0" ;; \
        arm64) CHECKSUM="67f58155079ff9ffab98ba5c88daff0ed9b542f3a4732f5dd426dde7dd0f5244" ;; \
        *) echo "Unsupported: ${ARCH}"; exit 1 ;; \
    esac && \
    export TMP_DIR=$(mktemp -d) && \
    export TMP_FILE="${TMP_DIR}/helmv3.tar.gz" && \
    case "${ARCH}" in \
        amd64) DOWNLOAD_URL="https://get.helm.sh/helm-v3.21.3-linux-amd64.tar.gz"; EXTRACT="linux-amd64/helm" ;; \
        arm64) DOWNLOAD_URL="https://get.helm.sh/helm-v3.21.3-linux-arm64.tar.gz"; EXTRACT="linux-arm64/helm" ;; \
    esac && \
    curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors "${DOWNLOAD_URL}" > "${TMP_FILE}" && \
    printf "%s  %s\n" "${CHECKSUM}" "${TMP_FILE}" > "${TMP_DIR}/checksum.sha256" && \
    sha256sum -c "${TMP_DIR}/checksum.sha256" && \
    tar xzf "${TMP_FILE}" -C "${TMP_DIR}" && \
    install "${TMP_DIR}/${EXTRACT}" "/usr/local/bin/helmv3" && \
    rm -rf "${TMP_DIR}"

# helmv4 v4.2.3
RUN case "${ARCH}" in \
        amd64) CHECKSUM="e9b88b4ee95b18c706839c28d3a0220e5bc470e9cd9262410c90793c45ff8b7c" ;; \
        arm64) CHECKSUM="21abd9354d39b2cd79a8d76be6912cd137a983cbf997193503fb8a6a6e2f2785" ;; \
        *) echo "Unsupported: ${ARCH}"; exit 1 ;; \
    esac && \
    export TMP_DIR=$(mktemp -d) && \
    export TMP_FILE="${TMP_DIR}/helmv4.tar.gz" && \
    case "${ARCH}" in \
        amd64) DOWNLOAD_URL="https://get.helm.sh/helm-v4.2.3-linux-amd64.tar.gz"; EXTRACT="linux-amd64/helm" ;; \
        arm64) DOWNLOAD_URL="https://get.helm.sh/helm-v4.2.3-linux-arm64.tar.gz"; EXTRACT="linux-arm64/helm" ;; \
    esac && \
    curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors "${DOWNLOAD_URL}" > "${TMP_FILE}" && \
    printf "%s  %s\n" "${CHECKSUM}" "${TMP_FILE}" > "${TMP_DIR}/checksum.sha256" && \
    sha256sum -c "${TMP_DIR}/checksum.sha256" && \
    tar xzf "${TMP_FILE}" -C "${TMP_DIR}" && \
    install "${TMP_DIR}/${EXTRACT}" "/usr/local/bin/helmv4" && \
    rm -rf "${TMP_DIR}"

# slsactl v0.1.54
RUN case "${ARCH}" in \
        amd64) CHECKSUM="f23dcce8ac5fc202169afe2373de792758f1a6302a2fadd2c85dfc9bec7da46b" ;; \
        arm64) CHECKSUM="1507960d175cd8402b5fc9d8ed3a45a08731e89754a557a6e400fb14f464f701" ;; \
        *) echo "Unsupported: ${ARCH}"; exit 1 ;; \
    esac && \
    export TMP_DIR=$(mktemp -d) && \
    export TMP_FILE="${TMP_DIR}/slsactl.tar.gz" && \
    case "${ARCH}" in \
        amd64) DOWNLOAD_URL="https://github.com/rancherlabs/slsactl/releases/download/v0.1.54/slsactl_0.1.54_linux_amd64.tar.gz"; EXTRACT="slsactl" ;; \
        arm64) DOWNLOAD_URL="https://github.com/rancherlabs/slsactl/releases/download/v0.1.54/slsactl_0.1.54_linux_arm64.tar.gz"; EXTRACT="slsactl" ;; \
    esac && \
    curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors "${DOWNLOAD_URL}" > "${TMP_FILE}" && \
    printf "%s  %s\n" "${CHECKSUM}" "${TMP_FILE}" > "${TMP_DIR}/checksum.sha256" && \
    sha256sum -c "${TMP_DIR}/checksum.sha256" && \
    tar xzf "${TMP_FILE}" -C "${TMP_DIR}" && \
    install "${TMP_DIR}/${EXTRACT}" "/usr/local/bin/slsactl" && \
    rm -rf "${TMP_DIR}"

# yq v4.54.3
RUN case "${ARCH}" in \
        amd64) CHECKSUM="129534601871538efe0ba4c5e62a34fb1d5f469bcb975c4fddeb467d82974973" ;; \
        arm64) CHECKSUM="89f69310b61b68d1245065a1241d1fc843f7a36cd6103ffd77ad987613bd1b67" ;; \
        *) echo "Unsupported: ${ARCH}"; exit 1 ;; \
    esac && \
    export TMP_DIR=$(mktemp -d) && \
    case "${ARCH}" in \
        amd64) DOWNLOAD_URL="https://github.com/mikefarah/yq/releases/download/v4.54.3/yq_linux_amd64" ;; \
        arm64) DOWNLOAD_URL="https://github.com/mikefarah/yq/releases/download/v4.54.3/yq_linux_arm64" ;; \
    esac && \
    curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors "${DOWNLOAD_URL}" > "${TMP_DIR}/yq" && \
    printf "%s  %s\n" "${CHECKSUM}" "${TMP_DIR}/yq" > "${TMP_DIR}/checksum.sha256" && \
    sha256sum -c "${TMP_DIR}/checksum.sha256" && \
    install "${TMP_DIR}/yq" "/usr/local/bin/yq" && \
    rm -rf "${TMP_DIR}"

# nix 2.35.1

# Pre-install setup for nix
# Create unprivileged user for Nix installation
RUN useradd -m suse && \
    if [ ! -f /etc/sudoers ]; then touch /etc/sudoers; fi && \
    echo "suse ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

# Add suse user to runner group and create /etc/nix directory and configuration
RUN usermod -a -G runner suse && \
    sudo mkdir -p /etc/nix && \
    printf "build-users-group =\nsandbox = false\nfilter-syscalls = false\n" > /etc/nix/nix.conf && \
    sudo chown -R suse:runner /etc/nix && \
    sudo mkdir -p /nix && \
    sudo chown -R suse:runner /nix && \
    echo 'source /home/suse/.nix-profile/etc/profile.d/nix.sh' > /etc/profile.d/nix.sh && \
    echo 'source /home/suse/.nix-profile/etc/profile.d/nix.sh' > /etc/bash.bashrc.local

RUN case "${ARCH}" in \
        amd64) CHECKSUM="c3fe29778acaa93b5095ee66e36f11ec7c6a284c40970a24cc83ac4f04809db3" ;; \
        arm64) CHECKSUM="79b739996f1751573b4d2b56e4ae607855184c711f2cc1274fa0952a13d4bfc9" ;; \
        *) echo "Unsupported: ${ARCH}"; exit 1 ;; \
    esac && \
    export INSTALL_DIR="/var/ci-tools/nix" && \
    mkdir -p "${INSTALL_DIR}" && \
    export TMP_DIR=$(mktemp -d) && \
    export TMP_FILE="${TMP_DIR}/nix.tar.xz" && \
    case "${ARCH}" in \
        amd64) DOWNLOAD_URL="https://releases.nixos.org/nix/nix-2.35.1/nix-2.35.1-x86_64-linux.tar.xz"; EXTRACT="nix-2.35.1-x86_64-linux/" ;; \
        arm64) DOWNLOAD_URL="https://releases.nixos.org/nix/nix-2.35.1/nix-2.35.1-aarch64-linux.tar.xz"; EXTRACT="nix-2.35.1-aarch64-linux/" ;; \
    esac && \
    curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors "${DOWNLOAD_URL}" > "${TMP_FILE}" && \
    printf "%s  %s\n" "${CHECKSUM}" "${TMP_FILE}" > "${TMP_DIR}/checksum.sha256" && \
    sha256sum -c "${TMP_DIR}/checksum.sha256" && \
    tar xJf "${TMP_FILE}" -C "${TMP_DIR}" && \
    FULL_EXTRACT_PATH="${TMP_DIR}/${EXTRACT}" && \
    EXTRACT_DIR=$(dirname "${FULL_EXTRACT_PATH}") && \
    if [ "${EXTRACT_DIR}" != "${TMP_DIR}" ]; then \
        cp -a "${FULL_EXTRACT_PATH}" "${INSTALL_DIR}/"; \
    else \
        (cd "${FULL_EXTRACT_PATH}" && cp -a . "${INSTALL_DIR}/"); \
    fi && \
    rm -rf "${TMP_DIR}"

# Post-install setup for nix
# Fix ownership and run Nix installer from the extracted archive
RUN set -e; \
    sudo chown -R suse:runner /var/ci-tools/nix

# Switch to unprivileged user for installation
USER suse
WORKDIR /home/suse
ENV USER=suse

RUN set -e; \
    cd /var/ci-tools/nix && \
    ./install --no-daemon

RUN set -e; \
    install -d .config/nix/profiles

# Restore root user for remaining Dockerfile operations
USER root
ENV USER=root

# Family selectors — copy scripts and set up manifest + active symlinks.
# /var/ci-tools/active is on PATH ahead of /usr/local/bin; runner can update
# the active symlink with: ci-select <family> <tool>  or  select-<family> <tool>
COPY dockerfiles/scripts/select-helm.sh /usr/local/bin/select-helm
COPY dockerfiles/scripts/ci-select.sh /usr/local/bin/ci-select
COPY dockerfiles/scripts/ci-env-init.sh /usr/local/bin/ci-env-init
RUN chmod +x /usr/local/bin/select-helm && chmod +x /usr/local/bin/ci-select && \
    chmod +x /usr/local/bin/ci-env-init


# Set up CI tool family infrastructure (runner user and group created earlier).
RUN mkdir -p /var/ci-tools/active \
    && mkdir -p /usr/local/share/ci-tools/families/helm \
    && touch /usr/local/share/ci-tools/families/helm/helmv3 \
    && touch /usr/local/share/ci-tools/families/helm/helmv4 \
    && ln -sf helmv4 /usr/local/share/ci-tools/families/helm/default \
    && ln -sf /usr/local/bin/helmv4 /var/ci-tools/active/helm \
    && chown -R root:runner /var/ci-tools \
    && chmod 2775 /var/ci-tools/active

# We trust our base image and the repos that are pulled in workflows. Otherwise
# each workflow that uses our base images would have to add the step below.
RUN git config --system --add safe.directory '*'

# Auto-configure tool families from {FAMILY}_VERSION env vars, then exec user command.
# Users can set HELM_VERSION=helmv4 to auto-select helmv4 as the active helm tool.
ENTRYPOINT ["ci-env-init"]
CMD ["/bin/bash"]
