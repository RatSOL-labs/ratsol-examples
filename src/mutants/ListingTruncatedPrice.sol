// SPDX-License-Identifier: Apache-2.0
pragma solidity 0.8.39;

/// Mutant of `Listing`: `raise` adds in 256 bits and truncates the sum to `uint96`, so a price that
/// does not fit wraps around instead of reverting.
contract ListingTruncatedPrice {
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
        price = uint96(uint256(price) + by);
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
