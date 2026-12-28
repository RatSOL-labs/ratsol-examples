// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {CappedCounter} from "../src/CappedCounter.sol";
import {CappedCounterBuggy} from "../src/mutants/CappedCounterBuggy.sol";

contract CappedCounterTest {
    function isError(bytes memory ret, string memory message) internal pure returns (bool) {
        return keccak256(ret) == keccak256(abi.encodeWithSignature("Error(string)", message));
    }

    function test_1_addsUpToTheCap() public {
        CappedCounter c = new CappedCounter(10);
        c.add(4);
        c.add(6);
        require(c.count() == 10 && c.cap() == 10);
    }

    function test_2_overTheCapReverts() public {
        CappedCounter c = new CappedCounter(10);
        c.add(4);
        (bool ok, bytes memory ret) = address(c).call(abi.encodeCall(c.add, (7)));
        require(!ok && isError(ret, "over the cap") && c.count() == 4);
    }

    function test_3_overflowReverts() public {
        CappedCounter c = new CappedCounter(type(uint256).max);
        c.add(1);
        (bool ok,) = address(c).call(abi.encodeCall(c.add, (type(uint256).max)));
        require(!ok && c.count() == 1);
    }

    function test_4_mutantGoesOverTheCap() public {
        CappedCounterBuggy c = new CappedCounterBuggy(10);
        c.add(11);
        require(c.count() == 11);
    }
}
