spec Receiver {
  function received() returns (uint256) {
    reverts_if msg.value != 0;
    ensures result == received;
    ensures received == old(received) && fallbackCalls == old(fallbackCalls);
  }

  function fallbackCalls() returns (uint256) {
    reverts_if msg.value != 0;
    ensures result == fallbackCalls;
    ensures received == old(received) && fallbackCalls == old(fallbackCalls);
  }

  receive() {
    reverts_if received + msg.value > type(uint256).max;
    ensures received == old(received) + msg.value;
    ensures fallbackCalls == old(fallbackCalls);
  }

  fallback() {
    reverts_if msg.value != 0;
    reverts_if fallbackCalls + 1 > type(uint256).max;
    ensures fallbackCalls == old(fallbackCalls) + 1;
    ensures received == old(received);
  }
}
