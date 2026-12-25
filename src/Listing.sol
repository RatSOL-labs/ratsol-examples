// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// An offer by its `seller`, with state variables of several widths: `seller` and a `uint96` price
/// fill slot 0; a `uint64` expiry, a `uint8` count of extensions and a `bytes4` tag share slot 1; the
/// `bytes32` hash of the terms fills slot 2.
/// `solc` keeps a `bytes4` in the high bytes of a word, in calldata, in return data and on the stack,
/// but in the low bytes of its field in storage, so every read and write of `tag` shifts it.
contract Listing {
    address public seller;
    uint96 public price;
    uint64 public expiry;
    uint8 public extensions;
    bytes4 public tag;
    bytes32 public terms;

    constructor() {
        seller = msg.sender;
    }

    function raise(uint96 by) external {
        require(msg.sender == seller, "not seller");
        price += by;
    }

    function extend(uint64 until) external {
        require(msg.sender == seller, "not seller");
        require(until > expiry, "not later");
        expiry = until;
        extensions += 1;
    }

    function describe(bytes4 newTag, bytes32 newTerms) external {
        require(msg.sender == seller, "not seller");
        tag = newTag;
        terms = newTerms;
    }

    function isTagged(bytes4 t) external view returns (bool) {
        return tag == t;
    }
}
