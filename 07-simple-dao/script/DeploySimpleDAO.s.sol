// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import {Script} from "forge-std/Script.sol";
import {SimpleDAO} from "../src/SimpleDAO.sol";

contract DeploySimpleDAO is Script {
    function run() external returns (SimpleDAO) {
        vm.startBroadcast();
        SimpleDAO simpleDAO = new SimpleDAO();
        vm.stopBroadcast();

        return simpleDAO;
    }
}
