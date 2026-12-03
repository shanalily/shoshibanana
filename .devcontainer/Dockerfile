# Contributor environment for this Jekyll blog plus the Herdr and Pi terminal tools.
# Base: the same pinned official Ruby 3.3 image used by script/docker (Ruby 3.3.14,
# Debian bookworm). Bump it together with .ruby-version, Gemfile, script/docker and
# the CI workflow. Docker image builds never receive credentials.
FROM ruby:3.3-bookworm@sha256:e2bd2e75c5543d79ce392526f3b53ebae08d7004449771fac54d4303ab1ec22d

# Pinned tool versions. Every download is verified against a SHA-256 below.
ARG BUNDLER_VERSION=2.6.9
ARG NODE_VERSION=22.23.5
ARG NODE_SHA256_AMD64=cdeb8670a0c81f51b4dc4ac61919f9b1ad917b304bf8221eb939570663d240f8
ARG NODE_SHA256_ARM64=2babb9eb5264860d540849f4b064a6fbdebcdc323657d9d382ce23d313fd5e09
ARG HERDR_VERSION=0.9.5
ARG HERDR_SHA256_AMD64=14d9e8bc8b4a9e0118d77c32266f76d461f09b40342eb23752960bd89f59929d
ARG HERDR_SHA256_ARM64=17d7536f2da50859523680ef279dffcac8e4a235f4e46fe8da6c2ec44141897c
ARG HERDR_LICENSE_SHA256=c71d239df91726fc519c6eb72d318ec65820627232b2f796219e87dcf35d0ab4

# A few small extras on top of the base image's build tools, git and curl:
# ripgrep is used by coding agents; less/procps are terminal conveniences.
RUN apt-get update \
    && apt-get install -y --no-install-recommends less procps ripgrep \
    && rm -rf /var/lib/apt/lists/*

# Ruby: the lockfile records Bundler 2.6.9, newer than the one bundled with Ruby 3.3.
RUN gem install bundler -v "${BUNDLER_VERSION}" --no-document

# Node.js 22 LTS (Pi requires >= 22.19; the tag filter test runs under Node 22).
RUN set -eux; \
    case "$(dpkg --print-architecture)" in \
      amd64) node_arch=x64;   node_sha="${NODE_SHA256_AMD64}" ;; \
      arm64) node_arch=arm64; node_sha="${NODE_SHA256_ARM64}" ;; \
      *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac; \
    file="node-v${NODE_VERSION}-linux-${node_arch}.tar.xz"; \
    curl -fsSLO "https://nodejs.org/dist/v${NODE_VERSION}/${file}"; \
    echo "${node_sha}  ${file}" | sha256sum -c -; \
    tar -xJf "${file}" -C /usr/local --strip-components=1 --no-same-owner; \
    mkdir -p /usr/local/share/doc/node; \
    mv /usr/local/LICENSE /usr/local/CHANGELOG.md /usr/local/README.md /usr/local/share/doc/node/; \
    rm "${file}"

# Herdr: official release binary (Apache-2.0); the license text is kept with it.
RUN set -eux; \
    case "$(dpkg --print-architecture)" in \
      amd64) herdr_arch=x86_64;  herdr_sha="${HERDR_SHA256_AMD64}" ;; \
      arm64) herdr_arch=aarch64; herdr_sha="${HERDR_SHA256_ARM64}" ;; \
      *) echo "unsupported architecture" >&2; exit 1 ;; \
    esac; \
    base="https://github.com/herdrdev/herdr"; \
    curl -fsSLo /usr/local/bin/herdr "${base}/releases/download/v${HERDR_VERSION}/herdr-linux-${herdr_arch}"; \
    echo "${herdr_sha}  /usr/local/bin/herdr" | sha256sum -c -; \
    chmod 0755 /usr/local/bin/herdr; \
    mkdir -p /usr/local/share/doc/herdr; \
    curl -fsSLo /usr/local/share/doc/herdr/LICENSE "${base}/raw/v${HERDR_VERSION}/LICENSE"; \
    echo "${HERDR_LICENSE_SHA256}  /usr/local/share/doc/herdr/LICENSE" | sha256sum -c -

# Pi: official npm package. pi/package.json pins the exact version and
# pi/package-lock.json pins (with integrity hashes) its whole dependency tree.
# Pi needs no dependency lifecycle scripts. No credentials or settings are written
# at build time; the first run creates ~/.pi/agent in the developer's home.
COPY pi/package.json pi/package-lock.json /opt/pi/
RUN cd /opt/pi \
    && npm ci --ignore-scripts --omit=dev --no-audit --no-fund \
    && ln -s /opt/pi/node_modules/.bin/pi /usr/local/bin/pi \
    && npm cache clean --force

# Ordinary non-root developer user. Codespaces and the devcontainer CLI remap its
# UID to match the mounted workspace when needed.
RUN useradd --create-home --shell /bin/bash --uid 1000 vscode
USER vscode
WORKDIR /home/vscode
ENV LANG=C.UTF-8
