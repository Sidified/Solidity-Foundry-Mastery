# SimpleDAO Makefile

# Default network (Anvil local)
-include .env
.PHONY: install build test test-unit test-integration deploy-local create-proposal vote


install:
	forge install

build:
	forge build

test:
	forge test 

test-unit:
	forge test --match-path test/unit/*.sol -vv

test-integration:
	forge test --match-path test/Integrations/*.sol -vv

deploy-local:
	forge script script/DeploySimpleDAO.s.sol --rpc-url ${RPC_URL} --private-key ${PRIVATE_KEY} --broadcast


create-proposal:
	forge script script/SimpleDAOInteractions.s.sol:CreateProposal --rpc-url ${RPC_URL} --broadcast

vote:
	forge script script/SimpleDAOInteractions.s.sol:VoteOnProposal --rpc-url ${RPC_URL} --broadcast

