// SPDX-License-Identifier: MIT
pragma solidity >=0.6.0 <0.8.0;

interface ICommunity {
    struct MemberInfo {
        uint256 level;
        address referrer;
        address[] referrals;
        uint256 credit;
    }

    function referrerOf(address member) external view returns (address);
    function getCredit(address member) external view returns (uint256);
}