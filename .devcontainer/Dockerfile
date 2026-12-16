# syntax=docker/dockerfile:1

# GitHub CLI, built from the source of the official release with one change:
# golang.org/x/net is raised from v0.63.0 to v0.64.0. The released gh 2.107.0
# binary (latest on 2026-12-16) contains x/net v0.63.0 with two High findings
# fixed in v0.64.0 (CVE-2026-97044, CVE-2026-97047). The audit gate fails on
# any High/Critical finding that has a fix, and gh's trunk already uses v0.64.0.
# Once a gh release ships x/net >= v0.64.0, return to GitHub's signed apt
# repository (see docs/maintenance.md) and drop this stage.
# The tag is checked against its commit, and go.sum (verified against the Go
# checksum database) pins every module.
FROM golang:1.27.5-trixie@sha256:0927a69e8e51ee2a7c8a9eebd81faf0dc9b363f3192a7e84f8c9b41635565f3c AS gh-build
ARG GH_VERSION=2.107.0
ARG GH_COMMIT=402901daf95f1035868ff9b3ca73ed4e5a9c9e5c
ARG GH_XNET_VERSION=v0.64.0
# Optional CA bundle for managed build proxies; never persisted in an image layer.
RUN --mount=type=secret,id=proxy_ca,mode=0444 \
    set -eu; \
    if [ -f /run/secrets/proxy_ca ]; then \
      export SSL_CERT_FILE=/run/secrets/proxy_ca GIT_SSL_CAINFO=/run/secrets/proxy_ca; \
    fi; \
    git clone --quiet --depth 1 --branch "v$GH_VERSION" https://github.com/cli/cli /src/gh \
    && cd /src/gh \
    && test "$(git rev-parse HEAD)" = "$GH_COMMIT" \
    && go get "golang.org/x/net@$GH_XNET_VERSION" \
    && go mod tidy \
    && test "$(git diff --name-only | tr '\n' ' ')" = "go.mod go.sum " \
    && CGO_ENABLED=0 go build -trimpath \
        -ldflags "-s -w -X github.com/cli/cli/v2/internal/build.Version=$GH_VERSION" \
        -o /out/gh ./cmd/gh \
    && /out/gh --version \
    && go version -m /out/gh | grep -Eq "golang.org/x/net[[:space:]]+$GH_XNET_VERSION[[:space:]]"

FROM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0

ARG USERNAME=vscode
ARG USER_UID=1000
ARG USER_GID=$USER_UID

# C.UTF-8 ships with glibc, so Japanese text (file names, git output) is shown
# without the locales package.
ENV LANG=C.UTF-8 \
    LESSCHARSET=utf-8

# Optional CA bundle for managed build proxies; never persisted in an image layer.
# mode=0444 lets apt's unprivileged _apt fetcher read it during this RUN only.
# Packages: the C++ toolchain and libraries; basic tools for Git, GitHub and
# the terminal (openssh-client, less, nano, jq, bash-completion, tzdata);
# native libraries that the Live Share agent loads (libicu76, libkrb5-3,
# libgssapi-krb5-2, zlib1g; libssl3t64 and libstdc++6 come with the toolchain),
# listed so that they stay even when no other package needs them.
# GoogleTest is installed once, from Debian's security-maintained package set.
# No pip into the system interpreter and no second source installation.
RUN --mount=type=secret,id=proxy_ca,mode=0444 \
    set -eu; \
    if [ -f /run/secrets/proxy_ca ]; then \
      export SSL_CERT_FILE=/run/secrets/proxy_ca; \
      printf 'Acquire::https::CaInfo "/run/secrets/proxy_ca";\n' > /etc/apt/apt.conf.d/99-build-ca; \
    fi; \
    apt-get update && apt-get upgrade -y && apt-get install -y --no-install-recommends \
      ca-certificates sudo build-essential gdb cmake ninja-build \
      clang clang-format clang-tidy git cppcheck \
      libssl-dev libgtest-dev libboost-dev curl pkg-config \
      openssh-client less nano jq bash-completion tzdata \
      libicu76 libkrb5-3 libgssapi-krb5-2 zlib1g \
    && rm -rf /var/lib/apt/lists/* /etc/apt/apt.conf.d/99-build-ca

COPY --from=gh-build /out/gh /usr/local/bin/gh
RUN gh completion -s bash > /usr/share/bash-completion/completions/gh

COPY --chmod=644 shell/gitconfig /etc/gitconfig
COPY --chmod=644 shell/bashrc /etc/devcontainer/bashrc
# github.com host keys: no trust-on-first-use prompt, and no silent acceptance
# of another key. Keys of other hosts go to the user's ~/.ssh/known_hosts.
COPY --chmod=644 ssh/ssh_known_hosts /etc/ssh/ssh_known_hosts

# /commandhistory is the mount point of the shell-history volume. A new named
# volume copies this directory's mode. It is world-writable with the sticky bit
# (like /tmp) because Dev Containers may change the user's UID to match the
# host, and that change only re-owns the home directory.
# gitconfig-ssh is /etc/gitconfig without the rule that turns github.com SSH
# remotes into HTTPS; GIT_CONFIG_SYSTEM can point to it to keep SSH.
# COPY --chmod also applies to the directory it creates, hence the chmod.
RUN groupadd --gid "$USER_GID" "$USERNAME" \
    && useradd --uid "$USER_UID" --gid "$USER_GID" -m -s /bin/bash "$USERNAME" \
    && echo "$USERNAME ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/"$USERNAME" \
    && chmod 0440 /etc/sudoers.d/"$USERNAME" \
    && printf '\n# Dev Container shell additions (history volume, git aliases).\n[ -r /etc/devcontainer/bashrc ] && . /etc/devcontainer/bashrc\n' >> /home/"$USERNAME"/.bashrc \
    && install -d -m 1777 /commandhistory \
    && chmod 755 /etc/devcontainer \
    && cp /etc/gitconfig /etc/devcontainer/gitconfig-ssh \
    && git config --file /etc/devcontainer/gitconfig-ssh --remove-section url.https://github.com/
USER $USERNAME
