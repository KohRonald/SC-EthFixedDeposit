// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console2} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "test/mocks/LinkToken.sol";

abstract contract CodeConstants {
    uint96 public constant MOCK_BASE_FEE = 0.25 ether;
    uint96 public constant MOCK_GAS_PRICE_LINK = 1e9;
    int256 public constant MOCK_WEI_PER_UNIT_LINK = 4e15; // LINK/ETH price
    uint256 public constant PRELOADED_INTEREST = 0.1 ether;

    uint256 public constant LOCAL_CHAIN_ID = 31337;
    uint256 public constant SEPOLIA_CHAIN_ID = 11155111;
    uint256 public constant MINIMUM_DEPOSIT = 0.1 ether;
    uint256 public constant FIXED_DEPOSIT_TERM_PERIOD = 30; //30secs
    uint256 public constant LINK_FUND_AMOUNT = 3 ether;
    address public constant LOCAL_DEPLOYER_ACCOUNT =
        0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266;
    address constant SEPOLIA_LINK = 0x779877A7B0D9E8603169DdbD7836e478b4624789;
    address constant SEPOLIA_AUTOMATION_REGISTRAR =
        0xb0E49c5D0d05cbc241d68c05BC5BA1d1B7B72976;
    uint256 constant FAKE_LINK_AMOUNT = 5 ether;
}

contract HelperConfig is Script, CodeConstants {
    error HelperConfig__InvalidChainId();

    struct NetworkConfig {
        uint256 minimumDeposit;
        uint256 preloadedInterest;
        uint32 callbackGasLimit;
        uint256 termPeriod;
        address linkToken;
        address account;
    }

    NetworkConfig public localNetworkConfig;
    mapping(uint256 chainId => NetworkConfig) public networkConfig; //maps chainId to the NetworkConfig

    constructor() {
        //gets sepolia and local network config on deployment
        networkConfig[SEPOLIA_CHAIN_ID] = getSepoliaNetworkConfig();
    }

    function getConfig() public returns (NetworkConfig memory) {
        return getConfigByChainId(block.chainid);
    }

    function getConfigByChainId(
        uint256 chainId
    ) public returns (NetworkConfig memory) {
        if (chainId == SEPOLIA_CHAIN_ID) {
            console2.log("Deploying to SEPOLIA");
            return networkConfig[SEPOLIA_CHAIN_ID];
        } else if (chainId == LOCAL_CHAIN_ID) {
            console2.log("Deploying to Anvil");
            if (networkConfig[chainId].linkToken == address(0)) {
                networkConfig[chainId] = getOrCreateAnvilNetworkConfig();
            }
            return networkConfig[chainId];
        } else {
            revert HelperConfig__InvalidChainId();
        }
    }

    function getSepoliaNetworkConfig()
        public
        pure
        returns (NetworkConfig memory)
    {
        return
            NetworkConfig({
                minimumDeposit: MINIMUM_DEPOSIT,
                preloadedInterest: PRELOADED_INTEREST,
                callbackGasLimit: 500000,
                termPeriod: FIXED_DEPOSIT_TERM_PERIOD,
                linkToken: 0x779877A7B0D9E8603169DdbD7836e478b4624789, //chainlink token address
                account: 0x8C1074Aa2Bb05D632d5C5276b7ea2C21e4975aE6 //metamask address
            });
    }

    function getOrCreateAnvilNetworkConfig()
        public
        returns (NetworkConfig memory)
    {
        vm.startBroadcast();
        LinkToken linkToken = new LinkToken(); //Mocking LinkToken to anvil
        vm.stopBroadcast();

        NetworkConfig memory anvilConfig = NetworkConfig({
            minimumDeposit: MINIMUM_DEPOSIT,
            preloadedInterest: PRELOADED_INTEREST,
            callbackGasLimit: 500000,
            termPeriod: FIXED_DEPOSIT_TERM_PERIOD,
            linkToken: address(linkToken),
            account: LOCAL_DEPLOYER_ACCOUNT
        });
        networkConfig[LOCAL_CHAIN_ID] = anvilConfig;
        return anvilConfig;
    }
}
