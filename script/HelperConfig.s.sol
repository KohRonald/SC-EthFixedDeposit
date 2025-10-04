// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console2} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "test/mocks/LinkToken.sol";

abstract contract CodeConstants {
    uint96 public constant MOCK_BASE_FEE = 0.25 ether;
    uint96 public constant MOCK_GAS_PRICE_LINK = 1e9;
    int256 public constant MOCK_WEI_PER_UNIT_LINK = 4e15; // LINK/ETH price

    uint256 public constant LOCAL_CHAIN_ID = 31337;
    uint256 public constant SEPOLIA_CHAIN_ID = 11155511;
    uint256 public constant FIXED_DEPOSIT_TERM_PERIOD = 30; //30secs
}

contract HelperConfig is Script, CodeConstants {
    error HelperConfig__InvalidChainId();

    struct NetworkConfig {
        uint256 termPeriod;
        address vrfCoordinator;
        address linkToken;
        address account;
    }

    NetworkConfig public localNetworkConfig;

    constructor() {}

    function getConfig() public returns (NetworkConfig memory) {
        return getConfigByChainId(block.chainid);
    }

    function getConfigByChainId(
        uint256 chainId
    ) public returns (NetworkConfig memory) {
        if (chainId == SEPOLIA_CHAIN_ID) {
            console2.log("Deploying to Sepolia");
            // return getSepoliaNetworkConfig();
        } else if (chainId == LOCAL_CHAIN_ID) {
            console2.log("Deploying to Anvil");
            return getOrCreateAnvilNetworkConfig();
        } else {
            revert HelperConfig__InvalidChainId();
        }
    }

    function getOrCreateAnvilNetworkConfig()
        public
        returns (NetworkConfig memory)
    {
        //vrfCoordinator is essentially a mocked chainlink node
        if (localNetworkConfig.vrfCoordinator != address(0)) {
            return localNetworkConfig;
        }

        vm.startBroadcast();
        //Mocking a chainlink node, so we pass in our simulated base fee, gas price, link token price
        VRFCoordinatorV2_5Mock vrfCoordinatorMock = new VRFCoordinatorV2_5Mock(
            MOCK_BASE_FEE,
            MOCK_GAS_PRICE_LINK,
            MOCK_WEI_PER_UNIT_LINK
        );
        LinkToken linkToken = new LinkToken(); //Mocking LinkToken to anvil
        vm.stopBroadcast();

        localNetworkConfig = NetworkConfig({
            termPeriod: FIXED_DEPOSIT_TERM_PERIOD,
            vrfCoordinator: address(vrfCoordinatorMock),
            linkToken: address(linkToken),
            account: 0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38 //this is taken from Base.sol, foundry uses this as default address
        });

        return localNetworkConfig;
    }
}
