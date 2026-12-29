// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Lending} from "../src/Lending.sol";
import {LendingBuggy} from "../src/mutants/LendingBuggy.sol";

contract LendingTest {
    Lending lending = new Lending(100);

    function test_1_constructorSetsLimits() public view {
        (uint128 maxDebt, bool paused, address keeper) = lending.limits();
        require(maxDebt == 100 && !paused && keeper == address(this));
    }

    function test_2_depositAndBorrow() public {
        lending.advance();
        lending.deposit(50);
        lending.borrow(20);
        Lending.Position memory p = lending.positionOf(address(this));
        require(p.amount == 50 && p.debt == 20 && p.lastUpdate == 1);
    }

    function test_3_borrowIsCappedByTheDeposit() public {
        lending.deposit(50);
        lending.borrow(30);
        try lending.borrow(30) {
            revert("borrowed more than the deposit");
        } catch {}
    }

    function test_4_borrowIsCappedByTheLimit() public {
        lending.deposit(200);
        lending.borrow(100);
        try lending.borrow(1) {
            revert("borrowed more than the limit");
        } catch {}
    }

    function test_5_setLimitsPauses() public {
        lending.setLimits(Lending.Limits({maxDebt: 10, paused: true, keeper: address(1)}));
        lending.deposit(50);
        try lending.borrow(1) {
            revert("borrowed while paused");
        } catch {}
        try lending.setLimits(Lending.Limits({maxDebt: 10, paused: false, keeper: address(this)})) {
            revert("no longer the keeper");
        } catch {}
    }

    function test_6_closeDeletesThePosition() public {
        lending.advance();
        lending.deposit(50);
        lending.close();
        (uint128 amount, uint128 debt, uint64 lastUpdate) = lending.positions(address(this));
        require(amount == 0 && debt == 0 && lastUpdate == 0);
    }

    function test_7_mutantBorrowsMoreThanTheDeposit() public {
        LendingBuggy buggy = new LendingBuggy(100);
        buggy.deposit(50);
        buggy.borrow(30);
        buggy.borrow(30);
        (uint128 amount, uint128 debt,) = buggy.positions(address(this));
        require(amount == 50 && debt == 60);
    }
}
