// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console2} from "forge-std/Script.sol";
import {EthFixedDeposit} from "src/EthFixedDeposit.sol";
import {HelperConfig, CodeConstants} from "script/HelperConfig.s.sol";
import {FundUpkeep} from "script/Interactions.s.sol";

interface AutomationRegistrarInterface {
    struct RegistrationParams {
        string name;
        bytes encryptedEmail;
        address upkeepContract;
        uint32 gasLimit;
        address adminAddress;
        uint8 triggerType;
        bytes checkData;
        bytes triggerConfig;
        bytes offchainConfig;
        uint96 amount;
    }

    function registerUpkeep(
        RegistrationParams calldata requestParams
    ) external returns (uint256);
}

interface ILinkToken {
    function approve(address spender, uint256 amount) external returns (bool);
}

contract DeployEthFixedDeposit is Script, CodeConstants {
    uint96 constant AMOUNT_OF_LINK_TO_FUND_UPKEEP = 1 ether;

    function deployContract() public returns (EthFixedDeposit, HelperConfig) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory config = helperConfig.getConfig();

        //config.account is the account that is deploying the contract
        vm.startBroadcast(config.account);

        EthFixedDeposit ethFixedDeposit = new EthFixedDeposit{
            value: config.preloadedInterest
        }(config.minimumDeposit, config.termPeriod);

        uint256 upkeepId = 0;

        //Register Upkeep for Automation
        //Set up registrar interface
        if (block.chainid != 31337) {
            //Fund Account w/ Link
            FundUpkeep fundUpkeep = new FundUpkeep();
            fundUpkeep.fundAccountWithLink(config.linkToken, config.account);

            //Approves the registrar to spend LINK from your account**
            ILinkToken(config.linkToken).approve(
                SEPOLIA_AUTOMATION_REGISTRAR,
                AMOUNT_OF_LINK_TO_FUND_UPKEEP
            );

            AutomationRegistrarInterface registrar = AutomationRegistrarInterface(
                    SEPOLIA_AUTOMATION_REGISTRAR
                );

            //Prepare registration parameters
            AutomationRegistrarInterface.RegistrationParams memory params = AutomationRegistrarInterface
                .RegistrationParams({
                    name: "EthFixedDeposit Upkeep",
                    encryptedEmail: "",
                    upkeepContract: address(ethFixedDeposit),
                    gasLimit: config.callbackGasLimit,
                    adminAddress: config.account,
                    triggerType: 0, // 0 = conditional (time or state-based)
                    checkData: "",
                    triggerConfig: "",
                    offchainConfig: "",
                    amount: AMOUNT_OF_LINK_TO_FUND_UPKEEP
                });

            // Register the upkeep
            upkeepId = registrar.registerUpkeep(params);
            console2.log("Upkeep registered with ID:", upkeepId);
        } else {
            console2.log(
                "Deploying on local chain, skipping upkeep registration"
            );
        }

        vm.stopBroadcast();
        console2.log("EthFixedDeposit deployed at:", address(ethFixedDeposit));

        return (ethFixedDeposit, helperConfig);
    }

    function run() external {
        deployContract();
    }
}
