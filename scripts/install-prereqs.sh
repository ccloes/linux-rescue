#!/usr/bin/env bash
# Installs what the lab needs: AWS CLI v2, ssh, curl.
# Supports macOS (Homebrew), Debian/Ubuntu/WSL (apt) and Fedora/RHEL/Amazon Linux (dnf). Safe to re-run.
set -euo pipefail
say() { printf '%s\n' "$*"; }
have() { command -v "$1" >/dev/null 2>&1; }
SUDO=""; [ "$(id -u)" -eq 0 ] || SUDO="sudo"

install_aws_linux() { # distro packages are often v1, so use the official download
  if [[ "$(aws --version 2>&1)" == aws-cli/2* ]]; then return 0; fi
  local arch tmp
  case "$(uname -m)" in x86_64) arch=x86_64 ;; aarch64 | arm64) arch=aarch64 ;; *) say "❌ Unsupported CPU: $(uname -m)"; exit 1 ;; esac
  tmp="$(mktemp -d)"
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-$arch.zip" -o "$tmp/awscli.zip"
  unzip -q "$tmp/awscli.zip" -d "$tmp"
  $SUDO "$tmp/aws/install" --update
  rm -rf "$tmp"
}

case "$(uname -s)" in
  Darwin)
    have brew || { say "❌ Install Homebrew from https://brew.sh, then run make prereqs again."; exit 1; }
    have aws || brew install awscli ;;
  Linux)
    if have apt-get; then
      $SUDO apt-get update -y
      $SUDO apt-get install -y curl unzip git make tar openssh-client ca-certificates
    elif have dnf; then
      $SUDO dnf install -y unzip git make tar openssh-clients
      have curl || $SUDO dnf install -y curl
    else say "❌ Unsupported Linux. Install by hand: AWS CLI v2, git, make, curl, unzip, ssh."; exit 1; fi
    install_aws_linux ;;
  *) say "❌ Unsupported system. On Windows, use WSL2 (see README)."; exit 1 ;;
esac
hash -r
aws --version
say "✅ Ready. Next: make setup"
