FROM ubuntu:24.04

# hadolint ignore=DL3009
RUN apt-get update && \
  DEBIAN_FRONTEND=noninteractive apt-get install --no-install-recommends --yes -- \
  make \
  rsync \
  git \
  sudo \
  curl \
  jq \
  ca-certificates \
  python3-venv \
  pcp

COPY --from=mikefarah/yq:latest /usr/bin/yq /usr/local/bin/yq

WORKDIR /srv
COPY . /srv

# hadolint ignore=SC2114
RUN PYTHONPYCACHEPREFIX=/tmp ./main.sh localhost && \
  apt-get clean && \
  rm -rf -- /srv/* /var/lib/apt/lists/* /var/tmp/* /tmp/* /root/.cache/initd/* /root/.cache/pip/*

WORKDIR /root
ENV TERM=xterm-256color \
  ISOCP_USE_FILE=1
# ENTRYPOINT ["/usr/bin/zsh", "-l"]
