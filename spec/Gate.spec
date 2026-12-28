spec Gate {
  function keeper() returns (address) {
    reverts_if msg.value != 0;
    ensures result == keeper;
    ensures keeper == old(keeper) && open == old(open) && passes == old(passes);
  }

  function open() returns (bool) {
    reverts_if msg.value != 0;
    ensures result == open;
    ensures keeper == old(keeper) && open == old(open) && passes == old(passes);
  }

  function passes() returns (uint256) {
    reverts_if msg.value != 0;
    ensures result == passes;
    ensures keeper == old(keeper) && open == old(open) && passes == old(passes);
  }

  function setOpen(bool to) {
    reverts_if msg.value != 0;
    reverts_if msg.sender != keeper;
    ensures open == to;
    ensures keeper == old(keeper) && passes == old(passes);
  }

  function pass() returns (uint256 number) {
    reverts_if msg.value != 0;
    reverts_if !open;
    reverts_if passes + 1 > type(uint256).max;
    ensures number == old(passes);
    ensures passes == old(passes) + 1;
    ensures keeper == old(keeper) && open == old(open);
  }
}
