# The "laptop" side of the lab: everything you need to build, reach and check your server.
# Your AWS keys are never part of this image. They stay in .env, in your own copy of the repo.
FROM ubuntu:24.04

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash-completion ca-certificates curl git groff-base less make nano openssh-client unzip \
 && rm -rf /var/lib/apt/lists/*

# The official AWS CLI v2, for Intel/AMD and ARM (Apple silicon) computers
RUN curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" -o /tmp/awscli.zip \
 && unzip -q /tmp/awscli.zip -d /tmp \
 && /tmp/aws/install \
 && rm -rf /tmp/aws /tmp/awscli.zip

# A normal user, not root. The repo is mounted from your computer, so git must be told to trust it.
RUN userdel -r ubuntu \
 && useradd --create-home --uid 1000 --shell /bin/bash student \
 && git config --system --add safe.directory /workspace

USER student
WORKDIR /workspace
