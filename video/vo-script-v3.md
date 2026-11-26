# Voiceover script — AevumEscrow demo v3 (English, Helio voice)
# Video: aevum-escrow-demo-v3.mp4, 82.7s. Narration is placed per segment
# with ffmpeg adelay; each clip must fit its slot (next clip's start).
# Facts are from the actual video: TWO-WALLET escrow #2, 1 tUSD8,
# payer 0x8F3E… funds, payee 0x363B… (separate wallet) delivers, payer
# releases; read-back escrow #2 RELEASED, nextId 3, payee tUSD8 = 1;
# 18/18 tests, no owner, no fees.
# This REPLACES the v1 honest note: v1 clip H said one wallet ran both
# sides. v3 proves two separate wallets — clip H says so, and the 1-wallet
# claim is GONE from this script.
# Do NOT read addresses, hashes or URLs aloud.
# Section starts are IDENTICAL to v1 (same terminal timing: §1 9.5s,
# §2 19.2s, §3 57.7s, close 72.7s), so v1 clip starts are reused.
# NOTE (v1 lesson): a first TTS render can glitch long (clip A v1: 29.8s
# one-off, re-recorded identical text = 6.65s). If any clip comes back
# far over its slot, re-record the identical text once before trimming.

## A — title card — start 0.0s, slot ~8s
AevumEscrow. Invoice escrow on Aevum Testnet. Trust, enforced by code.

## B — problem — start 8.0s, slot ~11s
An invoice is a promise: the payer pays first, the supplier delivers later. When trust breaks, someone loses money — so the payment goes into escrow.

## C — flow intro — start 19.2s, slot ~10s
One tUSD8, locked in a contract on Aevum Testnet. Four steps, two wallets: approve, create, deliver, release.

## D — approve + create — start 28.9s, slot ~10s
The payer approves the token. Escrow created for a separate payee: one tUSD8, sixty-minute deadline. Funds locked. State: funded.

## E — deliver + release — start 39.5s, slot ~10s
The payee, a separate wallet, marks the work delivered. Then the payer releases the funds. State: released.

## F — full flow on-chain — start 49.9s, slot ~8s
The full flow, on-chain — and every step has a transaction hash to prove it.

## G — proof — start 57.7s, slot ~8s
And it is verifiable. A separate read-back shows escrow number two, state released, payee holding one tUSD8.

## H — two wallets + tests — start 66.0s, slot ~7s
Two wallets: payer funds, payee delivers, payer releases. Eighteen tests pass.

## I — close — start 72.7s, slot ~10s
AevumEscrow. Trust, built into the invoice. No owner, no fees — built for the Aevum Builder Challenge on QDay.
