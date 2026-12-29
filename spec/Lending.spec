spec Lending {
  function setLimits(Limits newLimits) {
    reverts_if msg.value != 0 || msg.sender != limits.keeper;
    ensures limits.maxDebt == newLimits.maxDebt;
    ensures limits.paused == newLimits.paused;
    ensures limits.keeper == newLimits.keeper;
    ensures epoch == old(epoch);
  }

  function advance() {
    reverts_if msg.value != 0 || epoch == type(uint64).max;
    ensures epoch == old(epoch) + 1;
  }

  function deposit(uint128 amount) {
    reverts_if msg.value != 0 || positions[msg.sender].amount + amount > type(uint128).max;
    ensures positions[msg.sender].amount == old(positions[msg.sender].amount) + amount;
    ensures positions[msg.sender].debt == old(positions[msg.sender].debt);
    ensures positions[msg.sender].lastUpdate == epoch;
    ensures forall (address a) a != msg.sender ==>
      positions[a].amount == old(positions[a].amount) && positions[a].debt == old(positions[a].debt)
        && positions[a].lastUpdate == old(positions[a].lastUpdate);
  }

  function borrow(uint128 amount) {
    reverts_if msg.value != 0 || limits.paused
      || positions[msg.sender].debt + amount > positions[msg.sender].amount
      || positions[msg.sender].debt + amount > limits.maxDebt;
    ensures positions[msg.sender].amount == old(positions[msg.sender].amount);
    ensures positions[msg.sender].debt == old(positions[msg.sender].debt) + amount;
    ensures positions[msg.sender].lastUpdate == epoch;
    ensures forall (address a) a != msg.sender ==>
      positions[a].amount == old(positions[a].amount) && positions[a].debt == old(positions[a].debt)
        && positions[a].lastUpdate == old(positions[a].lastUpdate);
  }

  function close() {
    reverts_if msg.value != 0 || positions[msg.sender].debt != 0;
    ensures positions[msg.sender].amount == 0 && positions[msg.sender].debt == 0
      && positions[msg.sender].lastUpdate == 0;
    ensures forall (address a) a != msg.sender ==>
      positions[a].amount == old(positions[a].amount) && positions[a].debt == old(positions[a].debt)
        && positions[a].lastUpdate == old(positions[a].lastUpdate);
  }

  function positionOf(address user) returns (Position) {
    reverts_if msg.value != 0;
    ensures result.amount == positions[user].amount && result.debt == positions[user].debt
      && result.lastUpdate == positions[user].lastUpdate;
  }

  function positions(address user) returns (uint128 amount, uint128 debt, uint64 lastUpdate) {
    reverts_if msg.value != 0;
    ensures amount == positions[user].amount && debt == positions[user].debt
      && lastUpdate == positions[user].lastUpdate;
  }

  function limits() returns (uint128 maxDebt, bool paused, address keeper) {
    reverts_if msg.value != 0;
    ensures maxDebt == limits.maxDebt && paused == limits.paused && keeper == limits.keeper;
  }

  function epoch() returns (uint64) {
    reverts_if msg.value != 0;
    ensures result == epoch;
  }
}
