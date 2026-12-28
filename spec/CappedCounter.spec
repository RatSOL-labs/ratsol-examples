spec CappedCounter {
  invariant count <= cap;

  function count() returns (uint256) {
    reverts_if msg.value != 0;
    ensures result == count;
    ensures count == old(count) && cap == old(cap);
  }

  function cap() returns (uint256) {
    reverts_if msg.value != 0;
    ensures result == cap;
    ensures count == old(count) && cap == old(cap);
  }

  function add(uint256 n) {
    reverts_if msg.value != 0;
    reverts_if count + n > cap;
    ensures count == old(count) + n;
    ensures cap == old(cap);
  }
}
