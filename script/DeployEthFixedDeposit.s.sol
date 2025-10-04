// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console2} from "forge-std/Script.sol";
import {EthFixedDeposit} from "src/EthFixedDeposit.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";

contract DeployEthFixedDeposit is Script {
    HelperConfig helperConfig = new HelperConfig();
    HelperConfig.NetworkConfig config = helperConfig.getConfig();

    function deployContract() public returns (EthFixedDeposit) {
        //config.account is the account that is deploying the contract
        vm.startBroadcast(config.account);
        EthFixedDeposit ethFixedDeposit = new EthFixedDeposit{value: 0.1 ether}(
            config.termPeriod,
            config.vrfCoordinator
        );
        vm.stopBroadcast();
        return ethFixedDeposit;
    }

    function run() external {
        deployContract();
    }
}
