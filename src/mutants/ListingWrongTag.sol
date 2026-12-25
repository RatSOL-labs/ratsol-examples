// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Mutant of `Listing`: `describe` takes the tag from the first four bytes of the terms, which is what
/// `bytes4(...)` keeps of a `bytes32`, and ignores `newTag`.
contract ListingWrongTag {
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
        tag = bytes4(newTerms);
        terms = newTerms;
    }

    function isTagged(bytes4 t) external view returns (bool) {
        return tag == t;
    }
}
