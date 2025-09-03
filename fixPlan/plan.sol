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

interface ICommunity {

    function uplineLevelOpen(address _user) external view returns (uint256);
    function uplineLevelOpenTime(address _user, uint256 level) external view returns (uint256);
    function uplineLevelOpenBool(address _user, uint256 level) external view returns (bool);

    function getaddress(uint256 id) external view returns (address);

    function referralCount(address _user, uint256 level) external view returns (uint256);
    function referralLevelUnLock(address _user, uint256 level) external view returns (bool);
    function referralLevelUnLockTime(address _user, uint256 level) external view returns (uint256);
    function referralNodeAddress(address _user, uint256 level, uint256 index) external view returns (address);

    function titleMembers(uint256 titleId) external view returns (address[] memory);
    function userCurrentTitle(address _user) external view returns (uint256);

    function dayTotalDeposit(uint256 day) external view returns (uint256);
    function dayPRPerUser(uint256 day, uint256 titleId) external view returns (uint256);
    function dayPRPerUserDone(uint256 day, uint256 titleId) external view returns (bool);
    function poolRatePerMille(uint256 titleId) external view returns (uint256);
    function totalWithdrawPR(address _user) external view returns (uint256);

    function claimedOnTimeTitleReward(address _user) external view returns (uint256);
    function claimedAllTitleReward(address _user) external view returns (uint256);
    function claimedTotalTitleReward(address _user) external view returns (uint256);

    function userDetails(address account) external view returns (
        address referrerAddress,
        uint256 totalTeamMember,
        uint256 directReferralsCount,
        uint256 registrationTime,
        uint256 totalSelfDepositedAmount,
        uint256 totalActiveSelfDepositedAmount,
        uint256 totalTeamMemberDeposit,
        uint256 titleLevel
    );

    // reads
    function getUserReward(address _user, uint256 _titleId)
        external
        view
        returns (
            uint256 totalAmount,
            uint256 startTime,
            uint256 startDay,
            uint256 claimed,
            uint256 daysClaimed,
            bool isActive,
            bool isClaim
        );

    // core flows
    function join(address _member, address _referer) external;

    // helpers / views
    function getfunctionlength() external view returns (uint256 titless);
    function getTitleMembers(uint256 titleId) external view returns (address[] memory);

    // PR (pool reward)
    function getCurrentPR(address _user) external view returns (uint256);
    function claimPR(address _user) external;

    // deposit + title update path
    function updateTotalTeamMemberDepositP(address _user, uint256 _amount, uint256 _stakeDay) external;

    // volume helper
    function sumExceptMax(address user, uint256 direct) external view returns (uint256);

    // title rewards (views)
    function getCurrentTitleRewardOnTime(address _user) external view returns (uint256 totalReward);
    function gettotalTitleRewardOnTime(address _user) external view returns (uint256 totalReward);
    function getCurrentTitalRewards(address _user) external view returns (uint256);
    function getTotalTitalRewards(address _user) external view returns (uint256 totalClaimable);

    // title rewards (claim)
    function claimTitleReward(address _user)
        external
        returns (uint256 totalRewardOnetime, uint256 totalReward);
}

interface IFlexiblePlan {
    // -------- Structs ----------
    struct StakeDetails {
        uint256 stakedAmount;
        uint256 stakeTimestamp;
        uint256 unStakeTimestamp;
        uint256 perStakeReward;
        uint256 perDayReward;
        uint256 getRewardDay;
        uint256 planDay;
        bool unstake;
    }

    // -------- Events ----------
    event DepositFlexiblePlan(address indexed _user, uint256 amount, uint256 time);
    event Unstake(address indexed _user, uint256 index, uint256 _day, uint256 time);
    event Claim(address indexed _user, uint256 number, uint256 time);

    // -------- Core Functions ----------
    function depositFlexiblePlan(address _user, uint256 _amount) external;
    function unstakeFlexiblePlan(address _user, uint256 index) external;
    function claim(address _user, uint _number) external returns(uint256 diff);

    // -------- View Functions ----------
    function getUserStakeLength(address _user) external view returns (uint256 _length);

    function getSelfRewardFromDownLiner(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime);
    function getSelfRewardFromUpLiner(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime);

    function gettotalRewardFlexiblePlan(
        address _user,
        uint256 _time,
        uint256 level,
        uint256 _currentTime
    ) external view returns (uint256[] memory, uint256 _rewardSum);

    function processAutoUnlockedStakesIndex(
        address _user,
        uint256 index,
        uint256 _time
    ) external view returns (uint256 rewardSum);

    function getWithdrawRewardFlexiblePlan(address _user) external view returns (uint256 totalReward);

    // -------- Public State Variables ----------
    function token() external view returns (address);
    function community() external view returns (address);
    function rebateContract() external view returns (address);
    function initialReferrer() external view returns (address);

    function totalNetworkMembers() external view returns (uint256);
    function totalDepositInNetwork() external view returns (uint256);

    function autoLockedDayInSecond() external view returns (uint256);
    function minimumInvestment() external view returns (uint256);
    function referralChainLength() external view returns (uint256);
    function referralLevels(uint256 index) external view returns (uint256);
    function SelfAmountOnLevels(uint256 index) external view returns (uint256);
    function levelRewardPercentages(uint256 index) external view returns (uint256);

    function userStakeDetails(address account, uint256 index) external view returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        bool unstake
    );

    function totalWithdrawSelf(address _user) external view returns (uint256);
    function totalWithdrawUpliner(address _user) external view returns (uint256);
    function totalWithdrawDownLiner(address _user) external view returns (uint256);
}

interface IFixPlan {
    struct StakeDetails {
        uint256 stakedAmount; 
        uint256 stakeTimestamp; 
        uint256 unStakeTimestamp; 
        uint256 perStakeReward; 
        uint256 planDay;
        bool unstake;
    }

    // -------- Events ----------
    event DepositFixPlan(address indexed _user, uint256 amount, uint256 time);
    event Unstake(address indexed _user, uint256 index, uint256 _day, uint256 time);
    event Claim(address indexed _user, uint256 number, uint256 time);

    // -------- Core Functions ----------
    function initialize(address _Plan) external;

    function depositFixPlan(address _user, uint256 _amount) external;

    function unstakeFixPlan(address _user, uint256 index) external returns(uint256 _unStakeAmount);

    function claim(address _user, uint256 _number) external returns(uint256 diff);

    // -------- View Functions ----------
    function getUserStakeLength(address _user) external view returns(uint256 _length);

    function getSelfRewardFromDownLiner(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime);

    function getSelfRewardFromUpLiner(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime);

    function gettotalRewardFlexiblePlan(
        address _user, 
        uint256 _time, 
        uint256 level, 
        uint256 _currentTime
    ) external view returns (uint256[] memory, uint256 _rewardSum);

    function processAutoUnlockedStakesIndexFix(address _user, uint256 index, uint256 _time) external view returns (uint256 rewardSum);

    function getWithdrawableRewardFixPlan(address _user) external view returns(uint256 sumReward);

    // -------- Public State Variables ----------
    function token() external view returns (address);
    function community() external view returns (address);
    function planContract() external view returns (address);
    function initialReferrer() external view returns (address);

    function cycleDays() external view returns (uint256);
    function planDay() external view returns (uint256);
    function extraPercent() external view returns (uint256);
    function basePercent() external view returns (uint256);
    function maxPercent() external view returns (uint256);
    function autoLockedDayInSecond() external view returns (uint256);
    function minimumInvestment() external view returns (uint256);
    function referralChainLength() external view returns (uint256);

    function referralLevels(uint256 index) external view returns (uint256);
    function SelfAmountOnLevels(uint256 index) external view returns (uint256);
    function levelRewardPercentages(uint256 index) external view returns (uint256);

    function userStakeDetails(address account, uint256 index) external view returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    );

    function totalWithdrawSelf(address _user) external view returns (uint256);
    function totalWithdrawUpliner(address _user) external view returns (uint256);
    function totalWithdrawDownLiner(address _user) external view returns (uint256);
}

interface IFixPlan30 {
    struct StakeDetails {
        uint256 stakedAmount;
        uint256 stakeTimestamp;
        uint256 unStakeTimestamp;
        uint256 perStakeReward;
        uint256 planDay;
        bool unstake;
    }

    event DepositFixPlan(address indexed _user, uint256 amount, uint256 time);
    event Unstake(address indexed _user, uint256 index, uint256 _day, uint256 time);
    event Claim(address indexed _user, uint256 number, uint256 time);

    // Core Functions
    function initialize(address _Plan) external;

    function depositFixPlan(address _user, uint256 _amount) external;

    function getUserStakeLength(address _user) external view returns (uint256 _length);

    function getSelfRewardFromDownLiner(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime);

    function getSelfRewardFromUpLiner(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime);

    function gettotalRewardFlexiblePlan(
        address _user,
        uint256 _time,
        uint256 level,
        uint256 _currentTime
    ) external view returns (uint256[] memory, uint256 _rewardSum);

    function processAutoUnlockedStakesIndexFix(address _user, uint256 index, uint256 _time) external view returns (uint256 rewardSum);

    function unstakeFixPlan(address _user, uint256 index) external returns (uint256 _unStakeAmount);

    function getWithdrawableRewardFixPlan(address _user) external view returns (uint256 sumReward);

    function claim(address _user, uint256 _number) external returns (uint256 diff);

    // Public mappings getters
    function userStakeDetails(address _user, uint256 index) external view returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    );

    function totalWithdrawSelf(address _user) external view returns (uint256);

    function totalWithdrawUpliner(address _user) external view returns (uint256);

    function totalWithdrawDownLiner(address _user) external view returns (uint256);
}

interface IFixPlan90 {
    struct StakeDetails {
        uint256 stakedAmount;
        uint256 stakeTimestamp;
        uint256 unStakeTimestamp;
        uint256 perStakeReward;
        uint256 planDay;
        bool unstake;
    }

    // Events
    event DepositFixPlan(address indexed _user, uint256 amount, uint256 time);
    event Unstake(address indexed _user, uint256 index, uint256 _day, uint256 time);
    event Claim(address indexed _user, uint256 number, uint256 time);

    // Core Functions
    function initialize(address _Plan) external;

    function depositFixPlan(address _user, uint256 _amount) external;

    function getUserStakeLength(address _user) external view returns (uint256 _length);

    function getSelfRewardFromDownLiner(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime);

    function getSelfRewardFromUpLiner(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime);

    function gettotalRewardFlexiblePlan(
        address _user,
        uint256 _time,
        uint256 level,
        uint256 _currentTime
    ) external view returns (uint256[] memory, uint256 _rewardSum);

    function processAutoUnlockedStakesIndexFix(address _user, uint256 index, uint256 _time) external view returns (uint256 rewardSum);

    function unstakeFixPlan(address _user, uint256 index) external returns (uint256 _unStakeAmount);

    function getWithdrawableRewardFixPlan(address _user) external view returns (uint256 sumReward);

    function claim(address _user, uint256 _number) external returns (uint256 diff);

    // Public mappings getters (for external access)
    function userStakeDetails(address _user, uint256 index) external view returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    );

    function totalWithdrawSelf(address _user) external view returns (uint256);

    function totalWithdrawUpliner(address _user) external view returns (uint256);

    function totalWithdrawDownLiner(address _user) external view returns (uint256);

    function lastMaxStakeAmount(address _user) external view returns (uint256);
}

interface IFixPlan180 {
    struct StakeDetails {
        uint256 stakedAmount; 
        uint256 stakeTimestamp;
        uint256 unStakeTimestamp;
        uint256 perStakeReward;
        uint256 planDay;
        bool unstake;
    }

    event DepositFixPlan(address indexed _user, uint256 amount, uint256 time);
    event Unstake(address indexed _user, uint256 index, uint256 _day, uint256 time);
    event Claim(address indexed _user, uint256 number, uint256 time);

    // core actions
    function depositFixPlan(address _user, uint256 _amount) external;
    function unstakeFixPlan(address _user, uint256 index) external returns(uint256 _unStakeAmount);
    function claim(address _user, uint _number) external returns(uint256 diff);

    // views
    function getUserStakeLength(address _user) external view returns(uint256 _length);
    function getSelfRewardFromDownLiner(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime);
    function getSelfRewardFromUpLiner(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime);
    function gettotalRewardFlexiblePlan(address _user, uint256 _time, uint256 level, uint256 _currentTime) external view returns (uint256[] memory, uint256 _rewardSum);
    function processAutoUnlockedStakesIndexFix(address _user, uint256 index, uint256 _time) external view returns (uint256 rewardSum);
    function getWithdrawableRewardFixPlan(address _user) external view returns(uint256 sumReward);

    // mappings
    function userStakeDetails(address _user, uint256 index) external view returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    );

    function totalWithdrawSelf(address _user) external view returns(uint256);
    function totalWithdrawUpliner(address _user) external view returns(uint256);
    function totalWithdrawDownLiner(address _user) external view returns(uint256);
}

interface IFixPlan360 {
    struct StakeDetails {
        uint256 stakedAmount;
        uint256 stakeTimestamp;
        uint256 unStakeTimestamp;
        uint256 perStakeReward;
        uint256 planDay;
        bool unstake;
    }

    event DepositFixPlan(address indexed _user, uint256 amount, uint256 time);
    event Unstake(address indexed _user, uint256 index, uint256 _day, uint256 time);
    event Claim(address indexed _user, uint256 number, uint256 time);

    // Core functions
    function initialize(address _Plan) external;
    function depositFixPlan(address _user, uint256 _amount) external;
    function unstakeFixPlan(address _user, uint256 index) external returns (uint256 _unStakeAmount);
    function claim(address _user, uint256 _number) external returns (uint256 diff);

    // Reward Calculations
    function getSelfRewardFromDownLiner(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime);
    function getSelfRewardFromUpLiner(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime);
    function gettotalRewardFlexiblePlan(
        address _user,
        uint256 _time,
        uint256 level,
        uint256 _currentTime
    ) external view returns (uint256[] memory, uint256 _rewardSum);
    function processAutoUnlockedStakesIndexFix(address _user, uint256 index, uint256 _time) external view returns (uint256 rewardSum);
    function getWithdrawableRewardFixPlan(address _user) external view returns (uint256 sumReward);

    // User data
    function getUserStakeLength(address _user) external view returns (uint256 _length);
    function userStakeDetails(address _user, uint256 index) external view returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    );

    // Withdraw tracking
    function totalWithdrawSelf(address _user) external view returns (uint256);
    function totalWithdrawUpliner(address _user) external view returns (uint256);
    function totalWithdrawDownLiner(address _user) external view returns (uint256);
}

interface IFixPlan480 {
    struct StakeDetails {
        uint256 stakedAmount;
        uint256 stakeTimestamp;
        uint256 unStakeTimestamp;
        uint256 perStakeReward;
        uint256 planDay;
        bool unstake;
    }

    event DepositFixPlan(address indexed _user, uint256 amount, uint256 time);
    event Unstake(address indexed _user, uint256 index, uint256 _day, uint256 time);
    event Claim(address indexed _user, uint256 number, uint256 time);

    // Core functions
    function initialize(address _Plan) external;
    function depositFixPlan(address _user, uint256 _amount) external;
    function unstakeFixPlan(address _user, uint256 index) external returns (uint256 _unStakeAmount);
    function claim(address _user, uint256 _number) external returns (uint256 diff);

    // User data
    function getUserStakeLength(address _user) external view returns (uint256 _length);
    function userStakeDetails(address _user, uint256 index) external view returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    );

    // Rewards
    function getSelfRewardFromDownLiner(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime);
    function getSelfRewardFromUpLiner(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime);
    function gettotalRewardFlexiblePlan(
        address _user,
        uint256 _time,
        uint256 level,
        uint256 _currentTime
    ) external view returns (uint256[] memory, uint256 _rewardSum);
    function processAutoUnlockedStakesIndexFix(address _user, uint256 index, uint256 _time) external view returns (uint256 rewardSum);
    function getWithdrawableRewardFixPlan(address _user) external view returns (uint256 sumReward);

    // Withdraw tracking
    function totalWithdrawSelf(address _user) external view returns (uint256);
    function totalWithdrawUpliner(address _user) external view returns (uint256);
    function totalWithdrawDownLiner(address _user) external view returns (uint256);
}

contract plan is Ownable, ReentrancyGuard{

    ICommunity public Community;
    IFlexiblePlan public FlexiblePlan;
    IFixPlan public FixPlan;
    IFixPlan30 public FixPlan30;
    IFixPlan90 public FixPlan90;
    IFixPlan180 public FixPlan180;
    IFixPlan360 public FixPlan360;
    IFixPlan480 public FixPlan480;

    event ClaimPRP(address indexed _user);
    event CreateAccount(address indexed _member, address indexed _referer,  uint256 time);
    event TitleRewardClaimed(address indexed _user, uint256 totalReward, uint256 totalRewardOnetime, uint256 time);

    constructor(address _Community, address _FlexiblePlan, address _FixPlan,
    address _FixPlan30,
    address _FixPlan90,
    address _FixPlan180,
    address _FixPlan360,
    address _FixPlan480
    ){
        Community = ICommunity(_Community);
        FlexiblePlan = IFlexiblePlan(_FlexiblePlan);
        FixPlan =  IFixPlan(_FixPlan);
        FixPlan30 =  IFixPlan30(_FixPlan30);
        FixPlan90 =  IFixPlan90(_FixPlan90);
        FixPlan180 =  IFixPlan180(_FixPlan180);
        FixPlan360 =  IFixPlan360(_FixPlan360);
        FixPlan480 =  IFixPlan480(_FixPlan480);
    }

    //////////////////////////////////////////////////////////////////////////////////////////////////////

    function joinCommunity(address _referer) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        Community.join(_user, _referer);
        emit CreateAccount(_user, _referer, block.timestamp);
    }

    function getUserDetailsP(address _user) external view 
    returns (
        address referrerAddress,
        uint256 totalTeamMember,
        uint256 directReferralsCount,
        uint256 registrationTime,
        uint256 totalSelfDepositedAmount,
        uint256 totalActiveSelfDepositedAmount,
        uint256 totalTeamMemberDeposit,
        uint256 titleLevel
    ){
           (referrerAddress,totalTeamMember,directReferralsCount,registrationTime,totalSelfDepositedAmount
            ,totalActiveSelfDepositedAmount,totalTeamMemberDeposit,titleLevel) = Community.userDetails(_user);
    }

    function getUserRewardP(address _user, uint256 _titleId) external view 
    returns (uint256 totalAmount,
            uint256 startTime,
            uint256 startDay,
            uint256 claimed,
            uint256 daysClaimed,
            bool isActive,
            bool isClaim){
         (totalAmount,startTime,startDay,claimed,daysClaimed,isActive,isClaim) = Community.getUserReward(_user,_titleId);
    }

    function getCurrentTitleRewardP(address _user) external view returns(uint256 _rewardO,uint256 _rewardCO,uint256 _rewardA,
    uint256 _rewardCA, uint256 _rewardWO, uint256 _rewardWA, uint256 _rewardWT, uint256 _title,
    uint256 _rewardPR,uint256 _rewardPRW) {
        _rewardO = Community.getCurrentTitleRewardOnTime(_user);
        _rewardCO = Community.gettotalTitleRewardOnTime(_user);
        _rewardA = Community.getCurrentTitalRewards(_user);
        _rewardCA = Community.getTotalTitalRewards(_user);
        ///////////////////////////////////////////////////////////////////////////////////////////

        _rewardWO = Community.claimedOnTimeTitleReward(_user);
        _rewardWA = Community.claimedAllTitleReward(_user);
        _rewardWT = Community.claimedTotalTitleReward(_user);
        _title = Community.userCurrentTitle(_user);
        ///////////////////////////////////////////////////////////////////////////////////////////

        _rewardPR = Community.getCurrentPR(_user);
        _rewardPRW = Community.totalWithdrawPR(_user);
    }

    function claimTitleRewardP() external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        (uint256 totalRewardOnetime, uint256 totalReward) = Community.claimTitleReward(_user);
        emit TitleRewardClaimed(_user, totalReward, totalRewardOnetime, block.timestamp);
    }

     function claimPRP() external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        Community.claimPR(_user);
        emit ClaimPRP(_user);
    }

    function getReferralCount(address _user, uint256 level) external view returns(uint256 _count){
        _count = Community.referralCount(_user,level);
    }

    function getPeferralNodeAddress(address _user, uint256 level, uint256 index) external view returns (address _address){
        _address = Community.referralNodeAddress( _user,  level,  index);
    }

    function getReferralLevelUnLock(address _user, uint256 level) external view returns(bool _bool){
        _bool = Community.referralLevelUnLock(_user, level);
    }

    function getReferralLevelUnLockTime(address _user, uint256 level) external view returns(uint256 _time){
        _time = Community.referralLevelUnLockTime(_user, level);
    }

    function getUplineLevelOpen(address _user) external view returns(uint256 _uLevel){
        _uLevel = Community.uplineLevelOpen(_user);
    }

    function getUplineLevelOpenTime(address _user, uint256 level) external view returns(uint256 _time){
        _time = Community.uplineLevelOpenTime( _user,  level);
    }

    function getUplineLevelOpenBool(address _user, uint256 level) external view returns(bool _isULevel){
        _isULevel = Community.uplineLevelOpenBool( _user,  level);
    }

    //////////////////////////////////////////////////////////////////////////////////////////////////////

    function depositFlexiblePlanP(uint256 _amount) external{
        address _user = msg.sender;
        FlexiblePlan.depositFlexiblePlan(_user, _amount);
    }

    function getUserStakeLengthP(address _user) external view returns (uint256 _length){
        _length = FlexiblePlan.getUserStakeLength(_user);
    }

    function userStakeDetailsFlexiblePlan(address _user, uint256 index) external view 
    returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        bool unstake
    ){
        (stakedAmount,stakeTimestamp, unStakeTimestamp,perStakeReward,unstake) = FlexiblePlan.userStakeDetails(_user,index);
    }

    function getSelfRewardFromDownLinerFlexiblePlan(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime){
        (selfRewardDownLiner, _currentTime) =  FlexiblePlan.getSelfRewardFromDownLiner(_user);
    }

    function getSelfRewardFromUpLinerFlexiblePlan(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime){
        (selfRewardUpLiner, _currentTime) = FlexiblePlan.getSelfRewardFromUpLiner(_user);
    }

    function processAutoUnlockedStakesIndexP(address _user,uint256 index) external view returns (uint256 rewardSum){
        rewardSum = FlexiblePlan.processAutoUnlockedStakesIndex(_user, index, block.timestamp);
    }

    function getWithdrawRewardFlexiblePlanP(address _user) external view returns (uint256 totalReward){
        totalReward = FlexiblePlan.getWithdrawRewardFlexiblePlan(_user);
    }

    function gettotalWithdrawP(address _user) external view returns (uint256 totalRewardU,uint256 totalRewardD){
        totalRewardU = FlexiblePlan.totalWithdrawUpliner(_user);
        totalRewardD = FlexiblePlan.totalWithdrawDownLiner(_user);
    }

    function unstakeFlexiblePlanP(uint256 index) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FlexiblePlan.unstakeFlexiblePlan(_user,index);
    }

    function claimFlexiblePlan(uint _number) external nonReentrant{
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FlexiblePlan.claim(_user,_number);
    }

    ////////////////////////////////////////////////////////////////////////////////////////////////////////////

    function depositFixPlanP0(uint256 _amount) external{
        address _user = msg.sender;
        FixPlan.depositFixPlan(_user, _amount);
    }

    function getUserStakeLengthP0(address _user) external view returns (uint256 _length){
        _length = FixPlan.getUserStakeLength(_user);
    }

    function userStakeDetailsFlixPlan0(address _user, uint256 index) external view 
    returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    ){
        (stakedAmount,stakeTimestamp, unStakeTimestamp,perStakeReward,planDay,unstake) = 
        FixPlan.userStakeDetails(_user,index);
    }

    function getSelfRewardFromDownLinerFixPlan0(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime){
        (selfRewardDownLiner, _currentTime) =  FixPlan.getSelfRewardFromDownLiner(_user);
    }

    function getSelfRewardFromUpLinerFixPlan0(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime){
        (selfRewardUpLiner, _currentTime) = FixPlan.getSelfRewardFromUpLiner(_user);
    }

    function processAutoUnlockedStakesIndexP0(address _user,uint256 index) external view returns (uint256 rewardSum){
        rewardSum = FixPlan.processAutoUnlockedStakesIndexFix(_user, index, block.timestamp);
    }

    function getWithdrawableRewardFixPlanP0(address _user) external view returns (uint256 totalReward){
        totalReward = FixPlan.getWithdrawableRewardFixPlan(_user);
    }

    function gettotalWithdrawP0(address _user) external view returns (uint256 totalRewardU,uint256 totalRewardD){
        totalRewardU = FixPlan.totalWithdrawUpliner(_user);
        totalRewardD = FixPlan.totalWithdrawDownLiner(_user);
    }

    function unstakeFixPlanP0(uint256 index) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan.unstakeFixPlan(_user,index);
    }

    function claimFixPlan0(uint _number) external nonReentrant{
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan.claim(_user,_number);
    }

    /////////////////////////////////////// 30  /////////////////////////////////////////////////////////////////

    function depositFixPlanP30(uint256 _amount) external{
        address _user = msg.sender;
        FixPlan30.depositFixPlan(_user, _amount);
    }

    function getUserStakeLengthP30(address _user) external view returns (uint256 _length){
        _length = FixPlan30.getUserStakeLength(_user);
    }

    function userStakeDetailsFlixPlan30(address _user, uint256 index) external view 
    returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    ){
        (stakedAmount,stakeTimestamp, unStakeTimestamp,perStakeReward,planDay,unstake) = 
        FixPlan30.userStakeDetails(_user,index);
    }

    function getSelfRewardFromDownLinerFixPlan30(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime){
        (selfRewardDownLiner, _currentTime) =  FixPlan30.getSelfRewardFromDownLiner(_user);
    }

    function getSelfRewardFromUpLinerFixPlan30(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime){
        (selfRewardUpLiner, _currentTime) = FixPlan30.getSelfRewardFromUpLiner(_user);
    }

    function processAutoUnlockedStakesIndexP30(address _user,uint256 index) external view returns (uint256 rewardSum){
        rewardSum = FixPlan30.processAutoUnlockedStakesIndexFix(_user, index, block.timestamp);
    }

    function getWithdrawableRewardFixPlanP30(address _user) external view returns (uint256 totalReward){
        totalReward = FixPlan30.getWithdrawableRewardFixPlan(_user);
    }

    function gettotalWithdrawP30(address _user) external view returns (uint256 totalRewardU,uint256 totalRewardD){
        totalRewardU = FixPlan30.totalWithdrawUpliner(_user);
        totalRewardD = FixPlan30.totalWithdrawDownLiner(_user);
    }

    function unstakeFixPlanP30(uint256 index) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan30.unstakeFixPlan(_user,index);
    }

    function claimFixPlan30(uint _number) external nonReentrant{
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan30.claim(_user,_number);
    }

    //////////////////////////////////////// 90 //////////////////////////////////////////////////////////////////

    function depositFixPlanP90(uint256 _amount) external{
        address _user = msg.sender;
        FixPlan90.depositFixPlan(_user, _amount);   
    }

    function getUserStakeLengthP90(address _user) external view returns (uint256 _length){
        _length = FixPlan90.getUserStakeLength(_user);
    }

    function userStakeDetailsFlixPlan90(address _user, uint256 index) external view 
    returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    ){
        (stakedAmount,stakeTimestamp, unStakeTimestamp,perStakeReward,planDay,unstake) = 
        FixPlan90.userStakeDetails(_user,index);
    }

    function getSelfRewardFromDownLinerFixPlan90(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime){
        (selfRewardDownLiner, _currentTime) =  FixPlan90.getSelfRewardFromDownLiner(_user);
    }

    function getSelfRewardFromUpLinerFixPlan90(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime){
        (selfRewardUpLiner, _currentTime) = FixPlan90.getSelfRewardFromUpLiner(_user);
    }

    function processAutoUnlockedStakesIndexP90(address _user,uint256 index) external view returns (uint256 rewardSum){
        rewardSum = FixPlan90.processAutoUnlockedStakesIndexFix(_user, index, block.timestamp);
    }

    function getWithdrawableRewardFixPlanP90(address _user) external view returns (uint256 totalReward){
        totalReward = FixPlan90.getWithdrawableRewardFixPlan(_user);
    }

    function gettotalWithdraw90(address _user) external view returns (uint256 totalRewardU,uint256 totalRewardD){
        totalRewardU = FixPlan90.totalWithdrawUpliner(_user);
        totalRewardD = FixPlan90.totalWithdrawDownLiner(_user);
    }

    function unstakeFixPlanP90(uint256 index) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan90.unstakeFixPlan(_user,index);
    }

    function claimFixPlan90(uint _number) external nonReentrant{
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan90.claim(_user,_number);
    }

    /////////////////////////////////////// 180  /////////////////////////////////////////////////////////////////

    function depositFixPlanP180(uint256 _amount) external{
        address _user = msg.sender;
        FixPlan180.depositFixPlan(_user, _amount);
    }

    function getUserStakeLengthP180(address _user) external view returns (uint256 _length){
        _length = FixPlan180.getUserStakeLength(_user);
    }

    function userStakeDetailsFlixPlan180(address _user, uint256 index) external view 
    returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    ){
        (stakedAmount,stakeTimestamp, unStakeTimestamp,perStakeReward,planDay,unstake) = 
        FixPlan180.userStakeDetails(_user,index);
    }

    function getSelfRewardFromDownLinerFixPlan180(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime){
        (selfRewardDownLiner, _currentTime) =  FixPlan180.getSelfRewardFromDownLiner(_user);
    }

    function getSelfRewardFromUpLinerFixPlan180(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime){
        (selfRewardUpLiner, _currentTime) = FixPlan180.getSelfRewardFromUpLiner(_user);
    }

    function processAutoUnlockedStakesIndexP180(address _user,uint256 index) external view returns (uint256 rewardSum){
        rewardSum = FixPlan180.processAutoUnlockedStakesIndexFix(_user, index, block.timestamp);
    }

    function getWithdrawableRewardFixPlanP180(address _user) external view returns (uint256 totalReward){
        totalReward = FixPlan180.getWithdrawableRewardFixPlan(_user);
    }

    function gettotalWithdraw180(address _user) external view returns (uint256 totalRewardU,uint256 totalRewardD){
        totalRewardU = FixPlan180.totalWithdrawUpliner(_user);
        totalRewardD = FixPlan180.totalWithdrawDownLiner(_user);
    }

    function unstakeFixPlanP180(uint256 index) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan180.unstakeFixPlan(_user,index);
    }

    function claimFixPlan180(uint _number) external nonReentrant{
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan180.claim(_user,_number);
    }
/////////////////////////////////////// 360  /////////////////////////////////////////////////////////////////

    function depositFixPlanP360(uint256 _amount) external{
        address _user = msg.sender;
        FixPlan360.depositFixPlan(_user, _amount);
    }

    function getUserStakeLengthP360(address _user) external view returns (uint256 _length){
        _length = FixPlan360.getUserStakeLength(_user);
    }

    function userStakeDetailsFlixPlan360(address _user, uint256 index) external view 
    returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    ){
        (stakedAmount,stakeTimestamp, unStakeTimestamp,perStakeReward,planDay,unstake) = 
        FixPlan360.userStakeDetails(_user,index);
    }

    function getSelfRewardFromDownLinerFixPlan360(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime){
        (selfRewardDownLiner, _currentTime) =  FixPlan360.getSelfRewardFromDownLiner(_user);
    }

    function getSelfRewardFromUpLinerFixPlan360(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime){
        (selfRewardUpLiner, _currentTime) = FixPlan360.getSelfRewardFromUpLiner(_user);
    }

    function processAutoUnlockedStakesIndexP360(address _user,uint256 index) external view returns (uint256 rewardSum){
        rewardSum = FixPlan360.processAutoUnlockedStakesIndexFix(_user, index, block.timestamp);
    }

    function getWithdrawableRewardFixPlanP360(address _user) external view returns (uint256 totalReward){
        totalReward = FixPlan360.getWithdrawableRewardFixPlan(_user);
    }

    function gettotalWithdraw360(address _user) external view returns (uint256 totalRewardU,uint256 totalRewardD){
        totalRewardU = FixPlan360.totalWithdrawUpliner(_user);
        totalRewardD = FixPlan360.totalWithdrawDownLiner(_user);
    }

    function unstakeFixPlanP360(uint256 index) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan360.unstakeFixPlan(_user,index);
    }

    function claimFixPlan360(uint _number) external nonReentrant{
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan360.claim(_user,_number);
    }
/////////////////////////////////////// 480  /////////////////////////////////////////////////////////////////

    function depositFixPlanP480(uint256 _amount) external{
        address _user = msg.sender;
        FixPlan480.depositFixPlan(_user, _amount);
    }

    function getUserStakeLengthP480(address _user) external view returns (uint256 _length){
        _length = FixPlan480.getUserStakeLength(_user);
    }

    function userStakeDetailsFlixPlan480(address _user, uint256 index) external view 
    returns (
        uint256 stakedAmount,
        uint256 stakeTimestamp,
        uint256 unStakeTimestamp,
        uint256 perStakeReward,
        uint256 planDay,
        bool unstake
    ){
        (stakedAmount,stakeTimestamp, unStakeTimestamp,perStakeReward,planDay,unstake) = 
        FixPlan480.userStakeDetails(_user,index);
    }

    function getSelfRewardFromDownLinerFixPlan480(address _user) external view returns (uint256 selfRewardDownLiner, uint256 _currentTime){
        (selfRewardDownLiner, _currentTime) =  FixPlan480.getSelfRewardFromDownLiner(_user);
    }

    function getSelfRewardFromUpLinerFixPlan480(address _user) external view returns (uint256 selfRewardUpLiner, uint256 _currentTime){
        (selfRewardUpLiner, _currentTime) = FixPlan480.getSelfRewardFromUpLiner(_user);
    }

    function processAutoUnlockedStakesIndexP480(address _user,uint256 index) external view returns (uint256 rewardSum){
        rewardSum = FixPlan480.processAutoUnlockedStakesIndexFix(_user, index, block.timestamp);
    }

    function getWithdrawableRewardFixPlanP480(address _user) external view returns (uint256 totalReward){
        totalReward = FixPlan480.getWithdrawableRewardFixPlan(_user);
    }

    function gettotalWithdraw480(address _user) external view returns (uint256 totalRewardU,uint256 totalRewardD){
        totalRewardU = FixPlan480.totalWithdrawUpliner(_user);
        totalRewardD = FixPlan480.totalWithdrawDownLiner(_user);
    }

    function unstakeFixPlanP480(uint256 index) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan480.unstakeFixPlan(_user,index);
    }

    function claimFixPlan480(uint _number) external nonReentrant{
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        FixPlan480.claim(_user,_number);
    }
}

