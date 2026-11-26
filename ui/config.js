// AevumEscrow UI config — fill ESCROW_ADDRESS after deploy (see DEPLOY.md).
// tUSD8 address verified live 26 Nov 2026; chain 44005 = Aevum Testnet.
const CONFIG = {
  CHAIN_ID: 44005,
  CHAIN_ID_HEX: "0xABE5",
  CHAIN_NAME: "Aevum Testnet",
  RPC_URL: "https://rpc-test.qday.info",
  EXPLORER_URL: "https://explorer-test.qday.info",
  CURRENCY: { name: "tQDAY", symbol: "tQDAY", decimals: 18 },
  TUSD8: "0x456569838f1d43009A91ebA4263147Afd7233483",
  ESCROW_ADDRESS: "0x55b9460db2a22a9fA70A8cBe2c665804167A42e5", // deployed live 26 Nov 2026 ~22:49 WIB (Aevum Testnet)
};
