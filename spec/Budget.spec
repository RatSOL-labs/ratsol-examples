spec Budget {
  function owner() returns (address) {
    reverts_if msg.value != 0;
    ensures result == owner;
    ensures owner == old(owner) && left == old(left);
  }

  function left() returns (uint256) {
    reverts_if msg.value != 0;
    ensures result == left;
    ensures owner == old(owner) && left == old(left);
  }

  function spend(uint256 amount) {
    reverts_if msg.value != 0;
    reverts_if msg.sender != owner;
    reverts_if amount > left;
    ensures left == old(left) - amount;
    ensures owner == old(owner);
  }
}
