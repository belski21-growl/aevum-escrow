#!/usr/bin/env python3
"""Build aevum.typescript/.timing for the AevumEscrow demo video.

Source: the parent's live `script` recording of the escrow #1 E2E run
(video/demo-run.typescript, 22:53:04-22:54:11 WIB, 2,057 bytes).
That file has NO .timing file, so timing here is SYNTHETIC: one chunk per
terminal line, delays chosen for readability (see DELAYS). The command
OUTPUT is verbatim from the recording — only the waiting time is invented.

Disclosed additions (not from the recording, plainly narration, never
presented as command output):
- Section headers "### N - ... ###" (renderer draws them as blue bands).
- Three problem-statement lines after the §1 header (plain text, no prompt).
- The `$ node scripts/demo-flow.mjs` and `$ node scripts/check-state.mjs`
  command lines are injected by the renderer after the §2/§3 headers
  (SECTION_CMDS in render_video.py) — the driver does not echo commands,
  same as the OKX/Telegraph pattern. The check-state line is shortened
  ("<wallet> 1"); the real command used the full wallet address + env.
"""
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "demo-run.typescript")

raw = open(SRC, "rb").read().decode("utf-8", errors="replace")
lines = raw.splitlines()

# Strip the `script` header/footer lines.
body = [l for l in lines
        if not l.startswith("Script started on")
        and not l.startswith("Script done on")]
# Drop trailing empty lines.
while body and not body[-1].strip():
    body.pop()

# Split body at the read-back marker.
rb_idx = next(i for i, l in enumerate(body) if l.startswith("--- READ-BACK ---"))
demo_lines = body[:rb_idx]
readback_lines = body[rb_idx + 1:]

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

chunks.append(("### 2 - LIVE: escrow 1 tUSD8 on Aevum Testnet. ###\n", 1.5))
# The $ command line is injected by the renderer (SECTION_CMDS).
for l in demo_lines:
    d = 0.9
    if l.startswith("    approve tx:"):
        d = 2.5   # wait for the approve tx to confirm
    elif l.strip() == "approve confirmed":
        d = 1.2
    elif l.startswith("    create tx:"):
        d = 2.5   # wait for the create tx to confirm
    elif "state after create: FUNDED" in l:
        d = 2.0
    elif l.startswith("    deliver tx:"):
        d = 2.5
    elif "state after deliver: DELIVERED" in l:
        d = 2.0
    elif l.startswith("    release tx:"):
        d = 2.5
    elif "state after release: RELEASED" in l:
        d = 2.0
    elif l.startswith("== demo flow complete"):
        d = 2.5
    chunks.append((l + "\n", d))
chunks.append(("\n", 2.0))

chunks.append(("### 3 - PROOF: independent read-back. ###\n", 1.5))
# The $ check-state line is injected by the renderer (SECTION_CMDS).
for l in readback_lines:
    d = 0.9
    if "escrow #1: state=RELEASED" in l:
        d = 2.0
    chunks.append((l + "\n", d))
chunks.append(("\n", 4.0))  # hold on the final proof frame

out = "".join(t for t, _ in chunks).encode("utf-8")
open(os.path.join(HERE, "aevum.typescript"), "wb").write(out)
with open(os.path.join(HERE, "aevum.timing"), "w") as f:
    for t, d in chunks:
        f.write(f"{d} {len(t.encode('utf-8'))}\n")

# Leak scan on the built capture: no private key / surrogate / API key.
import re
joined = out.decode("utf-8", errors="replace")
assert "hsurr:" not in joined, "LEAK: hsurr in capture"
assert not re.search(r"\b[0-9a-f]{64}\b", joined), "LEAK: 64-hex in capture"
assert "sk-" not in joined, "LEAK: sk- in capture"
assert "AEVUM_PRIVATE_KEY=0x" not in joined, "LEAK: key value in capture"
total = sum(d for _, d in chunks)
print(f"capture: {len(chunks)} chunks, {len(out)} bytes, terminal {total:.1f}s")
print(f"demo lines: {len(demo_lines)}, read-back lines: {len(readback_lines)}")
