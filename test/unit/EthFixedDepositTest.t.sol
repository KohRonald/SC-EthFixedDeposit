// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EthFixedDeposit} from "src/EthFixedDeposit.sol";
import {DeployEthFixedDeposit} from "script/DeployEthFixedDeposit.s.sol";

contract EthFixedDepositTest is Test {
    EthFixedDeposit public ethFixedDeposit;

    function setUp() external {
        DeployEthFixedDeposit deployer = new DeployEthFixedDeposit();
        (ethFixedDeposit) = deployer.deployContract();
    }

    function testFixedDepositeInitalizesInOpenState() public view {
        assert(
            ethFixedDeposit.getFixedDepositState() ==
                EthFixedDeposit.FixedDepositState.OPEN
        );
    }
}
