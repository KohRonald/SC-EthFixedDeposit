// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title EthFixedDeposit Contract
/// @author Ronald Koh
/// @notice Locks user ETH deposit (one time deposit), and payout ETH + interest after a predefined period
/// @dev Implements Chainlink VRFv2.5
/// For simplicity, ETH interest is preloaded on deployment
/// Payout is automatically triggered with chainlink's automation

contract EthFixedDeposit {
    /* Errors */
    error EthFixedDeposit__OnlyFixedDepositUserCanCallThisFunction();
    error EthFixedDeposit__FixedDepositBalanceIsEmpty();
    error EthFixedDeposit__FixedDepositContractIsOngoing();
    error EthFixedDeposit__NotEnoughEthForFixedDeposit();
    error EthFixedDeposit__PayoutFailed();

    /* Type Declarations */
    enum FixedDepositState {
        OPEN,
        CLOSED
    }

    /* State Variables */
    uint256 private constant MINIMUM_DEPOSIT = 0.1 ether;
    uint256 private constant INTEREST = 0.1 ether;
    address private s_fixedDepositUser;
    uint256 private s_lastTimestamp;
    uint256 private immutable I_TERM_PERIOD;
    FixedDepositState private s_FixedDepositState;

    /* Events */
    event FixedDepositStarted(
        address indexed userAddress,
        uint256 indexed depositValue
    );
    event FixedDepositEnded(uint256 indexed totalPayoutValue);

    //payable to send ETH on deployment
    constructor(uint256 termPeriod, address vrfCoordinator) payable {
        I_TERM_PERIOD = termPeriod;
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
        if (msg.value <= MINIMUM_DEPOSIT)
            revert EthFixedDeposit__NotEnoughEthForFixedDeposit();

        s_fixedDepositUser = address(msg.sender);
        s_FixedDepositState = FixedDepositState.CLOSED;
        s_lastTimestamp = block.timestamp;
        emit FixedDepositStarted(address(msg.sender), msg.value);
    }

    function withdrawEth() public payable onlyOwner {
        if (address(this).balance == 0)
            revert EthFixedDeposit__FixedDepositBalanceIsEmpty();

        uint256 fixedDepositValuePlusInterest = address(this).balance;

        s_fixedDepositUser = address(0);
        s_FixedDepositState = FixedDepositState.OPEN;

        emit FixedDepositEnded(fixedDepositValuePlusInterest);

        (bool success, ) = payable(s_fixedDepositUser).call{
            value: fixedDepositValuePlusInterest
        }("");
        if (!success) revert EthFixedDeposit__PayoutFailed();
    }

    function checkUpkeep(
        bytes memory
    ) public view returns (bool upkeepNeeded, bytes memory) {
        bool fixedDepositTermCompleted = s_lastTimestamp - block.timestamp >=
            I_TERM_PERIOD;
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
