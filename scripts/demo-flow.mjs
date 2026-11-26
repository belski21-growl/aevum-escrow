// Demo flow for AevumEscrow on Aevum Testnet (chain 44005).
// Full flow against the live RPC: approve -> create -> deliver -> release,
// with a read-back of the escrow state after every step.
//
// Usage (signer = the wallet that will deploy / hold tQDAY + tUSD8):
//   AEVUM_PRIVATE_KEY=0x... ESCROW_ADDRESS=0x... node scripts/demo-flow.mjs
// Optional:
//   AEVUM_RPC_URL (default https://rpc-test.qday.info)
//   PAYEE_ADDRESS (default: the signer itself — payer == payee still exercises
//                  every transition; use a second wallet for a realistic split)
//   ESCROW_AMOUNT_TUSD8 (default "1" = 1 tUSD8, 6 decimals)
//   ESCROW_DEADLINE_MINUTES (default "60")
//
// SECURITY: the key is read ONLY from the environment and is NEVER printed,
// logged, or written to disk by this script. Never commit a .env file.

import {
  createPublicClient,
  createWalletClient,
  http,
  parseUnits,
  formatUnits,
} from "viem";
import { privateKeyToAccount } from "viem/accounts";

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
  { name: "approve", type: "function", stateMutability: "nonpayable",
    inputs: [{ name: "spender", type: "address" }, { name: "amount", type: "uint256" }],
    outputs: [{ name: "", type: "bool" }] },
  { name: "allowance", type: "function", stateMutability: "view",
    inputs: [{ name: "owner", type: "address" }, { name: "spender", type: "address" }],
    outputs: [{ name: "", type: "uint256" }] },
  { name: "balanceOf", type: "function", stateMutability: "view",
    inputs: [{ name: "account", type: "address" }],
    outputs: [{ name: "", type: "uint256" }] },
];

const ESCROW_ABI = [
  { name: "createEscrow", type: "function", stateMutability: "nonpayable",
    inputs: [
      { name: "payee", type: "address" },
      { name: "amount", type: "uint256" },
      { name: "deadline", type: "uint256" },
      { name: "memo", type: "string" },
    ],
    outputs: [{ name: "id", type: "uint256" }] },
  { name: "markDelivered", type: "function", stateMutability: "nonpayable",
    inputs: [{ name: "id", type: "uint256" }], outputs: [] },
  { name: "release", type: "function", stateMutability: "nonpayable",
    inputs: [{ name: "id", type: "uint256" }], outputs: [] },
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

function stateName(s) {
  return STATE_NAMES[Number(s)] ?? `UNKNOWN(${s})`;
}

async function main() {
  const key = process.env.AEVUM_PRIVATE_KEY;
  if (!key) {
    console.error("ERROR: set AEVUM_PRIVATE_KEY in the environment (never in a file).");
    process.exit(1);
  }
  if (!ESCROW_ADDRESS) {
    console.error("ERROR: set ESCROW_ADDRESS in the environment (deployed AevumEscrow).");
    process.exit(1);
  }

  const account = privateKeyToAccount(key);
  const publicClient = createPublicClient({ chain: aevum, transport: http(RPC_URL) });
  const walletClient = createWalletClient({ account, chain: aevum, transport: http(RPC_URL) });

  const payee = process.env.PAYEE_ADDRESS ?? account.address;
  const amount = parseUnits(process.env.ESCROW_AMOUNT_TUSD8 ?? "1", 6);
  const deadlineMinutes = Number(process.env.ESCROW_DEADLINE_MINUTES ?? "60");
  const memo = `demo invoice ${new Date().toISOString()}`;

  console.log("== AevumEscrow demo flow ==");
  console.log("chain: Aevum Testnet (44005), rpc:", RPC_URL);
  console.log("signer (payer):", account.address);
  console.log("payee:          ", payee);
  console.log("escrow contract:", ESCROW_ADDRESS);

  const tqday = await publicClient.getBalance({ address: account.address });
  const tusd8 = await publicClient.readContract({
    address: TUSD8, abi: ERC20_ABI, functionName: "balanceOf", args: [account.address],
  });
  console.log(`balances: tQDAY ${formatUnits(tqday, 18)} | tUSD8 ${formatUnits(tusd8, 6)}`);
  if (tusd8 < amount) throw new Error(`not enough tUSD8: need ${formatUnits(amount, 6)}, have ${formatUnits(tusd8, 6)}`);

  // 1. approve
  const allowance = await publicClient.readContract({
    address: TUSD8, abi: ERC20_ABI, functionName: "allowance",
    args: [account.address, ESCROW_ADDRESS],
  });
  if (allowance < amount) {
    console.log("\n[1] approve tUSD8 -> escrow...");
    const hash = await walletClient.writeContract({
      address: TUSD8, abi: ERC20_ABI, functionName: "approve",
      args: [ESCROW_ADDRESS, amount],
    });
    console.log("    approve tx:", hash);
    await publicClient.waitForTransactionReceipt({ hash });
    console.log("    approve confirmed");
  } else {
    console.log("\n[1] approve skipped (allowance already sufficient)");
  }

  // 2. create escrow
  const deadline = BigInt(Math.floor(Date.now() / 1000) + deadlineMinutes * 60);
  console.log(`\n[2] createEscrow amount=${formatUnits(amount, 6)} tUSD8 deadline=+${deadlineMinutes}m memo="${memo}"`);
  const nextIdBefore = await publicClient.readContract({
    address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "nextId",
  });
  const createHash = await walletClient.writeContract({
    address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "createEscrow",
    args: [payee, amount, deadline, memo],
  });
  console.log("    create tx:", createHash);
  await publicClient.waitForTransactionReceipt({ hash: createHash });
  const id = nextIdBefore;
  console.log("    escrow id:", id.toString());

  let e = await publicClient.readContract({
    address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "getEscrow", args: [id],
  });
  console.log(`    state after create: ${stateName(e.state)} (payer=${e.payer} payee=${e.payee} amount=${formatUnits(e.amount, 6)} tUSD8)`);

  // 3. mark delivered (payee). With the default single-wallet demo the signer IS the payee.
  if (payee.toLowerCase() !== account.address.toLowerCase()) {
    console.log("\n[3] markDelivered SKIPPED: payee is a different wallet — run it from the payee wallet:");
    console.log(`    cast send ${ESCROW_ADDRESS} "markDelivered(uint256)" ${id} --rpc-url ${RPC_URL} --private-key <PAYEE_KEY>`);
  } else {
    console.log("\n[3] markDelivered (signer is payee)...");
    const hash = await walletClient.writeContract({
      address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "markDelivered", args: [id],
    });
    console.log("    deliver tx:", hash);
    await publicClient.waitForTransactionReceipt({ hash });
    e = await publicClient.readContract({
      address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "getEscrow", args: [id],
    });
    console.log(`    state after deliver: ${stateName(e.state)}`);
  }

  // 4. release (payer)
  console.log("\n[4] release (payer)...");
  const releaseHash = await walletClient.writeContract({
    address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "release", args: [id],
  });
  console.log("    release tx:", releaseHash);
  await publicClient.waitForTransactionReceipt({ hash: releaseHash });
  e = await publicClient.readContract({
    address: ESCROW_ADDRESS, abi: ESCROW_ABI, functionName: "getEscrow", args: [id],
  });
  console.log(`    state after release: ${stateName(e.state)}`);

  const tusd8After = await publicClient.readContract({
    address: TUSD8, abi: ERC20_ABI, functionName: "balanceOf", args: [payee],
  });
  console.log(`\npayee tUSD8 balance now: ${formatUnits(tusd8After, 6)}`);
  console.log("== demo flow complete: FUNDED -> DELIVERED -> RELEASED ==");
}

main().catch((err) => {
  console.error("DEMO FAILED:", err?.shortMessage ?? err?.message ?? err);
  process.exit(1);
});
