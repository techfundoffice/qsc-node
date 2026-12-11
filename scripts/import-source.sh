#!/usr/bin/env bash
# Materialises the QSC mainnet node source in this repository:
#   upstream theQRL sources at the pinned commits below + the QSC patch set in qsc-patches/.
# Run once by .github/workflows/import-source.yml (it commits the result and tags v1.0.0-mainnet).
set -euo pipefail
GO_QRL_COMMIT=f3864c46b3f94662c514105da1efaf3466394fae   # theQRL/go-qrl (Gqrl 0.3.3-stable)
QRYSM_COMMIT=4b66929ddec8e46a9053401533a8da29c70b9831    # theQRL/qrysm
ROOT="$(cd "$(dirname "$0")/.." && pwd)"; P="$ROOT/qsc-patches"; T="$(mktemp -d)"
cd "$T"
git clone -q https://github.com/theQRL/go-qrl.git && git -C go-qrl checkout -q "$GO_QRL_COMMIT"
git clone -q https://github.com/theQRL/qrysm.git  && git -C qrysm  checkout -q "$QRYSM_COMMIT"
git clone -q https://github.com/theQRL/go-qrllib.git
cd "$ROOT"
rm -rf go-qrl qrysm go-qrllib-v0.10.0-qsc go-qrllib-v0.11.0-qsc
mkdir go-qrl qrysm go-qrllib-v0.10.0-qsc go-qrllib-v0.11.0-qsc
git -C "$T/go-qrl" archive "$GO_QRL_COMMIT" | tar -x -C go-qrl
git -C "$T/qrysm"  archive "$QRYSM_COMMIT"  | tar -x -C qrysm
git -C "$T/go-qrllib" archive v0.10.0 | tar -x -C go-qrllib-v0.10.0-qsc
git -C "$T/go-qrllib" archive v0.11.0 | tar -x -C go-qrllib-v0.11.0-qsc
# QSC changes
(cd go-qrl && git apply --verbose "$P/go-qrl.diff" && cp "$P/go-qrl.go.sum" go.sum && cp "$P/go-qrl_qsc_kdf_bounds_test.go" accounts/keystore/qsc_kdf_bounds_test.go)
(cd qrysm  && git apply --verbose "$P/qrysm.diff"  && cp "$P/go.local.mod" "$P/go.local.sum" .)
(cd go-qrllib-v0.10.0-qsc && patch -p1 < "$P/qsc-up-05.patch")
(cd go-qrllib-v0.11.0-qsc && patch -p1 < "$P/qsc-up-05.patch")
# Upstream CI configs are not part of the node; drop nested .github dirs so this repo's own Actions stay clean.
rm -rf go-qrl/.github qrysm/.github go-qrllib-v0.10.0-qsc/.github go-qrllib-v0.11.0-qsc/.github
# Beacon genesis state (stored gzip+base64 so it could be committed as text)
base64 -d mainnet/genesis.ssz.gz.b64 | gunzip > mainnet/genesis.ssz
(cd mainnet && sha256sum -c SHA256SUMS)
rm -rf "$T"
echo "import complete"
