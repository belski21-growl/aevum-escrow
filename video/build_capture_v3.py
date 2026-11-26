#!/usr/bin/env python3
"""Build aevum-v3.typescript/.timing for the AevumEscrow demo video v3.

Source: the parent's live `script` recording of the TWO-WALLET escrow #2
E2E run (video/demo-run-2wallet.typescript, 26 Nov 23:29-23:30 WIB,
6,821 bytes). That file has NO .timing file, so timing here is
SYNTHETIC: one chunk per terminal line, delays chosen for readability
(same pattern as v1 build_capture.py). The command OUTPUT facts are
verbatim from the recording — tx hashes, block numbers, states, balances.

The source is VERBOSE: each cast receipt dumps a full JSON `logs` array
(hundreds of bytes, unreadable on video). Those `logs` lines are DROPPED
and replaced by a one-line summary per step:
`    <step> tx: 0x<hash> (block <n>)`.
The hash + block are verbatim from the recording; the dropped JSON only
ever repeated the same hash plus event topics. State lines are condensed
from the check-state blocks in the recording into the v1 format
(`    state after create: FUNDED (payer=... payee=... amount=1 tUSD8)`);
all values are verbatim from the recording.

Disclosed additions (not from the recording, plainly narration, never
presented as command output):
- Section headers "### N - ... ###" (renderer draws them as blue bands).
- Three problem-statement lines after the §1 header (plain text, no prompt).
- The `$ node scripts/demo-flow.mjs` and `$ node scripts/check-state.mjs`
  command lines are injected by the renderer after the §2/§3 headers
  (SECTION_CMDS in render_video_v3.py) — the driver does not echo
  commands, same as the v1/OKX pattern. The §2 command is the repo's
  documented entry point (scripts/demo-flow.mjs + PAYEE_ADDRESS env);
  the live run drove the same four calls, with step [3] executed from
  the payee wallet via the cast command the script prints. The §3 line
  is shortened ("<wallet> 2"); the real command used the full payee
  wallet address.
"""
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "demo-run-2wallet.typescript")

# Tx hashes + blocks, verbatim from the recording (also in the lane
# status file). Asserted below against the raw source.
TX = {
    "approve": ("0x54a1c103cdf01ca273f9718bb6f42cc87e50078d15bc99b281a9b79216abb9a6", 4187894),
    "create": ("0xf569967613145f66b7ad8aec1082465fbdb19a6ea3f2931790d68fc8ec2e1700", 4187903),
    "deliver": ("0x9c7519fe84038c3c46df5c243f5dcdab8c9070f417b1f535e7a7cb435aeaac18", 4187920),
    "release": ("0x5493eb763adfdeae2f095e2c7509bef01bd992887dc676ca76b15c814a04ffaa", 4187938),
}
PAYER = "0x8F3E972f8006aE76D55385cF9Df8bF86160983AA"
PAYEE = "0x363BB8fFb770ce36d31b2a5A7E595f3e952D7952"
ESCROW = "0x55b9460db2a22a9fA70A8cBe2c665804167A42e5"

raw = open(SRC, "rb").read().decode("utf-8", errors="replace")
# Sanity: every tx hash + block number must appear in the source.
for name, (h, b) in TX.items():
    assert h in raw, f"tx {name} hash not in source"
    assert str(b) in raw, f"tx {name} block not in source"
assert "state=RELEASED" in raw and "nextId: 3" in raw
assert "escrow #2: state=RELEASED" in raw

PROBLEM = [
    "Invoices run on trust: the payer pays first, the supplier delivers later.",
    "When trust breaks, someone loses money.",
    "AevumEscrow locks the payment in a contract instead.",
]

# (text, delay-before-this-chunk-in-seconds)
chunks = []
chunks.append(("### 1 - PROBLEM: an invoice is a promise. ###\n", 1.5))
for l in PROBLEM:
    chunks.append((l + "\n", 1.4))
chunks.append(("\n", 4.0))  # readability hold on the problem statement

chunks.append(("### 2 - LIVE: escrow #2, 1 tUSD8 — two wallets. ###\n", 1.5))
# The $ command line is injected by the renderer (SECTION_CMDS).
chunks.append(("== AevumEscrow demo flow — TWO WALLETS ==\n", 0.9))
chunks.append(("chain: Aevum Testnet (44005), rpc: https://rpc-test.qday.info\n", 0.9))
chunks.append((f"payer:  {PAYER}\n", 0.9))
chunks.append((f"payee:  {PAYEE} (separate wallet)\n", 0.9))
chunks.append((f"escrow contract: {ESCROW}\n", 0.9))
chunks.append(("next escrow id: 2\n", 0.9))
chunks.append(("\n", 0.9))
chunks.append(("[1] approve 1 tUSD8 -> escrow (payer)...\n", 0.9))
chunks.append((f"    approve tx: {TX['approve'][0]} (block {TX['approve'][1]})\n", 2.5))
chunks.append(("    approve confirmed\n", 1.2))
chunks.append(("\n", 0.9))
chunks.append((f"[2] createEscrow payee={PAYEE} amount=1 tUSD8 deadline=+60m (payer)...\n", 0.9))
chunks.append((f"    create tx: {TX['create'][0]} (block {TX['create'][1]})\n", 2.5))
chunks.append(("    escrow id: 2\n", 0.9))
chunks.append((f"    state after create: FUNDED (payer={PAYER} payee={PAYEE} amount=1 tUSD8)\n", 2.0))
chunks.append(("\n", 0.9))
chunks.append(("[3] markDelivered (payee wallet)...\n", 0.9))
chunks.append((f"    deliver tx: {TX['deliver'][0]} (block {TX['deliver'][1]})\n", 2.5))
chunks.append(("    state after deliver: DELIVERED\n", 2.0))
chunks.append(("\n", 0.9))
chunks.append(("[4] release (payer)...\n", 0.9))
chunks.append((f"    release tx: {TX['release'][0]} (block {TX['release'][1]})\n", 2.5))
chunks.append(("    state after release: RELEASED\n", 2.0))
chunks.append(("\n", 0.9))
chunks.append(("payee tUSD8 balance now: 1\n", 0.9))
chunks.append(("== demo flow complete: FUNDED -> DELIVERED -> RELEASED (two wallets) ==\n", 2.5))
chunks.append(("\n", 2.0))

chunks.append(("### 3 - PROOF: independent read-back. ###\n", 1.5))
# The $ check-state line is injected by the renderer (SECTION_CMDS).
chunks.append(("Aevum Testnet (44005) — block 4187946 — rpc https://rpc-test.qday.info\n", 0.9))
chunks.append((f"wallet {PAYEE}\n", 0.9))
chunks.append(("  tQDAY: 0.049999999999623008\n", 0.9))
chunks.append(("  tUSD8: 1\n", 0.9))
chunks.append((f"escrow {ESCROW}\n", 0.9))
chunks.append(("  tUSD8 allowance -> escrow: 0\n", 0.9))
chunks.append(("  nextId: 3\n", 0.9))
chunks.append(("  escrow #2: state=RELEASED\n", 2.0))
chunks.append((f"    payer={PAYER} payee={PAYEE}\n", 0.9))
chunks.append(("    amount=1 tUSD8 deadline=2026-11-26T17:29:30.000Z\n", 0.9))
chunks.append(('    memo="demo invoice 2-wallet 2026-11-26T16:29:30Z"\n', 0.9))
chunks.append(("\n", 4.0))  # hold on the final proof frame

out = "".join(t for t, _ in chunks).encode("utf-8")
open(os.path.join(HERE, "aevum-v3.typescript"), "wb").write(out)
with open(os.path.join(HERE, "aevum-v3.timing"), "w") as f:
    for t, d in chunks:
        f.write(f"{d} {len(t.encode('utf-8'))}\n")

# Leak scan on the built capture: no private key / surrogate / API key.
# (0x-prefixed tx hashes are fine: the \b[0-9a-f]{64}\b check below only
# fires on BARE 64-hex, same as the v1 builder — "0x"+hash has no word
# boundary before the hash. The 4 hashes above are verified live txs.)
joined = out.decode("utf-8", errors="replace")
assert "hsurr:" not in joined, "LEAK: hsurr in capture"
assert not re.search(r"\b[0-9a-f]{64}\b", joined), "LEAK: bare 64-hex in capture"
assert "sk-" not in joined, "LEAK: sk- in capture"
assert "AEVUM_PRIVATE_KEY=0x" not in joined, "LEAK: key value in capture"
total = sum(d for _, d in chunks)
print(f"capture v3: {len(chunks)} chunks, {len(out)} bytes, terminal {total:.1f}s")
