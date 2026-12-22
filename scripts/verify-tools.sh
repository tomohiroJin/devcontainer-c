#!/usr/bin/env bash
# Checks the tools and settings that the Dev Container adds for Git, GitHub and
# Live Share. Run inside the container (manually or by CI) from the repository root.
set -euo pipefail

fail() {
  printf 'verify-tools: %s\n' "$*" >&2
  exit 1
}

test "$(id -un)" = vscode || fail "the user is $(id -un), not vscode"

for tool in git gh ssh ssh-keygen curl less nano jq; do
  command -v "$tool" > /dev/null || fail "$tool is missing"
done
git --version
gh_version_line=$(gh --version | sed -n '1p')
printf '%s\n' "$gh_version_line"
ssh -V
# gh comes unpinned from GitHub's apt repository. 2.108.0 is the first release
# with golang.org/x/net v0.64.0 (see docs/maintenance.md); later releases pass.
gh_version=$(sed -n 's/^gh version \([0-9][0-9.]*\) .*/\1/p' <<< "$gh_version_line")
test -n "$gh_version" || fail "cannot read the gh version from: $gh_version_line"
dpkg --compare-versions "$gh_version" ge 2.108.0 || fail "gh $gh_version is older than 2.108.0"
test -r /usr/share/bash-completion/bash_completion || fail "bash-completion is missing"
test -s /usr/share/bash-completion/completions/gh || fail "gh completion is missing"
# Loading the completion file registers a completion function for gh.
bash -c '. /usr/share/bash-completion/completions/gh && complete -p gh' \
  || fail "gh completion does not load"
# Only the SSH client is installed; the sshd CVEs recorded in
# docs/security-status.md rely on this.
test ! -e /usr/sbin/sshd || fail "sshd must not be installed"

# The apt signing key in the image is the reviewed one.
expected_key=$(awk '{print $1}' .devcontainer/apt/SHA256SUMS)
actual_key=$(sha256sum /usr/share/keyrings/githubcli-archive-keyring.gpg | awk '{print $1}')
test "$actual_key" = "$expected_key" || fail "unexpected GitHub CLI keyring $actual_key"

# Git reads the system defaults from /etc/gitconfig.
test "$(git config --system --show-origin init.defaultBranch)" = "$(printf 'file:/etc/gitconfig\tmain')" \
  || fail "git does not read /etc/gitconfig"
test "$(git config --system core.quotepath)" = false || fail "core.quotepath is not false"
test "$(git ls-remote --get-url git@github.com:owner/repo.git)" = https://github.com/owner/repo.git \
  || fail "github.com SSH URLs are not rewritten to HTTPS"
test "$(GIT_CONFIG_SYSTEM=/etc/devcontainer/gitconfig-ssh git ls-remote --get-url git@github.com:owner/repo.git)" \
  = git@github.com:owner/repo.git || fail "gitconfig-ssh still rewrites SSH URLs"

# github.com host keys: exactly the three published fingerprints.
fingerprints=$(ssh-keygen -lf /etc/ssh/ssh_known_hosts)
printf '%s\n' "$fingerprints"
for fingerprint in \
  'SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU' \
  'SHA256:p2QAMXNIC1TJYWeIOttrVc98/R1BUFWu3/LiyKgUfQM' \
  'SHA256:uNiVztksCsDhcc0u9e8BujQXVUpKZIDTMczCvj3tD2s'; do
  grep -qF "$fingerprint" <<< "$fingerprints" || fail "missing github.com key $fingerprint"
done
test "$(wc -l <<< "$fingerprints")" = 3 || fail "unexpected keys in /etc/ssh/ssh_known_hosts"

# Interactive shells keep their history in /commandhistory.
test -d /commandhistory && test -w /commandhistory || fail "/commandhistory is not writable"
histfile=$(bash -ic 'printf "%s" "$HISTFILE"' 2> /dev/null)
case "$histfile" in
  /commandhistory/.bash_history*) ;;
  *) fail "interactive bash uses HISTFILE=$histfile" ;;
esac

# Native libraries of the Live Share agent.
libraries=$(/sbin/ldconfig -p)
for library in libssl.so.3 libcrypto.so.3 libgssapi_krb5.so.2 libkrb5.so.3 libz.so.1 \
  libicuuc.so.76 libicui18n.so.76 libstdc++.so.6; do
  grep -qF "$library " <<< "$libraries" || fail "$library is missing"
done

echo "verify-tools: OK"
