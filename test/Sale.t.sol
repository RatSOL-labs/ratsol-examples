// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Sale} from "../src/Sale.sol";
import {SaleOversold} from "../src/mutants/SaleOversold.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
}

/// Runs the code of another contract with `delegatecall`, at its own address.
contract SaleProxy {
    function run(address code, bytes memory data) external returns (bool ok, bytes memory ret) {
        (ok, ret) = code.delegatecall(data);
    }
}

contract SaleTest {
    Vm constant vm = Vm(0x7109709ECfa91a80626fF3989D68f67F5b1DD12D);
    address constant SELLER = address(0x5E11E);
    address constant BOB = address(0xB0B);

    function deploy(uint128 cap, uint96 price) internal returns (Sale s) {
        vm.prank(SELLER);
        s = new Sale(cap, price);
    }

    function buy(address s, uint256 amount, uint256 value) internal returns (bool ok) {
        vm.deal(BOB, value);
        vm.prank(BOB);
        (ok,) = s.call{value: value}(abi.encodeCall(Sale.buy, (amount)));
    }

    function test_1_constructorSetsImmutables() public {
        Sale s = deploy(10, 3);
        require(s.seller() == SELLER && s.cap() == 10 && s.price() == 3);
        require(s.sold() == 0 && !s.closed());
    }

    function test_2_noPriceReverts() public {
        try new Sale(10, 0) {
            revert("deployed");
        } catch {}
    }

    function test_3_buyUpToTheCap() public {
        Sale s = deploy(10, 3);
        require(buy(address(s), 4, 12) && s.sold() == 4);
        require(!buy(address(s), 7, 21));
        require(buy(address(s), 6, 18) && s.sold() == 10);
        require(!buy(address(s), 1, 3));
    }

    function test_4_wrongValueReverts() public {
        Sale s = deploy(10, 3);
        require(!buy(address(s), 4, 11) && !buy(address(s), 4, 13));
    }

    function test_5_onlySellerCloses() public {
        Sale s = deploy(10, 3);
        vm.prank(BOB);
        (bool ok, bytes memory ret) = address(s).call(abi.encodeCall(Sale.close, ()));
        require(!ok && bytes4(ret) == Sale.NotSeller.selector);
        vm.prank(SELLER);
        s.close();
        require(s.closed() && !buy(address(s), 1, 3));
    }

    function test_6_delegatedCloseReverts() public {
        Sale s = deploy(10, 3);
        (bool ok, bytes memory ret) = new SaleProxy().run(address(s), abi.encodeCall(Sale.close, ()));
        require(!ok && bytes4(ret) == Sale.Delegated.selector);
    }

    function test_7_mutantSellsMoreThanTheCap() public {
        SaleOversold s = new SaleOversold(10, 3);
        require(buy(address(s), 10, 30) && buy(address(s), 1, 3));
        require(s.sold() == 11 && s.sold() > s.cap());
    }
}
