// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Gate} from "../src/Gate.sol";
import {GateBuggy} from "../src/mutants/GateBuggy.sol";

interface Vm {
    function prank(address) external;
}

contract GateTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant BOB = address(0xB0B);

    function isError(bytes memory ret, string memory message) internal pure returns (bool) {
        return keccak256(ret) == keccak256(abi.encodeWithSignature("Error(string)", message));
    }

    function test_1_passIsCountedAfterTheBody() public {
        Gate g = new Gate();
        g.setOpen(true);
        require(g.pass() == 0 && g.passes() == 1);
        require(g.pass() == 1 && g.passes() == 2);
    }

    function test_2_closedReverts() public {
        Gate g = new Gate();
        (bool ok, bytes memory ret) = address(g).call(abi.encodeCall(g.pass, ()));
        require(!ok && isError(ret, "closed") && g.passes() == 0);
    }

    function test_3_onlyTheKeeperOpens() public {
        Gate g = new Gate();
        vm.prank(BOB);
        (bool ok, bytes memory ret) = address(g).call(abi.encodeCall(g.setOpen, (true)));
        require(!ok && isError(ret, "not keeper") && !g.open());
    }

    function test_4_mutantPassesWhileClosed() public {
        GateBuggy g = new GateBuggy();
        g.pass();
        require(!g.open() && g.passes() == 1);
    }
}
