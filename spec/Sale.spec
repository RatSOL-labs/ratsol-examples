// Specification of src/Sale.sol, checked by ratsol-lean against solc's Yul for the contract.
//
// An immutable is named like a state variable. A function's clauses hold for all values of the
// immutables for which the invariant holds, and any address of the contract, address(this); that the
// constructor sets such values is a separate theorem about the deployment. Each function's clauses
// say when a call reverts (reverts_if: exactly then) and what holds after a call that does not
// (ensures).
spec Sale {
  // So the check on __self never makes a call of the contract itself revert.
  invariant __self == address(this);
  invariant price != 0;
  invariant sold <= cap;

  // Buying is for the exact price, and never more than what is left.
  function buy(uint256 amount) {
    reverts_if closed;
    reverts_if sold + amount > cap;
    reverts_if msg.value != amount * price;
    ensures sold == old(sold) + amount;
    ensures !closed;
  }

  // Only the seller can close the sale; it is not payable.
  function close() {
    reverts_if msg.value != 0;
    reverts_if msg.sender != seller;
    ensures closed;
    ensures sold == old(sold);
  }

  // The getters. __self is private and has none.
  function seller() returns (address) {
    reverts_if msg.value != 0;
    ensures result == seller;
  }

  function cap() returns (uint128) {
    reverts_if msg.value != 0;
    ensures result == cap;
  }

  function price() returns (uint96) {
    reverts_if msg.value != 0;
    ensures result == price;
  }

  function sold() returns (uint256) {
    reverts_if msg.value != 0;
    ensures result == sold;
    ensures sold == old(sold) && closed == old(closed);
  }

  function closed() returns (bool) {
    reverts_if msg.value != 0;
    ensures result == closed;
    ensures sold == old(sold) && closed == old(closed);
  }
}
