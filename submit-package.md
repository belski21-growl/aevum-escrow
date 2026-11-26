# AevumEscrow — DoraHacks Submit Package
Aevum Builder Challenge #1 (QDay) — Track: Invoice Payments
Team: Solo — Belski Raizo (Indonesia)
Prepared: 26 Nov 2026. All facts verified live 26 Nov 2026.
Updated: 26 Nov ~23:45 WIB — E2E 2-wallet (escrow #2), video v3, GitHub Pages live.
Status: DRAFT — submit only after the user reviews this package and says go.
Video note: the YouTube link below is v1 (one wallet). Video v3 (two wallets)
exists as a file (`video/aevum-escrow-demo-v3.mp4`, verified 82.7 s) — upload it
after the user OKs v3, then replace the YouTube link in this package.

## One-line pitch
Invoice escrow on the Aevum Testnet: a payer locks tUSD8 for a payee, the payee marks delivery, the payer releases — trust enforced by code, not by promises.

## Problem
Freelancers and small businesses that invoice on-chain have no neutral middle ground: pay up front and risk non-delivery, or deliver first and risk non-payment.

## Solution
AevumEscrow is the middle ground. Funds sit in a contract neither side controls alone and move only on the agreed transitions. The whole flow is four transactions, readable by anyone on the explorer. No owner, no fees, no upgradeability — deliberately small (125 lines).

## How it works
1. **Approve** — payer approves tUSD8 for the escrow contract.
2. **Create** — payer calls `createEscrow(payee, amount, deadline, memo)`; funds lock (state FUNDED).
3. **Deliver** — payee calls `markDelivered()` (state DELIVERED).
4. **Release** — payer calls `release()`; funds go to the payee (state RELEASED).
   If the deadline passes without delivery, the payer calls `refund()` and funds return (state REFUNDED).
Events on every transition: `EscrowCreated`, `Delivered`, `Released`, `Refunded`.
Guards: OpenZeppelin `SafeERC20` + `ReentrancyGuard`; wrong caller / wrong state / zero amount / past deadline all revert with custom errors.

## Architecture & technologies
- Contract: `contracts/AevumEscrow.sol` — Solidity 0.8.24, Foundry 1.9.0.
- Tests: `test/AevumEscrow.t.sol` — **18 passed / 0 failed / 0 skipped** (`forge test`, re-run + verified 26 Nov ~22:40). Happy path + all reverts (early release, double release, refund before deadline, refund after delivery, double refund, double deliver, wrong caller, amount 0, past deadline, zero payee, insufficient approval, zero token constructor).
- Demo scripts: `scripts/demo-flow.mjs` (viem 2.58.7) + `scripts/check-state.mjs` (read-only, no key).
- UI: `ui/index.html` + `ui/config.js` — 1-page UI, MetaMask connect, add/switch chain 44005, create / deliver / release / refund, read state. Ethers.js 6.13.0 via CDN.
- Dependencies (OSV.dev checked 26 Nov 2026, zero known vulnerabilities for the pinned versions): OpenZeppelin Contracts 5.7.0 (MIT), viem 2.58.7 (MIT), ethers.js 6.13.0 (MIT), Foundry 1.9.0.
- License: MIT.

## Live evidence (Aevum Testnet, chain 44005)
| Item | Value |
| --- | --- |
| Repo (public) | https://github.com/belski21-growl/aevum-escrow |
| Demo video v1 (82.7 s, Public, YouTube) | https://youtu.be/T-o2YSOCnu8 |
| Demo video v3 (82.7 s, two wallets, file — upload after user OK) | `video/aevum-escrow-demo-v3.mp4` in the repo |
| Live UI (GitHub Pages) | https://belski21-growl.github.io/aevum-escrow/ui/ |
| Contract: AevumEscrow | `0x55b9460db2a22a9fA70A8cBe2c665804167A42e5` |
| Explorer — contract | https://explorer-test.qday.info/address/0x55b9460db2a22a9fA70A8cBe2c665804167A42e5 |
| Deploy tx | `0xf49e19a899d2f76df102e8d3c39714f5626f271fc70042955d1c218bf334fcca` |
| Token: tUSD8 (ERC-20, 6 decimals) | `0x456569838f1d43009A91ebA4263147Afd7233483` |
| RPC | https://rpc-test.qday.info |
| Explorer base | https://explorer-test.qday.info |

Live E2E flow — escrow #2, 1 tUSD8, TWO SEPARATE WALLETS (the flow shown in
video v3; payer `0x8F3E…` funds, payee `0x363BB8fFb770ce36d31b2a5A7E595f3e952D7952`
delivers, payer releases; read-back: state RELEASED, nextId 3, payee tUSD8 = 1,
payer tUSD8 = 4):
| Step | Tx | Block |
| --- | --- | --- |
| Approve tUSD8 (payer) | `0x54a1c103cdf01ca273f9718bb6f42cc87e50078d15bc99b281a9b79216abb9a6` | 4187894 |
| Create escrow (payer) | `0xf569967613145f66b7ad8aec1082465fbdb19a6ea3f2931790d68fc8ec2e1700` | 4187903 |
| Mark delivered (payee) | `0x9c7519fe84038c3c46df5c243f5dcdab8c9070f417b1f535e7a7cb435aeaac18` | 4187920 |
| Release (payer) | `0x5493eb763adfdeae2f095e2c7509bef01bd992887dc676ca76b15c814a04ffaa` | 4187938 |

Tx explorer links follow the same pattern as the verified contract page: `https://explorer-test.qday.info/tx/<hash>`. (Contract page verified to open 26 Nov ~23:24; tx pages use the identical Blockscout pattern.)

Earlier E2E runs (single wallet, all FUNDED → DELIVERED → RELEASED, verified by
independent read-back): escrow #0 on 26 Nov ~22:51; escrow #1 on 26 Nov ~22:54
(the flow shown in video v1; read-back: state RELEASED, nextId 2).

## Live deployment
- Working demo: video v3 (file, upload after user OK) shows the full two-wallet live flow on testnet with real tx hashes. Video v1 (YouTube link above) shows the same flow with one wallet.
- Live UI: https://belski21-growl.github.io/aevum-escrow/ui/ (GitHub Pages, branch master, path root; status `built`; `ui/` returns HTTP 200, 7,227 bytes, identical to the repo file; `ui/config.js` returns HTTP 200 and contains the deployed contract address — all verified 26 Nov ~23:42 WIB). No UI code changes were needed for Pages (relative paths already).
- Remaining UI test (needs a live browser + MetaMask — parent/user hands, NOT yet done): open the Pages URL → Connect → add/switch to Aevum Testnet (44005) → read balances + escrow state → create / deliver / release / refund with a funded test wallet. Until that runs, the UI is verified served + correct, but its click flow is UNTESTED in a live browser.
- Reproduce: `forge test` (18/18, no key, no network) → `node scripts/check-state.mjs <wallet> <escrow-id>` (read-only) → deploy + E2E exact commands in `DEPLOY.md`.

## Built in the window
All core code was written during the build window (16 Nov – 11 Dec 2026): contract, tests, scripts, UI, docs. Standard libraries only (OpenZeppelin, viem, ethers, Foundry). No pre-built project reused as the core.

## Honest notes (stated in the video and README)
- RESOLVED 26 Nov ~23:30 — two-wallet settlement PROVEN: escrow #2 ran with two separate wallets (payer funds, payee delivers, payer releases — 4 tx above). The one-wallet caveat from video v1 no longer applies to v3. (The first two E2E runs used one wallet; the video v3 VO says two wallets.)
- RESOLVED (serving) 26 Nov ~23:42 — the UI is LIVE on GitHub Pages (URL above, HTTP 200 verified). Remaining: the MetaMask click flow in a live browser is still UNTESTED (steps listed under Live deployment).
- STILL OPEN — the web faucet was PAUSED + EMPTY when the deploy wallet was funded (verified 26 Nov ~22:40, re-checked 26 Nov ~23:26 — still paused + empty); funding came via the official Discord `/faucet` (1 tQDAY + 5 tUSD8). Testnet only — no real money anywhere in this entry.
- `markDelivered()` is the payee's word — the contract cannot verify off-chain delivery. Trust is in the payer releasing only after real delivery. This is by design.

## Submit checklist (for the DoraHacks "Submit Build" form)
- [ ] Repo link: https://github.com/belski21-growl/aevum-escrow
- [ ] Video link: https://youtu.be/T-o2YSOCnu8 (v1 — REPLACE with the v3 YouTube link after v3 is uploaded + user OKs it)
- [ ] Live UI link: https://belski21-growl.github.io/aevum-escrow/ui/
- [ ] Contract + explorer links above
- [ ] Description: use the pitch + problem + solution + how-it-works above
- [ ] Registration: DONE 26 Nov ~23:13 (DoraHacks, solo, Junior Developer 1-2 years)
- [ ] Submit only after user reviews this package + says go
