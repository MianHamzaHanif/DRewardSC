// SPDX-License-Identifier: MIT
pragma solidity >=0.6.0 <0.8.0;
interface ICommunity {
    struct UserInfo {
        address referrerAddress;
        uint256 totalTeamMember;
        uint256 directReferralsCount;
        uint256 registrationTime;
        uint256 totalSelfDepositedAmount;
        uint256 totalActiveSelfDepositedAmount;
        uint256 totalWithdrawnAmount;
        uint256 selfReward;
    }

    event Joined(address indexed member, address indexed referrer, uint256 level);
    event Imported(address indexed member, address indexed referrer, address indexed operator);

    // Core functions
    function initialize(address relationImporter, address _commRoot) external;

    function join(address _referer, address _member) external;

    function updateReferralLevelUnLock(address _user, uint256 _level) external;
    
    function updateAmount(address _user, uint256 _amount) external;

    function updateTotalTeamMemberDeposit(address _user, uint256 _amount) external;

    function updateDirectReferral(address _referer) external;

    function updateTotalTeamMemberDepositN(address _user, uint256 _amount) external ;

    function updateTotalTeamMemberDepositP(address _user, uint256 _amount) external ;

    function updateUplinerLevel(address _user) external ;


    // Public mappings accessors

    function uplineLevelOpen(address) external view returns (uint256);

    function uplineLevelOpenTime(address account, uint256 level) external view returns (uint256);

    function getTitleMembers(uint256 titleId) external view returns (address[] memory);

    function referralCount(address account, uint256 level) external view returns (uint256);

    function referralLevelUnLock(address account, uint256 level) external view returns (bool);

    function referralLevelUnLockTime(address account, uint256 level) external view returns (uint256);
    


    function referralNodeAddress(
        address account,
        uint256 level,
        uint256 index
    ) external view returns (address);

    // Access userDetails mapping
    function userDetails(address account) external view returns (
        address referrerAddress,
        uint256 totalTeamMember,
        uint256 directReferralsCount,
        uint256 registrationTime,
        uint256 totalSelfDepositedAmount,
        uint256 totalActiveSelfDepositedAmount,
        uint256 totalWithdrawnAmount,
        uint256 selfReward
    );
}