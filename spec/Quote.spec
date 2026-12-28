spec Quote {
  function limit() returns (uint128) {
    reverts_if msg.value != 0;
    ensures result == limit;
    ensures limit == old(limit) && rate == old(rate);
  }

  function rate() returns (uint64) {
    reverts_if msg.value != 0;
    ensures result == rate;
    ensures limit == old(limit) && rate == old(rate);
  }

  function terms() returns (uint128 most, uint64 price) {
    reverts_if msg.value != 0;
    ensures most == limit && price == rate;
    ensures limit == old(limit) && rate == old(rate);
  }

  function quote(uint256 amountIn) returns (uint256 amountOut, bool capped) {
    reverts_if msg.value != 0;
    ensures capped == (amountIn > limit);
    ensures amountOut == (capped ? limit : amountIn) * rate;
    ensures limit == old(limit) && rate == old(rate);
  }
}
