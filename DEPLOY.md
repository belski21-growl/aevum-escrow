# Deploy + E2E — AevumEscrow on Aevum Testnet (chain 44005)

> **Signing is done by the parent / user only.** The builder never holds a
> private key. Every command below reads the key from the environment
> (`AEVUM_PRIVATE_KEY`) and never writes or prints it.

Prerequisites (one time):
- Wallet funded with test tQDAY (gas) + tUSD8 — see "Faucet" in README.md.
- `forge` / `cast` in `~/.foundry/bin/` (prepend to PATH).
- `node` + `npm install` inside `scripts/` (viem) — see README.md.
- From the repo root: `~/workspace/scratch/aevum-hackathon/`

## 0. Environment (per shell session, never in a file)

```bash
export AEVUM_RPC_URL="https://rpc-test.qday.info"
export AEVUM_PRIVATE_KEY="0x..."   # deployer/payer wallet — paste in shell only
```

Verify the RPC + wallet before spending gas:

```bash
export PATH="$HOME/.foundry/bin:$PATH"
cast chain-id --rpc-url "$AEVUM_RPC_URL"            # expect 44005
cast balance "$(cast wallet address --private-key "$AEVUM_PRIVATE_KEY")" --rpc-url "$AEVUM_RPC_URL"
node scripts/check-state.mjs "$(cast wallet address --private-key "$AEVUM_PRIVATE_KEY")"
```

## 1. Deploy

```bash
forge script script/Deploy.s.sol --rpc-url "$AEVUM_RPC_URL" --broadcast
```

Expected output: `AevumEscrow deployed at: 0x...` — copy that address, then:

```bash
export ESCROW_ADDRESS="0x..."   # paste the deployed address
```

And paste the same address into `ui/config.js` (`ESCROW_ADDRESS`).

Verify on-chain (read-only):

```bash
cast call "$ESCROW_ADDRESS" "token()" --rpc-url "$AEVUM_RPC_URL"
# expect 0x456569838f1d43009A91ebA4263147Afd7233483 (tUSD8)
cast call "$ESCROW_ADDRESS" "nextId()" --rpc-url "$AEVUM_RPC_URL"
# expect 0
```

Explorer: `https://explorer-test.qday.info/address/<ESCROW_ADDRESS>`

## 2. E2E demo flow (viem, live testnet)

Runs approve → create → deliver → release with a state read-back after
every step. Default: 1 tUSD8, deadline +60 min, payee = signer wallet
(payer == payee still exercises every transition; set `PAYEE_ADDRESS` to a
second wallet for a realistic split, then run `markDelivered` from that
wallet — the script prints the exact cast command for that case).

```bash
cd scripts && npm install && cd ..
AEVUM_PRIVATE_KEY="$AEVUM_PRIVATE_KEY" ESCROW_ADDRESS="$ESCROW_ADDRESS" node scripts/demo-flow.mjs
```

Expected final lines:

```
state after release: RELEASED
== demo flow complete: FUNDED -> DELIVERED -> RELEASED ==
```

Read-only re-check (no key needed):

```bash
ESCROW_ADDRESS="$ESCROW_ADDRESS" node scripts/check-state.mjs "$(cast wallet address --private-key "$AEVUM_PRIVATE_KEY")" 0
```

## 3. Refund path (manual, after deadline)

Create an escrow with a short deadline via the UI or demo script
(`ESCROW_DEADLINE_MINUTES=1`), wait past the deadline, then:

```bash
cast send "$ESCROW_ADDRESS" "refund(uint256)" 0 \
  --rpc-url "$AEVUM_RPC_URL" --private-key "$AEVUM_PRIVATE_KEY"
cast call "$ESCROW_ADDRESS" "getEscrow(uint256)" 0 --rpc-url "$AEVUM_RPC_URL"
# state field should be 3 (REFUNDED)
```

## 4. Negative checks (should all revert — do NOT expect success)

```bash
# release before delivered
cast send "$ESCROW_ADDRESS" "release(uint256)" <id> --rpc-url "$AEVUM_RPC_URL" --private-key "$AEVUM_PRIVATE_KEY"
# refund before deadline
cast send "$ESCROW_ADDRESS" "refund(uint256)" <id> --rpc-url "$AEVUM_RPC_URL" --private-key "$AEVUM_PRIVATE_KEY"
```

Both must fail with a revert (NotDelivered / DeadlineNotPassed).
