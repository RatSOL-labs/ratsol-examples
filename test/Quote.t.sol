// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Quote} from "../src/Quote.sol";
import {QuoteBuggy} from "../src/mutants/QuoteBuggy.sol";

contract QuoteTest {
    function test_1_belowTheLimit() public {
        (uint256 amountOut, bool capped) = new Quote(100, 3).quote(99);
        require(amountOut == 297 && !capped);
    }

    function test_2_atTheLimit() public {
        (uint256 amountOut, bool capped) = new Quote(100, 3).quote(100);
        require(amountOut == 300 && !capped);
    }

    function test_3_aboveTheLimit() public {
        (uint256 amountOut, bool capped) = new Quote(100, 3).quote(101);
        require(amountOut == 300 && capped);
    }

    function test_4_terms() public {
        (uint128 limit, uint64 rate) = new Quote(100, 3).terms();
        require(limit == 100 && rate == 3);
    }

    function test_5_mutantCapsAtTheLimit() public {
        (uint256 amountOut, bool capped) = new QuoteBuggy(100, 3).quote(100);
        require(amountOut == 300 && capped);
    }
}
