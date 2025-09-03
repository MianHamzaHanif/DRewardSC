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

contract NETWORK is Ownable, ReentrancyGuard {
    using SafeMath for uint256;

    address public initialReferrer;

    uint256 public contractLaunchTime;
    uint256 public totalNetworkMembers;
    uint256 public totalDepositInNetwork;
    uint256 public totalActiveDepositInNetwork;

    uint public fixPlan = 1;
    uint public flexiblePlan = 2;

    uint256 public cycleDays;
    uint256 public basePercent = 31;  // 0.31%
    uint256 public maxPercent = 100;  // 1.00%

    uint256 public autoLockedDayInSecond = 86400;
    uint256 public minimumInvestment = 1e18;
    uint256 public referralChainLength = 10;

    uint256[10] public referralLevels = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
    uint256[10] public SelfAmountOnLevels = [100, 300, 600, 800, 1000, 1200, 1400, 1600, 1800, 2000];
    uint256[10] public levelRewardPercentages = [10, 9, 8, 7, 6, 5, 4, 3, 2, 1];


    struct UserInfo {
        address referrerAddress; // The address of the referring user
        uint256 totalTeamMember;
        uint256 directReferralsCount;
        uint256 registrationTime; // When the user was registered
        uint256 totalSelfDepositedAmount; // Total deposited by this user
        uint256 totalActiveSelfDepositedAmount; // Total deposited by this user
        uint256 totalWithdrawnAmount; // Total withdrawn by this user
        uint256 selfReward;
    }
    mapping(address => UserInfo) public userDetails;

    struct StakeDetails {
        uint256 stakedAmount; // amount staked
        uint256 stakeTimestamp; // timestamp when the stake was made
        uint256 unStakeTimestamp; // timestamp when the stake was made
        uint256 perStakeReward; // timestamp when the stake was made
        uint256 perDayReward;
        uint256 getRewardDay;
        uint256 planDay;
        uint planType;
        bool unstake;
    }
    mapping(address => StakeDetails[]) public userStakeDetails;

    mapping(uint256 => uint256) public _dayPercentage;
    mapping(address => mapping(uint256 => uint256)) public referralCount;
    mapping(address => mapping(uint256 => bool)) public referralLevelUnLock;
    mapping(address => mapping(uint256 => uint256)) public referralLevelUnLockTime;
    mapping(address => mapping(uint256 => bool)) public isUserLevelActivated;
    mapping(address => mapping(uint256 => mapping(uint256 => address)))public referralNodeAddress;



    event CreateAccount(address indexed user, address indexed referral);

    constructor() {
        contractLaunchTime = block.timestamp;
        initialReferrer = 0xbB02c81F26202B1FfB67B02b8b1bB3eaeba34810;
        totalActiveDepositInNetwork = 10e18;
        cycleDays = (maxPercent - basePercent) + 1; // e.g., 70 days
        _dayPercentage[5] = 15;
        _dayPercentage[10] = 10;
        _dayPercentage[15] = 5;
        _dayPercentage[20] = 1;

    }

    function createAccount(address _inviter) external nonReentrant {
        UserInfo storage currentUser = userDetails[_msgSender()];
        bool isReferralValid = (
            userDetails[_inviter].referrerAddress !=address(0) || _inviter == initialReferrer);
        require(isReferralValid, "Invalid referral address");
        require(currentUser.referrerAddress == address(0),"Referrer already assigned");
        currentUser.referrerAddress = _inviter;
        currentUser.registrationTime = block.timestamp;
        currentUser.directReferralsCount += 1;
        updateReferralChain(_msgSender(), _inviter);
        emit CreateAccount(_msgSender(), _inviter);
    }

    function updateReferralChain(address _currentUser, address _inviter)private {
        for (uint256 level = 0; level < referralChainLength; level++) {
            if (_inviter != address(0)) {
                UserInfo storage currentUser = userDetails[_inviter];
                referralNodeAddress[_inviter][level][referralCount[_inviter][level]] = _currentUser;
                referralCount[_inviter][level] += 1;
                if(currentUser.directReferralsCount >= referralLevels[level] && currentUser.totalSelfDepositedAmount >= SelfAmountOnLevels[level] && !referralLevelUnLock[_inviter][level]){
                    referralLevelUnLock[_inviter][level] = true;
                    referralLevelUnLockTime[_inviter][level] = block.timestamp;
                }
                userDetails[_inviter].totalTeamMember += 1;
                if (_inviter == initialReferrer) break;
                _inviter = userDetails[_inviter].referrerAddress;
            } else {
                break;
            }
        } 
    }

    function deposit (uint256 _amount, uint _planType, uint8 _day) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        UserInfo storage currentUser = userDetails[_msgSender()];
        require(currentUser.referrerAddress != address(0), "Register first");
        require(_amount >= minimumInvestment, "Token amount must be greater then or equal to 1e18");
        uint256 _currentTime = block.timestamp;
        currentUser.totalSelfDepositedAmount += _amount;
        currentUser.totalActiveSelfDepositedAmount += _amount;
        userStakeDetails[_msgSender()].push(StakeDetails(
            _amount,
            _currentTime,
            0,
            0,
            0,
            0,
            _day,
            _planType,
            false
            ));
            updateReferralDeposit(_msgSender());
    }

    function updateReferralDeposit(address _user) private {
        UserInfo storage currentUser = userDetails[_user];
        for (uint256 level = 0; level < referralChainLength; level++) {
            if(currentUser.directReferralsCount >= referralLevels[level] && currentUser.totalSelfDepositedAmount >= SelfAmountOnLevels[level] && !referralLevelUnLock[_user][level]){
                referralLevelUnLock[_user][level] = true;
                referralLevelUnLockTime[_user][level] = block.timestamp;
            }
        } 
    }

    ////////////////////////////////////////////////////////////////////////////////////////////////////////

    function getSelfRewardFromDownLiner(address _user) public view returns (uint256 selfRewardDownLiner) {
        for(uint256 level = 0 ; level < referralChainLength; level++) {
            for(uint256 i = 0 ; i < referralCount[_user][level]; i++) {
                address _address = referralNodeAddress[_user][level][i];
                if(referralLevelUnLock[_user][level]) {
                    (,uint256 _rewardSumFlexible) = gettotalRewardFlexiblePlan(_address, _user, level);
                    (, uint256 _rewardSumFix) = gettotalRewardFixPlan(_address, _user, level);
                    selfRewardDownLiner += (_rewardSumFlexible + _rewardSumFix);
                }
            }
        }
        return selfRewardDownLiner;
    }

    function getSelfRewardFromUpLiner(address _user) public view returns (uint256 selfRewardUpLiner) {
        UserInfo storage currentUser = userDetails[_user];
        address _inviter = currentUser.referrerAddress;
         for (uint256 level = 0; level < referralChainLength; level++) {
            if(referralLevelUnLock[_user][level]) {
                if (_inviter != address(0)) {
                    (,uint256 _rewardSumFlexible) = gettotalRewardFlexiblePlan(_inviter, _user, level);
                    (, uint256 _rewardSumFix) = gettotalRewardFixPlan(_inviter, _user, level);
                    selfRewardUpLiner += (_rewardSumFlexible + _rewardSumFix);
                    if (_inviter == initialReferrer) break;
                    _inviter = userDetails[_inviter].referrerAddress;
                } else {
                    break;
                }
            }
        } 
        return selfRewardUpLiner;
    }

    ////////////////////////////////////////////////////////////////////////////////////////////////////////

    function gettotalRewardFlexiblePlan(address _user, address _direct, uint256 level) public view returns (uint256[] memory, uint256 _rewardSum) {
        uint256[] memory rewards = new uint256[](userStakeDetails[_user].length);
        for (uint256 index = 0; index < userStakeDetails[_user].length; index++) {
                uint256 rewardSum = processAutoUnlockedStakesIndex(_user,index, block.timestamp);
                if(referralLevelUnLockTime[_direct][level] > userStakeDetails[_user][index].stakeTimestamp) {
                    uint256 rewardSum1 = processAutoUnlockedStakesIndex(_user,index,(referralLevelUnLockTime[_direct][level]));
                    rewardSum -= rewardSum1;
                }
            rewards[index] = rewardSum;
            _rewardSum += rewardSum;
        }
        return (rewards, _rewardSum);
    }

    function processAutoUnlockedStakesIndex(address _user, uint256 index, uint256 _time) public view returns (uint256 _rewardSum) {
        if(userStakeDetails[_user][index].unstake && _time >= userStakeDetails[_user][index].unStakeTimestamp) {
            _time = userStakeDetails[_user][index].unStakeTimestamp;
        }
        if(_time > (userStakeDetails[_user][index].stakeTimestamp.add(autoLockedDayInSecond)) && userStakeDetails[_user][index].planType == flexiblePlan) {
            // Calculate how many full days have passed since end of lock
            uint256 _subTime = _time.sub(userStakeDetails[_user][index].stakeTimestamp.add(autoLockedDayInSecond));
            uint256 _daysPassed = _subTime.div(autoLockedDayInSecond);  // full days after auto-lock
            uint256 stakeAmount = userStakeDetails[_user][index].stakedAmount; // dynamic stake amount

            // Reward calculation
            uint256 fullCycles = _daysPassed / cycleDays;
            uint256 remainingDays = _daysPassed % cycleDays;

            uint256 rewardSum = 0;
            // Full cycle reward using average percent
            uint256 averageCyclePercent = (basePercent + maxPercent) / 2;
            rewardSum += fullCycles * stakeAmount * averageCyclePercent * cycleDays / 10000;

            // Remaining days reward using arithmetic sum formula
            if (remainingDays > 0) {
                uint256 first = basePercent;
                uint256 last = basePercent + remainingDays - 1;
                uint256 sumPercent = remainingDays * (first + last) / 2;
                rewardSum += stakeAmount * sumPercent / 10000;
            }
        }else if(userStakeDetails[_user][index].unstake && userStakeDetails[_user][index].planType == flexiblePlan){
                _rewardSum = userStakeDetails[_user][index].perStakeReward;
        }
        return _rewardSum;
    }

    //////////////////////////////////////////////////////////////////////////////////////////////////////////////////

    function unstakeFlexiblePlan(uint256 index, uint256 _day) external nonReentrant {
        uint256 rewards = processAutoUnlockedStakesIndex(_msgSender(),index, block.timestamp);
        StakeDetails memory stake = userStakeDetails[_msgSender()][index];
        if(_day == 5 || _day == 10 || _day == 15 || _day == 20 && stake.planType == flexiblePlan){
            uint256 _rewards = rewards.sub((rewards.mul(_dayPercentage[_day])).div(100));
            stake.perStakeReward = rewards;
            stake.perDayReward = _rewards.div(_day);
            stake.planDay = _day;
            stake.unStakeTimestamp = block.timestamp;
            stake.unstake = true;
        }
    }

    function getWithdrawRewardFlexiblePlan(address _user) public view returns (uint256 totalReward) {
        for (uint256 i = 0; i < userStakeDetails[_user].length; i++) {
            StakeDetails memory stake = userStakeDetails[_user][i];
            if (stake.unstake && stake.planType == flexiblePlan) {
                uint256 daysPassed = (block.timestamp.sub(stake.unStakeTimestamp)).div(autoLockedDayInSecond);
                if (daysPassed > 0) {
                    uint256 reward;
                    daysPassed = daysPassed.sub(stake.getRewardDay);
                    if (daysPassed <= (stake.planDay.sub(stake.getRewardDay))) {
                        reward = stake.perDayReward.mul(daysPassed);
                    } else {
                        daysPassed = stake.planDay.sub(stake.getRewardDay);
                        reward = stake.perDayReward.mul(daysPassed);
                    }
                    totalReward += reward;
                }
            }
        }
        return totalReward;
    }

    function updateWithdrawRewardFlexiblePlan(address _user) public view {
        uint256 totalReward = 0;
        for (uint256 i = 0; i < userStakeDetails[_user].length; i++) {
            StakeDetails memory stake = userStakeDetails[_user][i];
            if (stake.unstake && stake.planType == flexiblePlan) {
                uint256 daysPassed = (block.timestamp.sub(stake.unStakeTimestamp)).div(autoLockedDayInSecond);
                if (daysPassed > 0) {
                    uint256 reward;
                    daysPassed = daysPassed.sub(stake.getRewardDay);
                    if (daysPassed <= (stake.planDay.sub(stake.getRewardDay))) {
                        reward = stake.perDayReward.mul(daysPassed);
                        stake.getRewardDay += daysPassed;
                    } else {
                        daysPassed = stake.planDay.sub(stake.getRewardDay);
                        reward = stake.perDayReward.mul(daysPassed);
                        stake.getRewardDay += daysPassed;
                    }
                    totalReward += reward;
                }
            }
        }
    }

    //////////////////////////////////////////////////////////////////////////////////////////////////////////

    function gettotalRewardFixPlan(address _user,address _direct, uint256 level) public view returns (uint256[] memory, uint256 _rewardSum) {
        uint256[] memory rewards = new uint256[](userStakeDetails[_user].length);
        for (uint256 index = 0; index < userStakeDetails[_user].length; index++) {
            uint256 rewardSum = processAutoUnlockedStakesIndexFix(_user,index, block.timestamp);
            if(referralLevelUnLockTime[_direct][level] > userStakeDetails[_user][index].stakeTimestamp) {
                uint256 rewardSum1 = processAutoUnlockedStakesIndexFix(_user,index,(referralLevelUnLockTime[_direct][level]));
                rewardSum -= rewardSum1;
            }
            rewards[index] = rewardSum;
            _rewardSum += rewardSum;
        }
        return (rewards, _rewardSum);
    }

    function processAutoUnlockedStakesIndexFix(address _user, uint256 index, uint256 _time) public view returns (uint256 rewardSum) {
        if(userStakeDetails[_user][index].unstake && _time >= userStakeDetails[_user][index].unStakeTimestamp) {
            _time = userStakeDetails[_user][index].unStakeTimestamp;
        }
        StakeDetails memory stake = userStakeDetails[_user][index];

        // Check if it's a valid flexible plan and not already unstaked
        if (_time > stake.stakeTimestamp && stake.planType == fixPlan) {
            // Days passed since end of auto-lock
            uint256 _subTime = _time.sub(stake.stakeTimestamp);
            uint256 _daysPassed = _subTime.div(autoLockedDayInSecond);

            if (_daysPassed > stake.planDay) {
            _daysPassed = stake.planDay;
            }
            
            uint256 stakeAmount = stake.stakedAmount;
            uint256 fullCycles = _daysPassed / cycleDays;
            uint256 remainingDays = _daysPassed % cycleDays;

            // Full cycles reward
            uint256 averageCyclePercent = (basePercent + maxPercent) / 2;
            rewardSum += fullCycles * stakeAmount * averageCyclePercent * cycleDays / 10000;

            // Remaining days reward using arithmetic sum formula
            if (remainingDays > 0) {
                uint256 first = basePercent;
                uint256 last = basePercent + remainingDays - 1;
                uint256 sumPercent = remainingDays * (first + last) / 2;
                rewardSum += stakeAmount * sumPercent / 10000;
            }

            // Extra reward based on completed planDay
            uint256 extraPercent;
            if (stake.planDay == 30) {
                extraPercent = 5; // 0.05%
            } else if (stake.planDay == 90) {
                extraPercent = 6; // 0.06%
            } else if (stake.planDay == 180) {
                extraPercent = 7; // 0.07%
            } else if (stake.planDay == 360) {
                extraPercent = 8; // 0.08%
            } else if (stake.planDay == 480) {
                extraPercent = 9; // 0.09%
            }

            if (extraPercent > 0) {
                rewardSum += (rewardSum * extraPercent) / 10000;
            }
        }

        return rewardSum;
    }

    function unstakeFixPlan() public nonReentrant {
        uint256 sumReward = 0;
        for (uint256 index = 0; index < userStakeDetails[_msgSender()].length; index++) {
            StakeDetails memory stake = userStakeDetails[_msgSender()][index];
            uint256 _subTime = block.timestamp.sub(stake.stakeTimestamp);
            uint256 _daysPassed = _subTime.div(autoLockedDayInSecond);
            if(_daysPassed >= stake.planDay && !stake.unstake && stake.planType == fixPlan) {
                uint256 rewards = processAutoUnlockedStakesIndexFix(_msgSender(),index, block.timestamp);
                stake.perStakeReward = rewards;
                stake.perDayReward = 0;
                stake.unStakeTimestamp = block.timestamp;
                stake.unstake = true;
                sumReward += rewards;
            }
        }
    }

    //////////////////////////////////////////////////////////////////////////////////////////////////////////

    function withdraw() external nonReentrant{
        updateWithdrawRewardFlexiblePlan(_msgSender());
        unstakeFixPlan();
    }
}