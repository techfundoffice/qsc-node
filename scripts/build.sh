#!/usr/bin/env bash
# Reproducible build of the QSC mainnet binaries, bit-identical to mainnet/BINARIES.sha256.
# Source = the QSC commits on the techfundoffice forks (full trees, GPL-3.0):
#   go-qrl    qsc-mainnet af2eb1cd4e4989ba304279e45d661f2649ca60d1  (upstream base f3864c46b3f94662c514105da1efaf3466394fae)
#   qrysm     qsc-mainnet dbf7767ebba5d63511922d849a24b80574df5e76  (upstream base 4b66929ddec8e46a9053401533a8da29c70b9831)
#   go-qrllib qsc-v0.10.0 276aa9f6404af0e07ad29f0de6c35ea6bf9a72e1, qsc-v0.11.0 0686d360c1d8a202e360342c8807621f7f94c645
# The deployed binaries were built from a working tree at the upstream base commit with the QSC changes applied
# (Go build info: vcs.revision=<upstream base>, vcs.modified=true), and Go embeds source paths, so this script
# recreates exactly that: same paths (/tmp/qsc-upgrade), same Go (1.27.4), HEAD at the base commit, tree = QSC commit.
# Linux amd64 with gcc (cgo). Usage: bash scripts/build.sh
set -euo pipefail
B=/tmp/qsc-upgrade; S=$B/src
GO_QRL_QSC=af2eb1cd4e4989ba304279e45d661f2649ca60d1; GO_QRL_BASE=f3864c46b3f94662c514105da1efaf3466394fae
QRYSM_QSC=dbf7767ebba5d63511922d849a24b80574df5e76;  QRYSM_BASE=4b66929ddec8e46a9053401533a8da29c70b9831
LIB10=276aa9f6404af0e07ad29f0de6c35ea6bf9a72e1; LIB11=0686d360c1d8a202e360342c8807621f7f94c645
HASHES="$(cd "$(dirname "$0")/.." && pwd)/mainnet/BINARIES.sha256"
[ -e "$S" ] && { echo "$S exists; move it away first"; exit 1; }
mkdir -p $S $B/tools $B/out
if [ ! -x "$B/tools/go/bin/go" ]; then
  curl -sSL -o "$B/go.tgz" https://go.dev/dl/go1.27.4.linux-amd64.tar.gz
  echo "7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840  $B/go.tgz" | sha256sum -c
  tar -C "$B/tools" -xzf "$B/go.tgz"; rm "$B/go.tgz"
fi
cd $S
git clone -q https://github.com/techfundoffice/go-qrl.git && (cd go-qrl && git checkout -q $GO_QRL_BASE && git restore --source=$GO_QRL_QSC --worktree -- . )
git clone -q https://github.com/techfundoffice/qrysm.git  && (cd qrysm  && git checkout -q $QRYSM_BASE  && git restore --source=$QRYSM_QSC  --worktree -- . )
git clone -q https://github.com/techfundoffice/go-qrllib.git lib
mkdir go-qrllib-v0.10.0-qsc go-qrllib-v0.11.0-qsc
git -C lib archive $LIB10 | tar -x -C go-qrllib-v0.10.0-qsc; git -C lib archive $LIB11 | tar -x -C go-qrllib-v0.11.0-qsc; rm -rf lib
export PATH=$B/tools/go/bin:$PATH GOROOT=$B/tools/go GOMODCACHE=$B/gomod GOCACHE=$B/gocache GOTOOLCHAIN=local CGO_ENABLED=1 GOAMD64=v1 GOFLAGS=
(cd $S/go-qrl && go build -o $B/out/gqrl ./cmd/gqrl)
(cd $S/qrysm  && go build -modfile=go.local.mod -tags=http2legacy -o $B/out/beacon-chain ./cmd/beacon-chain \
              && go build -modfile=go.local.mod -tags=http2legacy -o $B/out/validator ./cmd/validator)
cd $B/out && sha256sum -c "$HASHES"
