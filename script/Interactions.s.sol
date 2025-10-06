// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console2} from "forge-std/Script.sol";
import {LinkToken} from "test/mocks/LinkToken.sol";
import {CodeConstants} from "script/HelperConfig.s.sol";

interface ILinkToken {
    function transfer(address to, uint256 amount) external returns (bool);
    // Some mocks also have a 'mint' function for simplicity in testing
    // function mint(address to, uint256 amount) external;
}

contract FundUpkeep is Script, CodeConstants {
    function fundAccountWithLink(address linkToken, address account) public {
        console2.log("Funding on chainId: ", block.chainid);

        if (block.chainid == LOCAL_CHAIN_ID) {
            vm.startBroadcast();
            // Use the transfer function of the deployed mock LinkToken
            ILinkToken(address(linkToken)).transfer(
                LOCAL_DEPLOYER_ACCOUNT,
                LINK_FUND_AMOUNT * 100
            );
            vm.stopBroadcast();
            console2.log("Funding deployerAccount: ", LOCAL_DEPLOYER_ACCOUNT);
        }
    }
}
