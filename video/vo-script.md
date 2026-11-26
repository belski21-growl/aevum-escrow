# Voiceover script — AevumEscrow demo (English, Helio voice)
# Video: aevum-escrow-demo.mp4, 82.7s. Narration is placed per segment
# with ffmpeg adelay; each clip must fit its slot (next clip's start).
# Facts are from the actual video: escrow #1, 1 tUSD8, FUNDED -> DELIVERED
# -> RELEASED, read-back nextId 2, 18/18 tests, no owner, no fees.
# HONEST: the demo runs payer == payee on one wallet — the script says so
# plainly (clip H); the contract itself supports a separate payee.
# Do NOT read addresses, hashes or URLs aloud.
# NOTE: clip A first render came back 29.8s (one-off TTS glitch, long pauses);
# re-recorded identical text = 6.65s, fits its 8s slot. Clip E starts at
# 39.5s (not 39.1s) so clip D (10.39s) fits its slot without overlap.

## A — title card — start 0.0s, slot ~8s
AevumEscrow. Invoice escrow on Aevum Testnet. Trust, enforced by code.

## B — problem — start 8.0s, slot ~11s
An invoice is a promise: the payer pays first, the supplier delivers later. When trust breaks, someone loses money — so the payment goes into escrow.

## C — flow intro — start 19.2s, slot ~10s
One tUSD8, locked in a contract on Aevum Testnet. Four steps, live: approve, create, deliver, release.

## D — approve + create — start 28.9s, slot ~10s
First, the payer approves the token. Then the escrow is created: one tUSD8, a sixty-minute deadline. The funds are locked. State: funded.

## E — deliver + release — start 39.5s, slot ~10s
The payee marks the work delivered. Only then does the payer release the funds. State: released.

## F — full flow on-chain — start 49.9s, slot ~8s
The full flow, on-chain — and every step has a transaction hash to prove it.

## G — proof — start 57.7s, slot ~8s
And it is verifiable. A separate read-back shows escrow number one, state released.

## H — honest note + tests — start 66.0s, slot ~7s
One wallet ran both sides, so every transition is tested. Eighteen tests, all passing.

## I — close — start 72.7s, slot ~10s
AevumEscrow. Trust, built into the invoice. No owner, no fees — built for the Aevum Builder Challenge on QDay.
