// Read-only checker for AevumEscrow on Aevum Testnet (chain 44005).
// Needs NO private key — pure reads against the public RPC.
//
// Usage:
//   node scripts/check-state.mjs <wallet-address> [escrow-id]
//   ESCROW_ADDRESS=0x... node scripts/check-state.mjs 0xYourWallet 0
// Optional: AEVUM_RPC_URL (default https://rpc-test.qday.info)

import { createPublicClient, http, formatUnits } from "viem";

const RPC_URL = process.env.AEVUM_RPC_URL ?? "https://rpc-test.qday.info";
const TUSD8 = "0x456569838f1d43009A91ebA4263147Afd7233483";
const ESCROW_ADDRESS = process.env.ESCROW_ADDRESS;
const CHAIN_ID = 44005;

const aevum = {
  id: CHAIN_ID,
  name: "Aevum Testnet",
  nativeCurrency: { name: "tQDAY", symbol: "tQDAY", decimals: 18 },
  rpcUrls: { default: { http: [RPC_URL] } },
};

const ERC20_ABI = [
  { name: "balanceOf", type: "function", stateMutability: "view",
    inputs: [{ name: "account", type: "address" }],
    outputs: [{ name: "", type: "uint256" }] },
  { name: "allowance", type: "function", stateMutability: "view",
    inputs: [{ name: "owner", type: "address" }, { name: "spender", type: "address" }],
    outputs: [{ name: "", type: "uint256" }] },
];

const ESCROW_ABI = [
  { name: "getEscrow", type: "function", stateMutability: "view",
    inputs: [{ name: "id", type: "uint256" }],
    outputs: [{ name: "", type: "tuple",
      components: [
        { name: "payer", type: "address" },
        { name: "payee", type: "address" },
        { name: "token", type: "address" },
        { name: "amount", type: "uint256" },
        { name: "deadline", type: "uint256" },
        { name: "memo", type: "string" },
        { name: "state", type: "uint8" },
      ] }] },
  { name: "nextId", type: "function", stateMutability: "view",
    inputs: [], outputs: [{ name: "", type: "uint256" }] },
];

const STATE_NAMES = ["FUNDED", "DELIVERED", "RELEASED", "REFUNDED"];

async function main() {
  const wallet = process.argv[2];
  const escrowId = process.argv[3];
  if (!wallet) {
    console.error("Usage: node scripts/check-state.mjs <wallet-address> [escrow-id]");
    process.exit(1);
  }

  const client = createPublicClient({ chain: aevum, transport: http(RPC_URL) });
  const block = await client.getBlockNumber();
  console.log(`Aevum Testnet (44005) — block ${block} — rpc ${RPC_URL}`);

  const tqday = await client.getBalance({ address: wallet });
  const tusd8 = await client.readContract({
    address: TUSD8, abi: ERC20_ABI, functionName: "balanceOf", args: [wallet],
  });
  console.log(`wallet ${wallet}`);
  console.log(`  tQDAY: ${formatUnits(tqday, 18)}`);
  console.log(`  tUSD8: ${formatUnits(tusd8, 6)}`);

  if (ESCROW_ADDRESS) {
    const allowance = await client.readContract({
      address: TUSD8, abi: ERC20_ABI, functionName: "allowance",
      args: [wallet, ESCROW_ADDRESS],
    });
    const nextId = await client.readContract({
      address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "nextId",
    });
    console.log(`escrow ${ESCROW_ADDRESS}`);
    console.log(`  tUSD8 allowance -> escrow: ${formatUnits(allowance, 6)}`);
    console.log(`  nextId: ${nextId}`);
    if (escrowId !== undefined) {
      const e = await client.readContract({
        address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "getEscrow",
        args: [BigInt(escrowId)],
      });
      console.log(`  escrow #${escrowId}: state=${STATE_NAMES[Number(e.state)] ?? e.state}`);
      console.log(`    payer=${e.payer} payee=${e.payee}`);
      console.log(`    amount=${formatUnits(e.amount, 6)} tUSD8 deadline=${new Date(Number(e.deadline) * 1000).toISOString()}`);
      console.log(`    memo="${e.memo}"`);
    }
  } else {
    console.log("(set ESCROW_ADDRESS to also read escrow state)");
  }
}

main().catch((err) => {
  console.error("CHECK FAILED:", err?.shortMessage ?? err?.message ?? err);
  process.exit(1);
});
