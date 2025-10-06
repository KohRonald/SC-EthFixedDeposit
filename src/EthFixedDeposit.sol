// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {AutomationCompatibleInterface} from "@chainlink/automation/AutomationCompatible.sol";

/// @title EthFixedDeposit Contract
/// @author Ronald Koh
/// @notice Locks user ETH deposit (one time deposit), and payout ETH + interest after a predefined period
/// @dev Implements Chainlink AutomationCompatibleInterface
/// For simplicity, ETH interest is preloaded on deployment
/// Payout is automatically triggered with chainlink's automation

contract EthFixedDeposit is AutomationCompatibleInterface {
    /* Errors */
    error EthFixedDeposit__OnlyFixedDepositUserCanCallThisFunction();
    error EthFixedDeposit__FixedDepositBalanceIsEmpty();
    error EthFixedDeposit__FixedDepositContractIsOngoing();
    error EthFixedDeposit__NotEnoughEthForFixedDeposit();
    error EthFixedDeposit__UpkeepNotNeeded(
        uint256 balance,
        uint256 fixedDepositState
    );
    error EthFixedDeposit__PayoutFailed();

    /* Type Declarations */
    enum FixedDepositState {
        OPEN,
        CLOSED,
        PAYING_OUT
    }

    /* State Variables */
    uint256 private constant INTEREST = 0.1 ether;
    address private s_fixedDepositUser;
    uint256 private s_lastTimestamp;
    uint256 private immutable I_MINIMUM_DEPOSIT;
    uint256 private immutable I_TERM_PERIOD;
    FixedDepositState private s_FixedDepositState;

    /* Events */
    event FixedDepositStarted(
        address indexed userAddress,
        uint256 indexed depositValue
    );
    event FixedDepositPayingOutInProgress();
    event FixedDepositEnded(uint256 indexed totalPayoutValue);

    //payable to send ETH on deployment
    constructor(uint256 minimumDeposit, uint256 termPeriod) payable {
        I_TERM_PERIOD = termPeriod;
        I_MINIMUM_DEPOSIT = minimumDeposit;
    }

    modifier onlyOwner() {
        if (address(msg.sender) != s_fixedDepositUser) {
            revert EthFixedDeposit__OnlyFixedDepositUserCanCallThisFunction();
        }
        _;
    }

    //Function Pattern: Checks, Effects, Interactions
    function depositEth() public payable {
        if (s_FixedDepositState == FixedDepositState.CLOSED)
            revert EthFixedDeposit__FixedDepositContractIsOngoing();
        if (msg.value < I_MINIMUM_DEPOSIT)
            revert EthFixedDeposit__NotEnoughEthForFixedDeposit();

        s_fixedDepositUser = address(msg.sender);
        s_FixedDepositState = FixedDepositState.CLOSED;
        s_lastTimestamp = block.timestamp;
        emit FixedDepositStarted(address(msg.sender), msg.value);
    }

    function _executePayout() internal {
        if (address(this).balance == 0)
            revert EthFixedDeposit__FixedDepositBalanceIsEmpty();

        address payoutAddress = s_fixedDepositUser;
        uint256 totalPayout = address(this).balance;

        s_fixedDepositUser = address(0);
        s_FixedDepositState = FixedDepositState.OPEN;

        emit FixedDepositEnded(totalPayout);

        (bool success, ) = payable(payoutAddress).call{value: totalPayout}("");
        if (!success) revert EthFixedDeposit__PayoutFailed();
    }

    //For owner override, ignores term duration
    function withdrawEth() public onlyOwner {
        _executePayout();
    }

    //Chainlink calls this function periodically to check if conditions layed out in the contract are met
    function checkUpkeep(
        bytes memory
    ) public view returns (bool upkeepNeeded, bytes memory) {
        bool fixedDepositTermCompleted = block.timestamp - s_lastTimestamp >=
            I_TERM_PERIOD &&
            address(this).balance > 0;
        return (fixedDepositTermCompleted, "0x0");
    }

    //Chainlink executes this when checkUpkeep returns true
    function performUpkeep(bytes calldata) external {
        (bool upkeepNeeded, ) = checkUpkeep("");
        if (!upkeepNeeded) {
            revert EthFixedDeposit__UpkeepNotNeeded(
                address(this).balance,
                uint256(s_FixedDepositState)
            );
        }
        s_FixedDepositState = FixedDepositState.PAYING_OUT;
        emit FixedDepositPayingOutInProgress();

        _executePayout();
    }

    /* Getters */
    function getTotalEthInFD() public view returns (uint256) {
        return address(this).balance;
    }

    function getFixedDepositUser() public view returns (address) {
        return s_fixedDepositUser;
    }

    function getFixedDepositState() public view returns (FixedDepositState) {
        return s_FixedDepositState;
    }

    function getLastTimeStamp() public view returns (uint256) {
        return s_lastTimestamp;
    }
}
