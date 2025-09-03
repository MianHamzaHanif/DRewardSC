// SPDX-License-Identifier: MIT
pragma solidity >=0.6.0 <0.8.0;

interface ITurbine {
  function receiveTurbine(
    address _recipient,
    uint _turbineAmount
  ) external returns (bool);
}