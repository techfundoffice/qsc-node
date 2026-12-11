#!/usr/bin/env bash
# Reproducible build of the QSC mainnet binaries (bit-identical to mainnet/BINARIES.sha256).
# Paths are embedded in Go binaries, so the source must live at /tmp/qsc-upgrade/src and the toolchain
# at /tmp/qsc-upgrade/tools/go (the paths used for the deployed build). Linux amd64, gcc for cgo.
set -euo pipefail
B=/tmp/qsc-upgrade
[ "$(cd "$(dirname "$0")/.." && pwd -P)" = "$B/src" ] || { echo "clone this repo to $B/src first: git clone --branch v1.0.0-mainnet https://github.com/techfundoffice/qsc-node $B/src"; exit 1; }
if [ ! -x "$B/tools/go/bin/go" ]; then
  mkdir -p "$B/tools"; curl -sSL -o "$B/go.tgz" https://go.dev/dl/go1.27.4.linux-amd64.tar.gz
  echo "7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840  $B/go.tgz" | sha256sum -c
  tar -C "$B/tools" -xzf "$B/go.tgz"; rm "$B/go.tgz"
fi
export PATH=$B/tools/go/bin:$PATH GOROOT=$B/tools/go GOMODCACHE=$B/gomod GOCACHE=$B/gocache GOTOOLCHAIN=local CGO_ENABLED=1 GOAMD64=v1 GOFLAGS=
mkdir -p $B/out
(cd $B/src/go-qrl && go build -o $B/out/gqrl ./cmd/gqrl)
(cd $B/src/qrysm  && go build -modfile=go.local.mod -tags=http2legacy -o $B/out/beacon-chain ./cmd/beacon-chain \
                  && go build -modfile=go.local.mod -tags=http2legacy -o $B/out/validator ./cmd/validator)
cd $B/out && sha256sum -c $B/src/mainnet/BINARIES.sha256
