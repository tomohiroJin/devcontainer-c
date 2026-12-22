# syntax=docker/dockerfile:1
FROM debian:trixie-slim@sha256:8aa5a7bf5a1955bddbe7d74fcdd0b91ab30e74362a8b73af672b0481b35b44a0

ARG USERNAME=vscode
ARG USER_UID=1000
ARG USER_GID=$USER_UID

# C.UTF-8 ships with glibc, so Japanese text (file names, git output) is shown
# without the locales package.
ENV LANG=C.UTF-8 \
    LESSCHARSET=utf-8

# The GitHub CLI comes from GitHub's own apt repository because Debian's gh is
# far behind. apt accepts that repository only when it is signed with this key.
# The key file is committed (source:
# https://cli.github.com/packages/githubcli-archive-keyring.gpg) and CI checks
# its SHA-256 against .devcontainer/apt/SHA256SUMS. The package also installs
# gh's bash completion (/usr/share/bash-completion/completions/gh).
# gh is not pinned: the latest release is installed, and CI checks that it is
# at least 2.108.0, the first release with golang.org/x/net v0.64.0 (from
# 2026-12-17 to 2026-12-22, gh 2.107.0 was built from source for that fix).
COPY --chmod=644 apt/githubcli-archive-keyring.gpg /usr/share/keyrings/githubcli-archive-keyring.gpg

# Optional CA bundle for managed build proxies; never persisted in an image layer.
# mode=0444 lets apt's unprivileged _apt fetcher read it during this RUN only.
# The slim base has no CA certificates, so ca-certificates is installed before
# the HTTPS repository of the GitHub CLI is added.
# Packages: the C++ toolchain and libraries; basic tools for Git, GitHub and
# the terminal (gh, openssh-client, less, nano, jq, bash-completion, tzdata);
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
    apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
      > /etc/apt/sources.list.d/github-cli.list \
    && apt-get update && apt-get upgrade -y && apt-get install -y --no-install-recommends \
      ca-certificates sudo build-essential gdb cmake ninja-build \
      clang clang-format clang-tidy git cppcheck \
      libssl-dev libgtest-dev libboost-dev curl pkg-config \
      gh openssh-client less nano jq bash-completion tzdata \
      libicu76 libkrb5-3 libgssapi-krb5-2 zlib1g \
    && rm -rf /var/lib/apt/lists/* /etc/apt/apt.conf.d/99-build-ca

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
