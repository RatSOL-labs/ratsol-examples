// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

import {Position} from "../src/Position.sol";
import {PositionBuggy} from "../src/mutants/PositionBuggy.sol";

interface Vm {
    function prank(address) external;
    function deal(address, uint256) external;
    function store(address, bytes32, bytes32) external;
    function load(address, bytes32) external view returns (bytes32);
}

/// Storage is read and set with vm.load and vm.store as whole slots, following Solidity's storage
/// layout: slot 0 holds `pnl`; slot 1 holds `tick` in its low 24 bits, `lower` in the 24 bits above
/// them and `keeper` in the 160 bits above those.
contract PositionTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256("hevm cheat code")))));
    address constant ALICE = address(0xA11CE);
    address constant BOB = address(0xB0B);

    /// Sets both slots, with ALICE as the keeper.
    function setStorage(address p, int256 pnl, int24 tick, int24 lower) internal {
        vm.store(p, bytes32(uint256(0)), bytes32(uint256(pnl)));
        vm.store(p, bytes32(uint256(1)), slot1(tick, lower));
    }

    function slot1(int24 tick, int24 lower) internal pure returns (bytes32) {
        return bytes32(
            uint256(uint24(tick)) | (uint256(uint24(lower)) << 24) | (uint256(uint160(ALICE)) << 48)
        );
    }

    function send(address p, address from, uint256 value, bytes memory data)
        internal
        returns (bool ok, bytes memory ret)
    {
        vm.deal(from, value);
        vm.prank(from);
        (ok, ret) = p.call{value: value}(data);
    }

    function isPanic(bytes memory ret, uint256 code) internal pure returns (bool) {
        return keccak256(ret) == keccak256(abi.encodeWithSignature("Panic(uint256)", code));
    }

    function isError(bytes memory ret, string memory message) internal pure returns (bool) {
        return keccak256(ret) == keccak256(abi.encodeWithSignature("Error(string)", message));
    }

    function test_1_settleLoss() public {
        Position p = new Position();
        setStorage(address(p), 5, -7, -10);
        (bool ok,) = send(address(p), ALICE, 0, abi.encodeCall(Position.settle, (-8)));
        require(ok);
        require(p.pnl() == -3);
        require(vm.load(address(p), bytes32(uint256(1))) == slot1(-7, -10));
    }

    function test_2_settleOverflowReverts() public {
        Position p = new Position();
        setStorage(address(p), type(int256).max, 0, 0);
        (bool ok, bytes memory ret) = send(address(p), ALICE, 0, abi.encodeCall(Position.settle, (1)));
        require(!ok && isPanic(ret, 0x11));
        setStorage(address(p), type(int256).min, 0, 0);
        (ok, ret) = send(address(p), ALICE, 0, abi.encodeCall(Position.settle, (-1)));
        require(!ok && isPanic(ret, 0x11));
        require(p.pnl() == type(int256).min);
    }

    function test_3_chargeFeeAndRebate() public {
        Position p = new Position();
        setStorage(address(p), -3, 0, 0);
        (bool ok,) = send(address(p), ALICE, 0, abi.encodeCall(Position.charge, (2)));
        require(ok);
        require(p.pnl() == -5);
        (ok,) = send(address(p), ALICE, 0, abi.encodeCall(Position.charge, (-9)));
        require(ok);
        require(p.pnl() == 4);
    }

    function test_4_chargeOverflowReverts() public {
        Position p = new Position();
        setStorage(address(p), 0, 0, 0);
        (bool ok, bytes memory ret) =
            send(address(p), ALICE, 0, abi.encodeCall(Position.charge, (type(int256).min)));
        require(!ok && isPanic(ret, 0x11));
    }

    function test_5_otherCannotSettleOrCharge() public {
        Position p = new Position();
        setStorage(address(p), 5, 0, 0);
        (bool ok, bytes memory ret) = send(address(p), BOB, 0, abi.encodeCall(Position.settle, (-8)));
        require(!ok && isError(ret, "not keeper"));
        (ok, ret) = send(address(p), BOB, 0, abi.encodeCall(Position.charge, (8)));
        require(!ok && isError(ret, "not keeper"));
        require(p.pnl() == 5);
    }

    function test_6_moveTickKeepsNeighbours() public {
        Position p = new Position();
        setStorage(address(p), 5, 3, -10);
        (bool ok,) = send(address(p), BOB, 0, abi.encodeCall(Position.moveTick, (-10)));
        require(ok);
        require(vm.load(address(p), bytes32(uint256(1))) == slot1(-10, -10));
        require(p.pnl() == 5);
    }

    function test_7_moveTickBelowLowerReverts() public {
        Position p = new Position();
        setStorage(address(p), 0, 3, 2);
        (bool ok, bytes memory ret) = send(address(p), BOB, 0, abi.encodeCall(Position.moveTick, (-1)));
        require(!ok && isError(ret, "below lower"));
        require(p.tick() == 3);
    }

    function test_8_shift() public {
        Position p = new Position();
        setStorage(address(p), 0, 3, -10);
        (bool ok,) = send(address(p), BOB, 0, abi.encodeCall(Position.shift, (-5)));
        require(ok);
        require(vm.load(address(p), bytes32(uint256(1))) == slot1(-2, -10));
    }

    function test_9_shiftOverflowReverts() public {
        Position p = new Position();
        setStorage(address(p), 0, type(int24).min, 0);
        (bool ok, bytes memory ret) = send(address(p), BOB, 0, abi.encodeCall(Position.shift, (-1)));
        require(!ok && isPanic(ret, 0x11));
        setStorage(address(p), 0, type(int24).max, 0);
        (ok, ret) = send(address(p), BOB, 0, abi.encodeCall(Position.shift, (1)));
        require(!ok && isPanic(ret, 0x11));
        require(p.tick() == type(int24).max);
    }

    /// The word of an `int24` has its sign in every bit above the 24.
    function test_10_dirtyInt24Reverts() public {
        Position p = new Position();
        setStorage(address(p), 0, 3, -10);
        (bool ok,) =
            send(address(p), BOB, 0, abi.encodeWithSelector(Position.shift.selector, uint256(0xffffff)));
        require(!ok);
        require(p.tick() == 3);
    }

    function test_11_valueReverts() public {
        Position p = new Position();
        setStorage(address(p), 0, 3, -10);
        (bool ok,) = send(address(p), BOB, 1, abi.encodeCall(Position.shift, (1)));
        require(!ok);
        require(p.tick() == 3);
    }

    function test_12_getters() public {
        Position p = new Position();
        setStorage(address(p), -5, -7, -10);
        require(p.pnl() == -5 && p.tick() == -7 && p.lower() == -10 && p.keeper() == ALICE);
    }

    function test_13_constructorSetsKeeper() public {
        vm.prank(ALICE);
        Position p = new Position();
        require(keccak256(address(p).code) == keccak256(type(Position).runtimeCode));
        require(p.pnl() == 0 && vm.load(address(p), bytes32(uint256(1))) == slot1(0, 0));
    }

    function test_14_mutantIgnoresLoss() public {
        PositionBuggy p = new PositionBuggy();
        setStorage(address(p), 5, 0, 0);
        (bool ok,) = send(address(p), ALICE, 0, abi.encodeCall(Position.settle, (-8)));
        require(ok);
        require(p.pnl() == 5);
    }
}
