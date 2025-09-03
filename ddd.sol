// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

library SafeMath {
    function mul(uint256 a, uint256 b) internal pure returns (uint256) {
        if (a == 0) {
            return 0;
        }
        uint256 c = a * b;
        require(c / a == b);
        return c;
    }

    function div(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b > 0);
        uint256 c = a / b;
        return c;
    }

    function sub(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b <= a);
        uint256 c = a - b;
        return c;
    }

    function add(uint256 a, uint256 b) internal pure returns (uint256) {
        uint256 c = a + b;
        require(c >= a);
        return c;
    }

    function mod(uint256 a, uint256 b) internal pure returns (uint256) {
        require(b != 0);
        return a % b;
    }
}

abstract contract Context {
    function _msgSender() internal view virtual returns (address) {
        return msg.sender;
    }

    function _msgData() internal view virtual returns (bytes calldata) {
        return msg.data;
    }
}

abstract contract Ownable is Context {
    address private _owner;

    event OwnershipTransferred(
        address indexed previousOwner,
        address indexed newOwner
    );

    constructor() {
        _transferOwnership(_msgSender());
    }

    modifier onlyOwner() {
        _checkOwner();
        _;
    }

    function owner() public view virtual returns (address) {
        return _owner;
    }

    function _checkOwner() internal view virtual {
        require(owner() == _msgSender(), "Ownable: caller is not the owner");
    }

    function renounceOwnership() public virtual onlyOwner {
        _transferOwnership(address(0));
    }

    function transferOwnership(address newOwner) public virtual onlyOwner {
        require(
            newOwner != address(0),
            "Ownable: new owner is the zero address"
        );
        _transferOwnership(newOwner);
    }

    function _transferOwnership(address newOwner) internal virtual {
        address oldOwner = _owner;
        _owner = newOwner;
        emit OwnershipTransferred(oldOwner, newOwner);
    }
}

abstract contract ReentrancyGuard {
    // Booleans are more expensive than uint256 or any type that takes up a full
    // word because each write operation emits an extra SLOAD to first read the
    // slot's contents, replace the bits taken up by the boolean, and then write
    // back. This is the compiler's defense against contract upgrades and
    // pointer aliasing, and it cannot be disabled.

    // The values being non-zero value makes deployment a bit more expensive,
    // but in exchange the refund on every call to nonReentrant will be lower in
    // amount. Since refunds are capped to a percentage of the total
    // transaction's gas, it is best to keep them low in cases like this one, to
    // increase the likelihood of the full refund coming into effect.

    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;

    uint256 private _status;

    constructor() {
        _status = _NOT_ENTERED;
    }

    /**
     * @dev Prevents a contract from calling itself, directly or indirectly.
     * Calling a nonReentrant function from another nonReentrant
     * function is not supported. It is possible to prevent this from happening
     * by making the nonReentrant function external, and make it call a
     * private function that does the actual work.
     */

    modifier nonReentrant() {
        // On the first call to nonReentrant, _notEntered will be true

        require(_status != _ENTERED, "ReentrancyGuard: reentrant call");

        // Any calls to nonReentrant after this point will fail

        _status = _ENTERED;
        _;

        // By storing the original value once again, a refund is triggered (see
        // https://eips.ethereum.org/EIPS/eip-2200)

        _status = _NOT_ENTERED;
    }
}

// Shall Supply // Leader, Flunancer, whitlisted// shall contract
// Daily Reward // Weekly // Rank system // 5% team/ team + 20% Self stake / Business + 
// 35% auto ship and 65% wihthdraw, locked day wise realse//  depned on member and self stake $50 alag pool

contract NETWORK is Ownable, ReentrancyGuard {
    using SafeMath for uint256;

    uint256 public zillowID;
    uint256 public contractLaunchTime;
    uint256 public totalNetworkMembers;
    uint256 public totalDepositInNetwork;
    uint256 public totalActiveDepositInNetwork;

    uint256 public airDropAmount = 100e18;
    uint256 public levelBaseDivider = 100;
    uint256 public referralChainLength = 10;
    uint256 public totalBlockInMonth = 2592000;    ///// link
    uint256 public rewardCycleDurationInSecond = 1; //// link
    uint256 public minimumInvestment = 50e18;
    uint256 public secondsInOneMonth = 2592000;
    uint256 public totalAirdropParticipants = 50000;

    uint256[10] public referralLevels = [1, 2, 5, 7, 10, 11, 12, 13, 14, 15];
    uint256[10] public levelRewardPercentages = [10, 9, 8, 7, 6, 5, 4, 3, 2, 1];


    address public initialReferrer;

    struct UserInfo {
        address referrerAddress; // The address of the referring user
        uint256 registrationTime; // When the user was registered
        uint256 totalSelfDepositedAmount; // Total deposited by this user
        uint256 totalActiveSelfDepositedAmount; // Total deposited by this user
        uint256 totalWithdrawnAmount; // Total withdrawn by this user
        uint256 stakedMonth; // amount staked
        uint256 stakedBlockNumber; // block number when the stake was made
        uint256 stakedRemainingBlocks; // block number when the stake was made
        uint256 selfReward;
    }
    mapping(address => UserInfo) public userDetails;

    struct UserTeamInfo {
        uint256 directReferralsDeposited; // Count of direct referred users who deposited
        uint256 directReferralsCount; // Number of direct referrals
        uint256 totalTeamMember; // Total members in the downline/team
        uint256 teamTotalDeposits; // Total amount deposited by the team
        uint256 totalReferralDepositedAmount; // Total deposited by this user
        uint256 totalActiveReferralDepositedAmount; // Total deposited by this user
        uint256 teamStakedMonth; // amount staked
        uint256 teamStakedBlockNumber; // block number when the stake was made
        uint256 teamStakedRemainingBlocks; // block number when the stake was made
        uint256 referralReward;
    }
    mapping(address => UserTeamInfo) public userTeamDetails;

    struct StakeDetails {
        uint256 stakedAmount; // amount staked
        uint256 stakeTimestamp; // timestamp when the stake was made
        uint256 stakedMonth; // amount staked
        uint256 stakedBlockNumber; // block number when the stake was made
        uint256 stakedRemainingBlocks; // block number when the stake was made
    }
    mapping(address => StakeDetails[]) public userStakeDetails;

    mapping(uint256 => uint256) public dailyRewardAmount;
    

    mapping(address => uint256) public userCurrentLevel;
    mapping(address => mapping(uint256 => bool)) public isUserLevelActivated;
    mapping(address => mapping(uint256 => uint256)) public userLevelActivationMonth;
    mapping(address => mapping(uint256 => uint256)) public userLevelActivationBlock;

    mapping(address => mapping(uint256 => uint256)) public referralCount;
    mapping(address => mapping(uint256 => mapping(uint256 => address)))public referralNodeAddress;

    event CreateAccount(address indexed user, address indexed referral);

    constructor() {
        zillowID = 101010;
        contractLaunchTime = block.timestamp;
        initialReferrer = 0xbB02c81F26202B1FfB67B02b8b1bB3eaeba34810;
        totalActiveDepositInNetwork = 10e18;
    }

    function createAccount(address _inviter) external nonReentrant {
        require(msg.sender == tx.origin, "External Access Not Allowed");
        UserInfo storage currentUser = userDetails[_msgSender()];
        bool isReferralValid = (
            userDetails[_inviter].referrerAddress !=address(0) ||
            _inviter == initialReferrer);
        require(isReferralValid, "Invalid referral address");
        require(currentUser.referrerAddress == address(0),"Referrer already assigned");
        currentUser.referrerAddress = _inviter;
        currentUser.registrationTime = block.timestamp;
        userTeamDetails[_inviter].directReferralsCount += 1;
        updateReferralChain(_msgSender(), _inviter);
        emit CreateAccount(_msgSender(), _inviter);
    }

    function updateReferralChain(address _currentUser, address _inviter)private {
        for (uint256 level = 0; level < referralChainLength; level++) {
            if (_inviter != address(0)) {
                referralNodeAddress[_inviter][level][referralCount[_inviter][level]] = _currentUser;
                referralCount[_inviter][level] += 1;
                userTeamDetails[_inviter].totalTeamMember += 1;
                if (_inviter == initialReferrer) break;
                _inviter = userDetails[_inviter].referrerAddress;
            } else {
                break;
            }
        } 
    }

    function deposit (uint256 _amount) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        UserInfo storage currentUser = userDetails[_msgSender()];
        UserTeamInfo storage currentUserTeam = userTeamDetails[_msgSender()];
        require(currentUser.referrerAddress != address(0), "Register first");
        require(_amount >= minimumInvestment, "Token amount must be greater then or equal to 1e18");
        // 0xbB02c81F26202B1FfB67B02b8b1bB3eaeba34810
        // 100000000000000000000
        uint256 _currentTime = block.timestamp;
        uint256 _month = (_currentTime.sub(contractLaunchTime)).div(secondsInOneMonth);
        uint256 _blockNumber = (_currentTime.sub(contractLaunchTime)).div(rewardCycleDurationInSecond);
        uint256 _remainingBlocks = totalBlockInMonth.sub(_blockNumber.mod(totalBlockInMonth));
        // Update Self and Referral Rewad
        currentUser.selfReward += rewardCalculationSelf(_msgSender(), _month, _blockNumber);
        currentUserTeam.referralReward += rewardCalculationReferral(_msgSender(), _month, _blockNumber);
        // If user stake first time
        if(currentUser.totalSelfDepositedAmount == 0) {
            if(totalNetworkMembers < totalAirdropParticipants) {
                currentUser.totalSelfDepositedAmount += airDropAmount;
                currentUser.totalActiveSelfDepositedAmount += airDropAmount;
            }
            totalNetworkMembers += 1;
            userTeamDetails[currentUser.referrerAddress].directReferralsDeposited += 1;
        }
        // Network Deposit
        totalDepositInNetwork += _amount;
        totalActiveDepositInNetwork += _amount;
        // Self Deposit
        currentUser.totalSelfDepositedAmount += _amount;
        currentUser.totalActiveSelfDepositedAmount += _amount;
        // Self Month, BlockNumber and Remaining Blocks
        currentUser.stakedMonth = _month;
        currentUser.stakedBlockNumber = _blockNumber;
        currentUser.stakedRemainingBlocks = _remainingBlocks;
        // Referral Month, BlockNumber and Remaining Blocks
        currentUserTeam.teamStakedMonth = _month;
        currentUserTeam.teamStakedBlockNumber = _blockNumber;
        currentUserTeam.teamStakedRemainingBlocks = _remainingBlocks;
        // Update Referral Level
        updateLevels(currentUser.referrerAddress, _month, _blockNumber);
        // Update Referral Team Rewad by Level, Month, BlockNumber and Remaining Blocks
        updateReferralDeposit(currentUser.referrerAddress, _amount, _month, _blockNumber, _remainingBlocks);
        // Stake Info
        userStakeDetails[_msgSender()].push(StakeDetails(
            _amount, 
            _currentTime,
            _month,
            _blockNumber,
            _remainingBlocks
        ));
    }

    function updateLevels(address _inviter, uint256 _month, uint256 _blockNumber) private {
        uint256 currentLevel = userCurrentLevel[_inviter];
        if (currentLevel < referralChainLength) {
            if (userTeamDetails[_inviter].directReferralsDeposited >= referralLevels[currentLevel] && !isUserLevelActivated[_inviter][currentLevel]) {
                isUserLevelActivated[_inviter][currentLevel] = true;
                userLevelActivationMonth[_inviter][currentLevel] = _month;
                userLevelActivationBlock[_inviter][currentLevel] = _blockNumber;
                userCurrentLevel[_inviter] = currentLevel + 1;
            }
        }
    }

    function updateReferralDeposit(address _inviter, uint256 _amount, uint256 _month, uint256 _blockNumber, uint256 _remainingBlocks) private {
        for (uint256 level = 0; level < referralChainLength; level++) {
            if (_inviter != address(0)) {
                if(isUserLevelActivated[_inviter][level]) {
                    userTeamDetails[_inviter].referralReward += rewardCalculationReferral(_inviter,_month,_blockNumber);
                    userTeamDetails[_inviter].teamStakedMonth = _month;
                    userTeamDetails[_inviter].teamStakedBlockNumber = _blockNumber;
                    userTeamDetails[_inviter].teamStakedRemainingBlocks = _remainingBlocks;
                    userTeamDetails[_inviter].totalReferralDepositedAmount += (_amount * levelRewardPercentages[level] / levelBaseDivider);
                    userTeamDetails[_inviter].totalActiveReferralDepositedAmount += (_amount * levelRewardPercentages[level] / levelBaseDivider);
                }
                userTeamDetails[_inviter].teamTotalDeposits += _amount;
                if (_inviter == initialReferrer) break;
                _inviter = userDetails[_inviter].referrerAddress;
            } else {
                break;
            }
        } 
    }

    function rewardCalculationSelf (address _msgSender, uint256 _month, uint256 _blockNumber) public view returns(uint256 _reward){
        UserInfo storage currentUser = userDetails[_msgSender];
        if(_month == currentUser.stakedMonth){
            uint256 _dBlock = _blockNumber.sub(currentUser.stakedBlockNumber);
            _reward = (_dBlock.mul(currentUser.totalActiveSelfDepositedAmount)).mul(dailyRewardAmount[currentUser.stakedMonth]).div(1e18);
        }else if(_month > currentUser.stakedMonth){
            _reward = (currentUser.stakedRemainingBlocks.mul(currentUser.totalActiveSelfDepositedAmount)).mul(dailyRewardAmount[currentUser.stakedMonth]).div(1e18);
        }
    }

    function rewardCalculationReferral (address _msgSender, uint256 _month, uint256 _blockNumber) public view returns(uint256 _reward){
        UserTeamInfo storage currentUserTeam = userTeamDetails[_msgSender];
        if(_month == currentUserTeam.teamStakedMonth){
            uint256 _dBlock = _blockNumber.sub(currentUserTeam.teamStakedBlockNumber);
            _reward = (_dBlock.mul(currentUserTeam.totalActiveReferralDepositedAmount)).mul(dailyRewardAmount[currentUserTeam.teamStakedMonth]).div(1e18);
        }else if(_month > currentUserTeam.teamStakedMonth){
            _reward = (currentUserTeam.teamStakedRemainingBlocks.mul(currentUserTeam.totalActiveReferralDepositedAmount)).mul(dailyRewardAmount[currentUserTeam.teamStakedMonth]).div(1e18);
        }
    }

    function getRandom() public view returns (uint256 scaled, string memory asFloatStr) {
        // Generate pseudo-random number (0 to 1000)
        uint256 random = uint256(keccak256(abi.encodePacked(block.timestamp, block.difficulty, msg.sender))) % 1000;

        // Map it to the range 400–800
        uint256 randomScaled = 400 + (random % 401); // 400 to 800

        // For display: return scaled and as string (0.4 to 0.8)
        return (randomScaled, string(abi.encodePacked("0.", uint2str(randomScaled))));
    }

    function uint2str(uint _i) internal pure returns (string memory str) {
        if (_i == 0) return "0";
        uint j = _i;
        uint len;
        while (j != 0) {
            len++;
            j /= 10;
        }
        bytes memory bstr = new bytes(len);
        uint k = len;
        while (_i != 0) {
            k = k - 1;
            uint8 temp = (48 + uint8(_i - _i / 10 * 10));
            bytes1 b1 = bytes1(temp);
            bstr[k] = b1;
            _i /= 10;
        }
        str = string(bstr);
    }

    function updateReward() public returns (uint256 totalAmount, string memory asFloatStr, uint256 currentBlockNumber, uint256 a) {
        (uint256 amount, string memory floatStr) = getRandom();
        uint256 _month = (block.timestamp.sub(contractLaunchTime)).div(secondsInOneMonth);
        dailyRewardAmount[_month] = ((totalActiveDepositInNetwork.mul(amount.mul(1e15))).div(levelBaseDivider)).div(1e18);
        // a = ((totalActiveDepositInNetwork.mul(amount.mul(1e15))).div(levelBaseDivider)).div(1e18);
        return (amount, floatStr, block.number, a);
    }
}