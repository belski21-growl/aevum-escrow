// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {AevumEscrow} from "../contracts/AevumEscrow.sol";

/// @notice Deploy AevumEscrow to Aevum Testnet (chain 44005).
/// @dev Reads ONLY from env: AEVUM_PRIVATE_KEY (signer) and AEVUM_RPC_URL.
///      Never hardcode a key. See DEPLOY.md for the exact commands.
contract Deploy is Script {
    /// @notice tUSD8 on Aevum Testnet (6 decimals), verified live 26 Nov 2026.
    address public constant TUSD8 = 0x456569838f1d43009A91ebA4263147Afd7233483;

    function run() external returns (AevumEscrow escrow) {
        uint256 deployerKey = vm.envUint("AEVUM_PRIVATE_KEY");
        vm.startBroadcast(deployerKey);
        escrow = new AevumEscrow(TUSD8);
        vm.stopBroadcast();
        console.log("AevumEscrow deployed at:", address(escrow));
        console.log("token (tUSD8):", TUSD8);
        console.log("deployer:", vm.addr(deployerKey));
    }
}
