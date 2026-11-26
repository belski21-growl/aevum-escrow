# AevumEscrow — Invoice Escrow on Aevum Testnet

Entry for the **Aevum Builder Challenge #1 (QDay)**, track **Invoice Payments**.
One minimal escrow contract: a payer locks tUSD8 (test stablecoin) for a
payee against an invoice; the payee marks delivery, the payer releases the
funds. If the deadline passes without delivery, the payer can refund.

- No owner, no fees, no upgradeability, no extra features — deliberately small.
- Settlement token is tUSD8 only; gas token is tQDAY. **Testnet only.**

## The problem

Freelancers and small businesses that invoice on-chain have no neutral
middle ground: pay up front and risk non-delivery, or deliver first and
risk non-payment. AevumEscrow is the middle ground — funds sit in a
contract neither side controls alone, and move only on the agreed
transitions. The whole flow is four transactions, readable by anyone on
the explorer.

## Architecture

```
              createEscrow(payee, amount, deadline, memo)
  payer ─────────────────────────────────────────────────────┐
       │  tUSD8 locked in contract (transferFrom, approve first)
       ▼
   ┌─────────┐   markDelivered()    ┌───────────┐   release()    ┌──────────┐
   │ FUNDED  │ ─── payee only ───▶ │ DELIVERED │ ─── payer ───▶ │ RELEASED │
   └─────────┘                      └───────────┘    only       └──────────┘
       │                                                        funds → payee
       │ refund() — payer only, only after deadline, only if undelivered
       ▼
   ┌──────────┐
   │ REFUNDED │  funds → payer
   └──────────┘

  Events on every transition: EscrowCreated, Delivered, Released, Refunded.
  Guards: OpenZeppelin SafeERC20 + ReentrancyGuard. State checked before
  every move; wrong caller / wrong state / zero amount / past deadline
  all revert with custom errors.
```

### Files

| Path | What it is |
| --- | --- |
| `contracts/AevumEscrow.sol` | The escrow contract (Solidity 0.8.24) |
| `test/AevumEscrow.t.sol` | 18 Foundry tests (happy path + all reverts) |
| `script/Deploy.s.sol` | Forge deploy script (env key only, see `DEPLOY.md`) |
| `scripts/demo-flow.mjs` | Full live flow vs the Aevum RPC (viem): approve → create → deliver → release, state read-back each step |
| `scripts/check-state.mjs` | Read-only: tQDAY/tUSD8 balances + escrow state. No key needed |
| `ui/index.html` + `ui/config.js` | Minimal 1-page UI: MetaMask connect, add/switch chain 44005, create/deliver/release/refund, read state |
| `DEPLOY.md` | Exact deploy + E2E commands for the signer |
| `LICENSE` | MIT |

## Workflow

1. **Fund the wallet** — tQDAY (gas) + tUSD8 from the faucet (see below).
2. **Deploy** — `forge script script/Deploy.s.sol --broadcast` (signer only).
3. **Run the demo** — `node scripts/demo-flow.mjs` (approve → create →
   deliver → release, prints tx hashes + state after each step).
4. **Open the UI** — paste the deployed address into `ui/config.js`,
   serve `ui/` statically (e.g. `python3 -m http.server`), connect
   MetaMask, use the form. Or open the live UI (GitHub Pages):
   https://belski21-growl.github.io/aevum-escrow/ui/
5. **Verify** — `node scripts/check-state.mjs <wallet> <escrow-id>` and
   the explorer link in `DEPLOY.md`.

## Reproduce (step by step)

Prerequisites: `forge`/`cast` (Foundry 1.9.0), `node` ≥ 20.

```bash
git clone <this-repo> && cd aevum-escrow

# 1. Contract tests (no key, no network)
forge test
# expect: 18 passed; 0 failed; 0 skipped

# 2. Demo scripts (needs node deps)
cd scripts && npm install && cd ..

# 3. Read-only live check (no key — verifies RPC + balances)
node scripts/check-state.mjs 0x8F3E972f8006aE76D55385cF9Df8bF86160983AA

# 4. Deploy + E2E — signer only, exact commands in DEPLOY.md
```

## Testnet addresses (verified live 26 Nov 2026)

| Item | Value |
| --- | --- |
| Network | Aevum Testnet, chain ID **44005** (`0xABE5`) |
| RPC | `https://rpc-test.qday.info` |
| Explorer | `https://explorer-test.qday.info` |
| Gas token | tQDAY (18 decimals) |
| tUSD8 (ERC-20, 6 decimals) | `0x456569838f1d43009A91ebA4263147Afd7233483` |
| AevumEscrow | `0x55b9460db2a22a9fA70A8cBe2c665804167A42e5` (deployed live 26 Nov 2026 ~22:49 WIB; deploy tx `0xf49e19a899d2f76df102e8d3c39714f5626f271fc70042955d1c218bf334fcca`) |
| Live UI (GitHub Pages) | https://belski21-growl.github.io/aevum-escrow/ui/ (verified HTTP 200, 26 Nov ~23:42 WIB) |

## Faucet — how to claim (and its CURRENT status)

- **Page:** `https://faucet.qday.info` — connect wallet, the page signs a
  claim transaction from your own wallet (backend never holds funds).
- **Contract (official, qday.io/official-links):**
  QDayFaucet `0xE5074CBbd046AFb491EB8692abD6cF7ECCC6dEE5` (Aevum 44005).
- **Claim method (verified from on-chain bytecode + selector table):**
  `claim(address recipient)` — selector `0x1e83409a`. The recipient
  defaults to the connected wallet but any address can be entered.
  Related read methods on the same contract: `dripAmount()`,
  `cooldown()`, `lastClaim(address)`, `timeUntilNextClaim(address)`,
  `paused()`; admin: `setCooldown(uint256)`, `withdraw(address,uint256)`
  (Ownable2Step: `owner()` / `pendingOwner()` / `transferOwnership()` /
  `acceptOwnership()`).
- **Rules:** 5 tQDAY per claim, once per 24 hours per address (cooldown
  enforced on-chain, `cooldown()` = 86400 s); EOA only (contracts
  rejected); first claim's gas is covered by the faucet page itself, so a
  brand-new empty wallet can still claim once. Alternative: Discord
  `/faucet` in `#faucet` (verified members) → 1 tQDAY + 5 tUSD8.
- **Mainnet gate (anti-abuse):** the recipient must hold ~0.0001 ETH,
  or 1 USDT, or 1 USDC on **Ethereum mainnet**. The gate is checked by
  the faucet frontend (a contract on Aevum cannot read mainnet balances).
  Verified 26 Nov 2026: work wallet `0x8F3E…` holds 0 ETH on mainnet
  (gate FAILS for that address); personal wallet `0xa718…` holds
  ~0.000645 ETH (gate PASSES).
- **⚠️ LIVE STATUS — verified 26 Nov 2026 ~22:40 WIB via eth_call, RE-CHECKED ~23:26 WIB: STILL PAUSED + EMPTY** — `paused()` = true (a simulated `claim()` reverts `Paused()`), 0 tQDAY and 0 tUSD8 in the contract. Claims fail until the QDay team unpauses + refills; funding for escrow #2 still came via Discord `/faucet`. Check live before claiming:
  `cast call 0xE5074CBbd046AFb491EB8692abD6cF7ECCC6dEE5 "paused()" --rpc-url https://rpc-test.qday.info`
  (expect `false` when healthy) and `cast balance` on the same address.

## Technologies & third-party dependencies

| Dependency | Version | Source | License |
| --- | --- | --- | --- |
| OpenZeppelin Contracts (`SafeERC20`, `ReentrancyGuard`) | **5.7.0** (tag `v5.7.0@cab19933`) | GitHub `OpenZeppelin/openzeppelin-contracts` | MIT |
| viem (demo + check scripts) | **2.58.7** | npm `viem` (registry.npmjs.org) | MIT |
| ethers.js (UI, CDN) | 6.13.0 | jsDelivr CDN `ethers@6.13.0/dist/ethers.umd.min.js` | MIT |
| Foundry (forge/cast) | 1.9.0 | `foundryup` | MIT/Apache-2.0 |

Security check before install (26 Nov 2026): OSV.dev API queried for
`@openzeppelin/contracts@5.7.0` and `viem@2.58.7` — **zero known
vulnerabilities for both pinned versions** (`{}`). Known historical OZ
issues (e.g. CVE-2025-54070 `Bytes.lastIndexOf`, fixed in 5.4.0;
CVE-2022-31172 `SignatureChecker`, fixed in 4.7.1) are all fixed in
5.7.0 and none touch `SafeERC20`/`ReentrancyGuard`. The only
viem-adjacent OSV hit is `MAL-2024-10234` for the unrelated typosquat
package `viem-aa-sdk-compatible` — not `viem` itself.

## Known limitations

- **Single token, single escrow type.** Only tUSD8, only the
  fund → deliver → release / refund flow. No partial release, no
  multi-payee, no dispute/arbitration — by design (kept small).
- **Deadline uses `block.timestamp`.** Miners/validators can shift it
  by seconds; deadlines are coarse (minutes/hours), so this is accepted.
  Foundry flags the two `block.timestamp` comparisons as lint warnings.
- **No delivery proof.** `markDelivered()` is the payee's word — the
  contract cannot verify off-chain delivery. Trust is in the payer
  releasing only after real delivery.
- **Payer == payee is allowed** by the contract (useful for the single-
  wallet demo); a real invoice should use two different wallets.
- **Faucet is paused + empty as of 26 Nov 2026 ~23:26 WIB** (re-checked; see above) —
  funding the deploy wallet depends on the faucet coming back, the
  Discord route, or a manual transfer.
- **Demo script is single-wallet by default.** With `PAYEE_ADDRESS`
  unset, payer == payee; set it to a second wallet for a realistic
  split (the script then prints the exact `cast` command for the
  payee's `markDelivered` step). A real two-wallet run was done live
  26 Nov ~23:30 WIB (escrow #2: payer `0x8F3E…`, payee `0x363B…`,
  FUNDED → DELIVERED → RELEASED; see `video/demo-run-2wallet.typescript`
  and demo video v3).

## Roadmap (if time allows before 11 Dec 2026)

1. ~~Deploy to Aevum Testnet + run the live E2E flow, record tx hashes.~~ DONE 26 Nov ~22:49–23:30 WIB — deploy + E2E #0/#1 (1 wallet) + E2E #2 (2 wallets, escrow #2).
2. ~~Demo video (≤3 min) of the UI flow.~~ DONE — v1 (1 wallet, live on YouTube) + v3 (2 wallets, file `video/aevum-escrow-demo-v3.mp4`, 82.7 s).
3. Publish repo (public GitHub) + submit on DoraHacks.
4. Nice-to-have only: per-escrow `deliveredAt` timestamp in `getEscrow`;
   a second demo run with two wallets; UI polish.

## License

MIT — see `LICENSE`.
