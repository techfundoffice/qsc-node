# qsc-node: Quantum Solution Coin (QSC) mainnet node and validator source

QSC is a post-quantum proof-of-stake L1 forked from **QRL 2.0 (Project Zond)**. Accounts and transactions are signed only with
**ML-DSA-87** (FIPS 204); the QRVM (EVM-style) has precompiles for ML-DSA-87 verify (0x03) and XMSS verify (0x07).

| Item | Value |
|---|---|
| Network | Quantum Solution Coin Mainnet (beacon `CONFIG_NAME: quantum-solution-coin-mainnet`) |
| Chain ID / network ID | **7217** (0x1c31) |
| Execution genesis hash | `0xe80f03c82f12b12bd97fb061b64cf63f5f95c545fda1f8692a33cab3220191fc` |
| Genesis time | 1796431741 (2026-12-05 00:49:01 UTC) |
| Slots | 12 s, 128 slots per epoch |
| Genesis validators | 16 × 40,000 QSC, all operated by the QSC team (single operator) |
| Public RPC | `POST https://quantum-solution-coin-explorer.webmaster-bc8.workers.dev/rpc/mainnet` |

## Source (full trees, pinned commits)
The QSC node and validator source lives on public forks of the upstream QRL repositories, one QSC commit on top of the
pinned upstream commit. `git diff <upstream>..<qsc>` shows every QSC change.

| Component | QSC commit (full source tree) | Upstream base |
|---|---|---|
| Execution client `gqrl` | [techfundoffice/go-qrl@af2eb1cd](https://github.com/techfundoffice/go-qrl/tree/af2eb1cd4e4989ba304279e45d661f2649ca60d1) (branch `qsc-mainnet`) | theQRL/go-qrl `f3864c46b3f94662c514105da1efaf3466394fae` |
| Consensus `beacon-chain` + `validator` | [techfundoffice/qrysm@dbf7767e](https://github.com/techfundoffice/qrysm/tree/dbf7767ebba5d63511922d849a24b80574df5e76) (branch `qsc-mainnet`) | theQRL/qrysm `4b66929ddec8e46a9053401533a8da29c70b9831` |
| go-qrllib for gqrl | [techfundoffice/go-qrllib@276aa9f6](https://github.com/techfundoffice/go-qrllib/tree/276aa9f6404af0e07ad29f0de6c35ea6bf9a72e1) (branch `qsc-v0.10.0`) | theQRL/go-qrllib v0.10.0 |
| go-qrllib for qrysm | [techfundoffice/go-qrllib@0686d360](https://github.com/techfundoffice/go-qrllib/tree/0686d360c1d8a202e360342c8807621f7f94c645) (branch `qsc-v0.11.0`) | theQRL/go-qrllib v0.11.0 |

Compare views: [go-qrl](https://github.com/techfundoffice/go-qrl/compare/f3864c46b3f94662c514105da1efaf3466394fae...af2eb1cd4e4989ba304279e45d661f2649ca60d1) ·
[qrysm](https://github.com/techfundoffice/qrysm/compare/4b66929ddec8e46a9053401533a8da29c70b9831...dbf7767ebba5d63511922d849a24b80574df5e76)

## What is in this repository
| Path | Content |
|---|---|
| `mainnet/genesis.json` | Execution genesis (chain config `{"chainId":7217}`) |
| `mainnet/config.yaml`, `mainnet/genesis.ssz.gz.b64` | Beacon chain config; beacon genesis state (gzip+base64; `base64 -d mainnet/genesis.ssz.gz.b64 \| gunzip > genesis.ssz`) |
| `mainnet/SHA256SUMS`, `mainnet/BINARIES.sha256` | Hashes of the network files and of the deployed binaries |
| `qsc-patches/` | The same QSC changes as plain patches against upstream |
| `scripts/build.sh` | Reproducible build from the fork commits above; checks the result against `mainnet/BINARIES.sha256` |
| `scripts/import-source.sh` | Alternative: rebuilds the source trees from upstream + `qsc-patches/` |

## What QSC changed vs QRL 2.0
QSC mainnet consensus and signature code is upstream QRL. The QSC differences are:
1. **Network parameters**: own genesis, chain ID 7217, own beacon config and genesis validator set (`mainnet/`).
2. **QSC-UP-03** (`go-qrl/accounts/keystore/passphrase.go`): bounds-checks Argon2id KDF parameters and types in keystore files
   (prevented panics / memory exhaustion on crafted keystores). Test: `accounts/keystore/qsc_kdf_bounds_test.go`.
3. **QSC-UP-04** (`qrysm/pkg/go-qrl-wallet-encryptor-keystore/decrypt.go`): the same hardening for validator keystores.
4. **QSC-UP-01 / QSC-UP-02**: dependency upgrades (gorilla/websocket, golang.org/x/*, gRPC 1.85.0, quic-go 0.60.0,
   webtransport-go 0.11.1, pion/dtls v3 3.1.14, pion/stun v3 3.1.5) in `go-qrl/go.mod` and `qrysm/go.local.mod`.
5. **QSC-UP-05** (`go-qrllib-*/legacywallet/xmss/wallet.go`): stricter XMSS verify. Not linked into these three binaries.

No consensus, state, fork-choice, SSZ/RLP or signature-verification code differs from upstream.

## Where ML-DSA-87 is enforced (upstream code, unchanged)
- `go-qrl/core/types/transaction_signing.go` `ZondSigner.Sender` (L145-179): only `wallettype.ML_DSA_87` is accepted; any other scheme is rejected.
- `go-qrl/core/types/transaction.go` `decodeTyped`: only type `0x02` transactions decode; there is no legacy/ECDSA transaction type.
- `go-qrl/core/state_processor.go`: block processing always uses `NewZondSigner`.
- `go-qrl/core/vm/contracts.go`: precompile set has no `ecrecover`.

## Build (reproducible)
Linux amd64 with gcc (cgo). Go binaries embed source paths and VCS info, so the script builds at the deployed paths
(`/tmp/qsc-upgrade`) with Go 1.27.4, HEAD at the upstream base commit and the working tree at the QSC commit:
```bash
git clone https://github.com/techfundoffice/qsc-node && bash qsc-node/scripts/build.sh
```
Expected (`mainnet/BINARIES.sha256`):
```
16ee810a6a598c4ca78bc7755d737c7fa464e23d6d406acc9df43d9238d4bf28  gqrl
ebfe50d13f5fd44f67651ce6bf49b28c1210dd7d89f062e02995ef1ba8edba4f  beacon-chain
e6ddd66b272d27cc5098347b5a135e5b0033cdb9f5b9da64e69afe20937b7f8c  validator
```
Any path works for a normal (non-bit-identical) build: clone the forks side by side as `go-qrl/`, `qrysm/`, `go-qrllib-v0.10.0-qsc/` and `go-qrllib-v0.11.0-qsc/` (the `replace` paths), then `cd go-qrl && go build ./cmd/gqrl`;
`cd qrysm && go build -modfile=go.local.mod -tags=http2legacy ./cmd/beacon-chain ./cmd/validator`.

Run a node: `gqrl init --datadir DATA mainnet/genesis.json` (prints genesis hash `e80f03..0191fc`), then `gqrl --networkid 7217 ...`
and `beacon-chain --chain-config-file=mainnet/config.yaml --genesis-state=mainnet/genesis.ssz ...`.

## Status (honest)
Single operator (QSC team) runs all 16 genesis validators. Internal security review only; **no third-party audit**.
wQSC on Base is a custodial bridge operated by the QSC team.

## License and attribution
This is a fork of the Quantum Resistant Ledger (QRL) software by The QRL Contributors: go-qrl (LGPL-3.0 library code,
GPL-3.0 `cmd/`), qrysm (GPL-3.0), go-qrllib (MIT). go-qrl itself derives from go-ethereum and qrysm from Prysm. Upstream license
files and copyright notices are kept in each fork (`go-qrl/COPYING`, `go-qrl/COPYING.LESSER`, `qrysm/LICENSE.md`,
`go-qrllib-*/LICENSE`). QSC changes are released under GPL-3.0 (see `LICENSE`). QSC is not affiliated with or endorsed by the QRL Foundation.
