// SPDX-License-Identifier: MIT

pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EthFixedDeposit} from "src/EthFixedDeposit.sol";
import {DeployEthFixedDeposit} from "script/DeployEthFixedDeposit.s.sol";
import {HelperConfig, CodeConstants} from "script/HelperConfig.s.sol";
import {Vm} from "lib/forge-std/src/Vm.sol";

contract EthFixedDepositTest is Test, CodeConstants {
    EthFixedDeposit public ethFixedDeposit;
    HelperConfig public helperConfig;

    address public USER = makeAddr("user");
    uint256 public constant STARTING_BALANCE = 5 ether;
    uint256 public constant INTEREST = 0.1 ether;

    /* Events */
    event FixedDepositStarted(
        address indexed userAddress,
        uint256 indexed depositValue
    );
    event FixedDepositEnded(uint256 indexed totalPayoutValue);
    event FixedDepositPayingOutInProgress();

    function setUp() external {
        vm.deal(LOCAL_DEPLOYER_ACCOUNT, 100 ether);

        // Only fund Sepolia account if on fork (detect via chainid or --fork-url flag)
        if (block.chainid == SEPOLIA_CHAIN_ID) {
            address sepoliaAccount = 0x8C1074Aa2Bb05D632d5C5276b7ea2C21e4975aE6;
            vm.deal(sepoliaAccount, 100 ether); // For deployment gas + value

            // Set LINK balance for sepoliaAccount (_balances at slot 0)
            bytes32 balanceSlot = keccak256(
                abi.encode(sepoliaAccount, uint256(0))
            );
            vm.store(
                SEPOLIA_LINK,
                balanceSlot,
                bytes32(uint256(FAKE_LINK_AMOUNT))
            );

            // Set allowance: sepoliaAccount approves registrar (_allowances at slot 1)
            // Formula: keccak256(abi.encode(spender, keccak256(abi.encode(owner, 1))))
            bytes32 ownerSlot = keccak256(
                abi.encode(sepoliaAccount, uint256(1))
            );
            bytes32 allowanceSlot = keccak256(
                abi.encode(SEPOLIA_AUTOMATION_REGISTRAR, ownerSlot)
            );
            vm.store(
                SEPOLIA_LINK,
                allowanceSlot,
                bytes32(uint256(FAKE_LINK_AMOUNT))
            );
        }

        DeployEthFixedDeposit deployer = new DeployEthFixedDeposit();
        (ethFixedDeposit, helperConfig) = deployer.deployContract();
        vm.deal(USER, STARTING_BALANCE);

        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();
    }

    modifier userEnterFixedDeposit() {
        vm.prank(USER);
        ethFixedDeposit.depositEth{value: MINIMUM_DEPOSIT}();
        _;
    }

    //Test Pattern: Arrange, Act, Assert

    ///////////////////////////
    //    Initialize Tests   //
    ///////////////////////////
    function testFixedDepositeInitalizesInOpenState() public view {
        assert(
            ethFixedDeposit.getFixedDepositState() ==
                EthFixedDeposit.FixedDepositState.OPEN
        );
    }

    function testFixedDepositInitalizesWithInterestPreLoaded() public view {
        assertGe(ethFixedDeposit.getTotalEthInFD(), 0.1 ether);
    }

    function testFixedDepositTimestampIsNotSetOnInitalize() public view {
        assertEq(ethFixedDeposit.getLastTimeStamp(), 0);
    }

    ////////////////////////////
    //      Deposit Tests     //
    ////////////////////////////
    function testFixedDepositTracksUser() public userEnterFixedDeposit {
        assertEq(ethFixedDeposit.getFixedDepositUser(), address(USER));
    }

    function testFixedDepositClosesAfterDeposit() public userEnterFixedDeposit {
        //cast with uint256 as assertEq only compares primitive types
        assertEq(
            uint256(ethFixedDeposit.getFixedDepositState()),
            uint256(EthFixedDeposit.FixedDepositState.CLOSED)
        );
    }

    function testFixedDespositTracksTimestamp() public userEnterFixedDeposit {
        vm.assertTrue(ethFixedDeposit.getLastTimeStamp() != 0);
    }

    function testFixedDepositDepositSuccess() public {
        vm.prank(USER);

        vm.expectEmit(true, true, false, false, address(ethFixedDeposit));
        emit FixedDepositStarted(USER, MINIMUM_DEPOSIT);

        ethFixedDeposit.depositEth{value: MINIMUM_DEPOSIT}();
    }

    function testFixedDespositNonUserDeposit() public userEnterFixedDeposit {
        address user2 = address(uint160(0));

        vm.expectRevert(
            EthFixedDeposit
                .EthFixedDeposit__FixedDepositContractIsOngoing
                .selector
        );
        hoax(user2, STARTING_BALANCE);
        ethFixedDeposit.depositEth{value: MINIMUM_DEPOSIT}();
    }

    /////////////////////////////
    //      Withdraw Tests     //
    /////////////////////////////
    function testSuccessfulFixedDepositWithdrawl()
        public
        userEnterFixedDeposit
    {
        uint256 contractStartingBalance = address(ethFixedDeposit).balance;
        uint256 userStartingBalance = address(USER).balance;

        vm.expectEmit(true, false, false, false, address(ethFixedDeposit));
        emit FixedDepositEnded(contractStartingBalance);

        vm.prank(USER);
        ethFixedDeposit.withdrawEth(); //essentially tests _executePayout();

        uint256 contractEndingBalance = address(ethFixedDeposit).balance;
        uint256 userEndingBalance = address(USER).balance;

        assertEq(contractEndingBalance, 0);
        assertEq(
            userEndingBalance,
            userStartingBalance + MINIMUM_DEPOSIT + INTEREST
        );
    }

    function testFixedDepositNonUserWithdrawl() public userEnterFixedDeposit {
        address user2 = address(uint160(0));
        vm.expectRevert(
            EthFixedDeposit
                .EthFixedDeposit__OnlyFixedDepositUserCanCallThisFunction
                .selector
        );

        vm.prank(user2);
        ethFixedDeposit.withdrawEth();
    }

    function testFixedDepositOpenStateAfterWithdrawl()
        public
        userEnterFixedDeposit
    {
        vm.prank(USER);
        ethFixedDeposit.withdrawEth();
        assertEq(
            uint256(ethFixedDeposit.getFixedDepositState()),
            uint256(EthFixedDeposit.FixedDepositState.OPEN)
        );
    }

    function testFixedDepositUserRemovedAfterWithdrawl()
        public
        userEnterFixedDeposit
    {
        vm.prank(USER);
        ethFixedDeposit.withdrawEth();
        assertEq(ethFixedDeposit.getFixedDepositUser(), address(0));
    }

    /////////////////////////////
    //       Upkeep Tests      //
    /////////////////////////////
    function testPerformUpkeep() public userEnterFixedDeposit {
        //Fast-forward time to trigger upkeep condition
        vm.warp(block.timestamp + FIXED_DEPOSIT_TERM_PERIOD + 1);
        vm.roll(block.number + 1);

        //Call checkUpkeep() manually
        (bool upkeepNeeded, ) = ethFixedDeposit.checkUpkeep("");
        assertTrue(upkeepNeeded);

        vm.expectEmit(false, false, false, false, address(ethFixedDeposit));
        emit FixedDepositPayingOutInProgress();

        vm.recordLogs();
        ethFixedDeposit.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();

        bytes32 expectedTopic = keccak256("FixedDepositPayingOutInProgress()");
        bool foundEvent = entries[0].topics[0] == expectedTopic;

        assertTrue(
            foundEvent,
            "Expected FixedDepositPayingOutInProgress event"
        );
    }
}
