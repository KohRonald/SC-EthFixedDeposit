-include .env

.PHONY: all test clean deploy fund help install snapshot format anvil 

all: clean remove install update build

build :; forge build

clean :; forge clean

test :; forge test -vvvv

test-sepolia :; forge test --fork-url $(SEPOLIA_RPC_URL) -vvvv

coverage :; forge coverage

install :; forge install smartcontractkit/chainlink-brownie-contracts@1.3.0 && forge install transmissions11/solmate@v6

deploy-anvil :
	@forge script script/DeployEthFixedDeposit.s.sol:DeployEthFixedDeposit --rpc-url $(ANVIL_RPC_URL) --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80 --broadcast -vvvv

 deploy-sepolia :
	@forge script script/DeployEthFixedDeposit.s.sol:DeployEthFixedDeposit --rpc-url $(SEPOLIA_RPC_URL) --account sepoliaTestnetKey --broadcast --verify --etherscan-api-key $(ETHERSCAN_API_KEY) -vvvv