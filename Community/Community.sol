// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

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

interface ITurbine {
    // Events
    event RebaseDistribute(uint256 _amount);
    event Contractisted(address indexed user, bool status);
    event Withdraw(address indexed _user, uint256 _amount, uint256 fee, uint256 half);
    event ServiceReward(address indexed caller, address indexed user, uint256 time);
    event ClaimedInfo(address indexed caller, address indexed _user, uint256 _amount);

    // Core Functions
    function extraRewardOnClaim(address _user, uint256 _amount) external;
    function claimedInfo(address _user, uint256 _amount) external;
    function serviceReward(address _user, uint256 _amount) external;
    function withdraw(uint256 _day) external;

    // View Functions
    function getCurrentWithdrawReward(address _user) external view returns (uint256 totalReward);
    function getUserServiceDetailsLength(address _user) external view returns (uint256);
    function getUserClaimsLength(address _user) external view returns (uint256);
    function getUserClaimDetailsLength(address _user) external view returns (uint256);
    function getUserWithdrawDetailsLength(address _user) external view returns (uint256);
    function getUserDistributionsLength(address _user) external view returns (uint256);

    // Contract List Management
    function addContractlist(address[] calldata _users) external;
    function removeContractlist(address[] calldata _users) external;

    // Read-only mappings
    function contractisted(address _user) external view returns (bool);
    function userTotalClaimedAmount(address _user) external view returns (uint256);
    function userTotalWithdrawAmount(address _user) external view returns (uint256);
    function userPendingClaimedAmount(address _user) external view returns (uint256);
    function userTotalRebatedAmount(address _user) external view returns (uint256);
}

contract Community is Ownable {

    using SafeMath for uint256;
    ITurbine public Turbine;

    address public commRoot;
    address public planContract;

    uint256 public cycleDays;
    uint256 public IdStart;
    uint256 public contractStartTime;
    
    uint256 public basePercent = 31;  // 0.31%
    uint256 public maxPercent = 100;  // 1.00%
    uint256 public secondInDay = 300;
    // uint256 public secondInDay = 86400;
    uint256 public autoLockedDayInSecond = 300;
    // uint256 public autoLockedDayInSecond = 43200;

    uint256 public referralChainLength = 10;

    uint256 public constant LEVEL_OPEN_5 = 5;
    uint256 public constant LEVEL_OPEN_10 = 10;
    uint256 public constant LEVEL_OPEN_5_AMOUNT = 3000e18;
    uint256 public constant LEVEL_OPEN_10_AMOUNT = 5000e18;

    mapping(address => uint256) public uplineLevelOpen;
    mapping(address => mapping(uint256 => uint256)) public uplineLevelOpenTime;
    mapping(address => mapping(uint256 => bool)) public uplineLevelOpenBool;
    
    mapping(uint256 =>address) public getaddress;
    mapping(address => bool) public contractisted;
    mapping(address => mapping(uint256 => uint256)) public titalRewardStartTime;
    mapping(address => mapping(uint256 => uint256)) public titalRewardEndTime;
    mapping(address => mapping(uint256 => uint256)) public getTitalReward;

    mapping(address => mapping(uint256 => uint256)) public referralCount;
    mapping(address => mapping(uint256 => bool)) public referralLevelUnLock;
    mapping(address => mapping(uint256 => uint256)) public referralLevelUnLockTime;
    mapping(address => mapping(uint256 => mapping(uint256 => address)))public referralNodeAddress;
    mapping(uint256 => address[]) public titleMembers;

    mapping(address => uint256) public userCurrentTitle;
    mapping(uint256 => uint256) public dayTotalDeposit;
    mapping(uint256 => mapping(uint256 => uint256)) public dayPRPerUser;
    mapping(uint256 => mapping(uint256 => bool)) public dayPRPerUserDone;
    mapping(uint256 => uint256) public poolRatePerMille;
    mapping(address => uint256) public totalWithdrawPR;
    mapping(address => uint256) public totalWithdrawPRDay;
    

    struct RewardInfo {
        uint256 totalAmount;
        uint256 startTime;
        uint256 startDay;
        uint256 claimed;
        uint256 daysClaimed;
        bool isActive;
        bool isClaim;
    }
    mapping(address => mapping(uint256 => RewardInfo)) public userRewards;

    struct Title {
        uint256 personalStake;
        uint256 directReferrals;
        uint256 smallAreaVolume;
        uint256 rewardRate; 
        uint256 oneTimeReward;
        uint256 rewardTime;
    }

    Title[] public titles;

    mapping(address => uint256) public claimedOnTimeTitleReward; // already claimed reward
    mapping(address => uint256) public claimedAllTitleReward; // already claimed reward
    mapping(address => uint256) public claimedTotalTitleReward; // already claimed reward


    struct UserInfo {
        address referrerAddress; // The address of the referring user
        uint256 totalTeamMember;
        uint256 directReferralsCount;
        uint256 registrationTime; // When the user was registered
        uint256 totalSelfDepositedAmount; // Total deposited by this user
        uint256 totalActiveSelfDepositedAmount; // Total deposited by this user
        uint256 totalTeamMemberDeposit; // Total withdrawn by this user
        uint256 titleLevel;
    }
    mapping(address => UserInfo) public userDetails;

    event Contractisted(address indexed user, bool status);
    event ClaimPR(address indexed user, uint256 totalReward);
    event Joined(address indexed _Plan, address indexed referrer);
    event UpdateP(address indexed user, uint256 amount, uint256 day);
    event UpdateN(address indexed user, uint256 amount, uint256 day);
    event CreateAccount(address indexed _member, address indexed _referer);
    event TitleUpgraded(address indexed user, uint256 from, uint256 to, uint256 day);
    event TitleRewardClaimed(address indexed _user, uint256 totalReward, uint256 totalRewardOnetime, uint256 time);
    event UplineReward(address indexed staker, address indexed upline, uint256 level, uint256 perMille, uint256 amount);

    constructor(address _commRoot) {
        IdStart = 1;
        getaddress[1] = _commRoot;
        cycleDays = (maxPercent - basePercent) + 1; // e.g., 70 days
        commRoot = _commRoot;
        contractStartTime = block.timestamp;

        poolRatePerMille[10] = 10; // 1%
        poolRatePerMille[11] = 20; // 2%
        poolRatePerMille[12] = 30; // 3% 

        // initialize titles (from your table)
        titles.push(Title(1600e18, 10, 20000e18, 30e18, 200e18, 40));
        titles.push(Title(2000e18, 10, 60000e18, 120e18, 300e18, 60));
        titles.push(Title(3000e18, 10, 150000e18, 350e18, 500e18, 90));
        titles.push(Title(5000e18, 15, 350000e18, 500e18, 700e18, 100));
        titles.push(Title(7000e18, 15, 800000e18, 1500e18, 800e18, 120));
        titles.push(Title(10000e18, 15, 1600000e18, 2500e18, 1000e18, 140));
        titles.push(Title(20000e18, 20, 3500000e18, 5000e18, 3000e18, 150));
        titles.push(Title(20000e18, 20, 7500000e18, 15000e18, 5000e18, 170));
        titles.push(Title(20000e18, 20, 15000000e18, 15000e18, 7000e18,180));
        titles.push(Title(20000e18, 30, 30000000e18, 10000e18, 10000e18, 200));
        titles.push(Title(20000e18, 30, 60000000e18, 20000e18, 10000e18 , 200));
        titles.push(Title(20000e18, 30, 120000000e18, 30000e18, 10000e18, 200));

        // titles.push(Title(1600e18, 2, 20000e18, 30e18, 200e18, 40));
        // titles.push(Title(2000e18, 3, 60000e18, 120e18, 300e18, 60));
        // titles.push(Title(3000e18, 4, 150000e18, 350e18, 500e18, 90));
        // titles.push(Title(5000e18, 5, 350000e18, 500e18, 700e18, 100));
        // titles.push(Title(7000e18, 6, 800000e18, 1500e18, 800e18, 120));
        // titles.push(Title(10000e18, 7, 1600000e18, 2500e18, 1000e18, 140));
        // titles.push(Title(20000e18, 8, 3500000e18, 5000e18, 3000e18, 150));
        // titles.push(Title(20000e18, 9, 7500000e18, 15000e18, 5000e18, 170));
        // titles.push(Title(20000e18, 10, 15000000e18, 15000e18, 7000e18,180));
        // titles.push(Title(20000e18, 11, 30000000e18, 10000e18, 10000e18, 200));
        // titles.push(Title(20000e18, 12, 60000000e18, 20000e18, 10000e18 , 200));
        // titles.push(Title(20000e18, 13, 120000000e18, 30000e18, 10000e18, 200));
    }

    modifier onlyPlanOrListed() {
        // require(msg.sender == planContract || contractisted[msg.sender], "Not authorized");
        _;
    }

    function initialize(address _planContract, address _Turbine) external onlyOwner {
        planContract = _planContract;
        Turbine = ITurbine(_Turbine);
    }

        // ✅ Add multiple users in contractlist
    function addContractlist(address[] calldata _users) external onlyOwner {
        for (uint256 i = 0; i < _users.length; i++) {
            contractisted[_users[i]] = true;
            emit Contractisted(_users[i], true);
        }
    }

    // ✅ Remove multiple users from contractlist
    function removeContractlist(address[] calldata _users) external onlyOwner {
        for (uint256 i = 0; i < _users.length; i++) {
            contractisted[_users[i]] = false;
            emit Contractisted(_users[i], false);
        }
    }

    function getUserReward(address _user, uint256 _titleId) external view 
    returns (uint256 totalAmount, uint256 startTime, uint256 startDay, uint256 claimed, uint256 daysClaimed, bool isActive, bool isClaim) {
        RewardInfo memory r = userRewards[_user][_titleId];
        return (
            r.totalAmount,
            r.startTime,
            r.startDay,
            r.claimed,
            r.daysClaimed,
            r.isActive,
            r.isClaim
        );
    }


    /////////////////////////////////////////////////////////////////////////////////////////////

    function join (address _member, address _referer) external onlyPlanOrListed {
        // require(msg.sender == planContract,"External Access Not Allowed");
        UserInfo storage currentUser = userDetails[_member];
        bool isReferralValid = (
            userDetails[_referer].referrerAddress !=address(0) || _referer == commRoot);
        require(isReferralValid, "Invalid referral address");
        require(currentUser.referrerAddress == address(0),"Referrer already assigned");
        IdStart += 1;
        getaddress[IdStart] = _member;
        currentUser.referrerAddress = _referer;
        currentUser.registrationTime = block.timestamp;
        updateReferralChain(_member, _referer);
        emit CreateAccount(_member, _referer);
    }

    function updateReferralChain(address _currentUser, address _inviter) internal {
        for (uint256 level = 0; level < referralChainLength; level++) {
            if (_inviter != address(0)) {
                referralNodeAddress[_inviter][level][referralCount[_inviter][level]] = _currentUser;
                referralCount[_inviter][level] += 1;
                userDetails[_inviter].totalTeamMember += 1;
                if (_inviter == commRoot) break;
                _inviter = userDetails[_inviter].referrerAddress;
            } else {
                break;
            }
        } 
    }

    function updateAmount(address _user, uint256 _amount) external onlyPlanOrListed  {
        UserInfo storage currentUser = userDetails[_user];
        currentUser.totalSelfDepositedAmount += _amount;
    }

    function updateReferralLevelUnLock(address _user, uint256 level) external onlyPlanOrListed {
        referralLevelUnLock[_user][level] = true;
        referralLevelUnLockTime[_user][level] = block.timestamp;
    }

    function updateTotalTeamMemberDeposit(address _user, uint256 _amount) external onlyPlanOrListed {
        UserInfo storage currentUser = userDetails[_user];
        currentUser.totalTeamMemberDeposit += _amount;
    }

    function updateDirectReferral(address _referer) external onlyPlanOrListed {
        userDetails[_referer].directReferralsCount += 1;
    }
    
    function getfunctionlength() public view returns(uint256 titless){
        titless = titles.length;
    }

    function getTitleMembers(uint256 titleId) public view returns (address[] memory) {
        return titleMembers[titleId];
    }

    function updateUplinerLevel(address _user) external onlyPlanOrListed {
        UserInfo storage u = userDetails[_user];

        //  Check for Level 5 unlock
        if (
            !uplineLevelOpenBool[_user][LEVEL_OPEN_5] &&
            u.totalActiveSelfDepositedAmount >= LEVEL_OPEN_5_AMOUNT &&
            u.directReferralsCount >= LEVEL_OPEN_5
        ) {
            uplineLevelOpen[_user] = LEVEL_OPEN_5;
            uplineLevelOpenTime[_user][LEVEL_OPEN_5] = block.timestamp;
            uplineLevelOpenBool[_user][LEVEL_OPEN_5] = true;
        }

        //  Check for Level 10 unlock
        if (
            !uplineLevelOpenBool[_user][LEVEL_OPEN_10] &&
            u.totalActiveSelfDepositedAmount >= LEVEL_OPEN_10_AMOUNT &&
            u.directReferralsCount >= LEVEL_OPEN_10
        ) {
            uplineLevelOpen[_user] = LEVEL_OPEN_10;
            uplineLevelOpenTime[_user][LEVEL_OPEN_10] = block.timestamp;
            uplineLevelOpenBool[_user][LEVEL_OPEN_10] = true;
        }
    }

    ////////////////////////////////////////////////////////////////////////////////////////

    function getCurrentPR(address _user) public view returns (uint256 totalReward, uint256 uptoDay) {
        uint256 currentDay = (block.timestamp - contractStartTime) / secondInDay;
        uint256 savedDay = totalWithdrawPRDay[_user]; // 0 if never claimed
        uint256 maxIncludedEnd = savedDay;            // keep pointer if nothing included

        for (uint256 titleId = 10; titleId <= 12; ++titleId) {
            RewardInfo storage r = userRewards[_user][titleId];
            if (r.startDay == 0) continue;

            // Title window [titleStart .. titleEnd]
            uint256 titleStart = r.startDay;
            uint256 nextStartTime = userRewards[_user][titleId + 1].startTime;
            uint256 titleEnd = (nextStartTime > 0)
                ? userRewards[_user][titleId + 1].startDay - 1
                : (currentDay > 0 ? currentDay - 1 : 0);

            // Global resume AFTER savedDay (off-by-one fix), but not before titleStart
            uint256 start = titleStart;
            if (savedDay > 0 && savedDay + 1 > start) start = savedDay + 1;

            if (titleEnd < start) continue;

            for (uint256 d = start; d <= titleEnd; ++d) {
                totalReward += dayPRPerUser[d][titleId];
            }
            if (titleEnd > maxIncludedEnd) maxIncludedEnd = titleEnd;
        }

        return (totalReward, maxIncludedEnd);
    }

    function claimPR(address _user) external onlyPlanOrListed {
        // tuple order correct: (amount, uptoDay)
        (uint256 totalReward, uint256 uptoDay) = getCurrentPR(_user);
        require(totalReward > 0, "No reward to claim");
        totalWithdrawPR[_user] += totalReward;
        totalWithdrawPRDay[_user] = uptoDay; 
        Turbine.claimedInfo(_user, totalReward);
        emit ClaimPR(_user, totalReward);
    }


    function updateTotalTeamMemberDepositP(address _user, uint256 _amount, uint256 _stakeDay)
    external onlyPlanOrListed {
        uint256 day = (block.timestamp - contractStartTime) / secondInDay;
        if (day > 0) {
            uint256 prev = day - 1;
            for (uint256 titleId = 10; titleId <= 12; titleId++) {
                if (!dayPRPerUserDone[prev][titleId]) {
                    uint256 members = titleMembers[titleId].length;
                    uint256 perUser = 0;
                    if (members > 0) {
                        uint256 cap = (dayTotalDeposit[prev] * poolRatePerMille[titleId]) / 1000;
                        perUser = cap / members;
                    }
                    dayPRPerUser[prev][titleId] = perUser;
                    dayPRPerUserDone[prev][titleId] = true;
                }
            }
        }

        dayTotalDeposit[day] += _amount;
        UserInfo storage u = userDetails[_user];
        u.totalActiveSelfDepositedAmount += _amount;
        _updateTitle1(_user);
        isCheckSR = false;
        updateReferralDepositP(u.referrerAddress, _amount,_stakeDay);
        emit UpdateP(_user, _amount, _stakeDay);
    }

    bool public isCheckSR = false;

    function updateReferralDepositP(address _inviter, uint256 _amount,  uint256 _stakeDay) internal {
        for (uint256 level = 0; level < referralChainLength; level++) {
            if (_inviter != address(0)) {
                userDetails[_inviter].totalTeamMemberDeposit += _amount;
                _updateTitle(_inviter, _amount, _stakeDay);
                if (_inviter == commRoot) break;
                _inviter = userDetails[_inviter].referrerAddress;
            } else {
                break;
            }
        } 
    }

    function _updateTitle(address _user, uint256 _amount, uint256 _stakeDay) internal {
        UserInfo storage u = userDetails[_user];

        uint256 current = userCurrentTitle[_user]; 
        if (current > 0 && _stakeDay == 180 && !isCheckSR) {
            Turbine.serviceReward(_user, _amount);
            uint256 currentDirects = userCurrentTitle[u.referrerAddress];
            if(currentDirects > 0 && current == currentDirects) {
                Turbine.extraRewardOnClaim(u.referrerAddress,((_amount * 5) / 100));
            }
            isCheckSR = true;
        } 
        uint256 next = current + 1;
        if (next > titles.length) return;

        Title memory t = titles[next - 1];

        // Base gates
        if (u.totalActiveSelfDepositedAmount < t.personalStake) return;
        if (u.directReferralsCount < t.directReferrals) return;

        bool qualifies;
        if (next == 11) {
            // T11 needs >=2 direct legs with title >= T10
            qualifies = _hasAtLeastTwoDirectsWithTitle(_user, 10);
        } else if (next == 12) {
            // T12 needs >=2 direct legs with title >= T11
            qualifies = _hasAtLeastTwoDirectsWithTitle(_user, 11);
        } else {
            // T1–T10 : smallAreaVolume
            uint256 areaVolume = sumExceptMax(_user, u.directReferralsCount);
            qualifies = (areaVolume >= t.smallAreaVolume);
        }

        if (!qualifies) return;

        // Promote exactly one level
        if (current > 0) {
            _removeUserFromTitle(_user, current);
        }
        titleMembers[next].push(_user);
        userCurrentTitle[_user] = next;

        userRewards[_user][next].totalAmount = t.rewardRate;
        userRewards[_user][next].startTime = block.timestamp;
        userRewards[_user][next].startDay = (block.timestamp - contractStartTime) / secondInDay;
        // Reward window activation
        uint256 daysPassed = (block.timestamp - u.registrationTime) / autoLockedDayInSecond;

        if (daysPassed <= t.rewardTime) {
            userRewards[_user][next].isActive = true;
        }
        u.titleLevel = next;
        emit TitleUpgraded(_user, current, next, (block.timestamp - contractStartTime) / secondInDay);
    }

    function sumExceptMax(address user, uint256 direct) public view returns (uint256) {
        uint256 total = 0;
        uint256 maxAmt = 0;

        for (uint256 i = 0; i < direct; ) {
            address ref = referralNodeAddress[user][0][i];
            if (ref != address(0)) {
                UserInfo storage uu = userDetails[ref];
                uint256 amt = uu.totalTeamMemberDeposit + uu.totalActiveSelfDepositedAmount;
                total += amt;
                if (amt > maxAmt) maxAmt = amt;
            }
            unchecked { ++i; }
        }
        return total - maxAmt;
    }

    function _hasAtLeastTwoDirectsWithTitle(address user, uint256 minTitleId) internal view returns (bool) {
        uint256 direct = userDetails[user].directReferralsCount;
        uint256 cnt = 0;
        for (uint256 i = 0; i < direct; i++) {
            address ref = referralNodeAddress[user][0][i]; // level-0 == direct legs
            if (userCurrentTitle[ref] >= minTitleId) {
                cnt++;
                if (cnt >= 2) return true; // early exit for gas
            }
        }
        return false;
    }

    function _removeUserFromTitle(address _user, uint256 titleLevel) internal {
        address[] storage arr = titleMembers[titleLevel];
        for (uint256 i = 0; i < arr.length; i++) {
            if (arr[i] == _user) {
                arr[i] = arr[arr.length - 1]; // move last element
                arr.pop(); // remove last
                break;
            }
        }
    }

    function _updateTitle1(address _user) internal {
        UserInfo storage u = userDetails[_user];

        uint256 current = userCurrentTitle[_user]; 
        uint256 next = current + 1;
        if (next > titles.length) return;

        Title memory t = titles[next - 1];

        // Base gates
        if (u.totalActiveSelfDepositedAmount < t.personalStake) return;
        if (u.directReferralsCount < t.directReferrals) return;

        bool qualifies;
        if (next == 11) {
            // T11 needs >=2 direct legs with title >= T10
            qualifies = _hasAtLeastTwoDirectsWithTitle(_user, 10);
        } else if (next == 12) {
            // T12 needs >=2 direct legs with title >= T11
            qualifies = _hasAtLeastTwoDirectsWithTitle(_user, 11);
        } else {
            // T1–T10 : smallAreaVolume
            uint256 areaVolume = sumExceptMax(_user, u.directReferralsCount);
            qualifies = (areaVolume >= t.smallAreaVolume);
        }

        if (!qualifies) return;

        // Promote exactly one level
        if (current > 0) {
            _removeUserFromTitle(_user, current);
        }
        titleMembers[next].push(_user);
        userCurrentTitle[_user] = next;

        userRewards[_user][next].totalAmount = t.rewardRate;
        userRewards[_user][next].startTime = block.timestamp;
        userRewards[_user][next].startDay = (block.timestamp - contractStartTime) / secondInDay;
        // Reward window activation
        uint256 daysPassed = (block.timestamp - u.registrationTime) / autoLockedDayInSecond;

        if (daysPassed <= t.rewardTime) {
            userRewards[_user][next].isActive = true;
        }
        u.titleLevel = next;
        emit TitleUpgraded(_user, current, next, (block.timestamp - contractStartTime) / secondInDay);
    }

    ////////////////////////////////////////////////////////////////////////////////////////////////////////////

    function getCurrentTitleRewardOnTime(address _user) public view returns (uint256 totalReward) {
        for (uint256 i = 1; i <= titles.length; i++) {
            Title memory t = titles[i - 1];
            if (userRewards[_user][i].isActive && !userRewards[_user][i].isClaim) {
                totalReward += t.oneTimeReward;
            }
        }
    }

    function gettotalTitleRewardOnTime(address _user) public view returns (uint256 totalReward) {
        for (uint256 i = 1; i <= titles.length; i++) {
            Title memory t = titles[i - 1];
            if (userRewards[_user][i].isActive && userRewards[_user][i].isClaim) {
                totalReward += t.oneTimeReward;
            }
        }
    }

    function getCurrentTitalRewards(address _user) public view returns (uint256) {
        uint256 totalClaimable = 0;
        for (uint256 titleId = 1; titleId <= titles.length; titleId++) {
            RewardInfo storage info = userRewards[_user][titleId];
            // ✅ Skip titles that were never achieved
            if (info.startTime == 0) continue;
            uint256 nextStart = userRewards[_user][titleId + 1].startTime; // mapping default 0 is fine
            uint256 endTime = (nextStart > 0) ? nextStart : block.timestamp;
            if (endTime <= info.startTime) continue;
            uint256 daysPassed = (endTime - info.startTime) / autoLockedDayInSecond;
            uint256 rewardDue = info.totalAmount * daysPassed;
            if (rewardDue > info.claimed) {
                totalClaimable += (rewardDue - info.claimed);
            }
        }
        return totalClaimable;
    }

    function getTotalTitalRewards(address _user) public view returns(uint256 totalClaimable) {
        totalClaimable = claimedAllTitleReward[_user];
    }

    ////////////////////////////////////////////////////////////////////////////////////////////////////////////

    function claimTitleRewardOnTime(address _user) internal returns (uint256 totalReward) {
        for (uint256 i = 1; i <= titles.length; i++) {
            Title memory t = titles[i - 1];
            if (userRewards[_user][i].isActive && !userRewards[_user][i].isClaim) {
                totalReward += t.oneTimeReward;
                userRewards[_user][i].isClaim = true;
            }
        }
    }

    function titalRewards(address _user) internal returns (uint256) {
        uint256 totalClaimable = 0;
        for (uint256 titleId = 1; titleId <= titles.length; titleId++) {
            RewardInfo storage info = userRewards[_user][titleId];
            if (info.startTime == 0) continue;
            uint256 nextStart = userRewards[_user][titleId + 1].startTime; // mapping default 0 ok
            uint256 endTime = (nextStart > 0) ? nextStart : block.timestamp;
            if (endTime <= info.startTime) continue;
            uint256 daysPassed = (endTime - info.startTime) / autoLockedDayInSecond;
            uint256 rewardDue = info.totalAmount * daysPassed;
            if (rewardDue > info.claimed) {
                uint256 claimable = rewardDue - info.claimed;
                info.claimed = rewardDue;
                info.daysClaimed = daysPassed;
                totalClaimable += claimable;
            }
        }
        return totalClaimable;
    }


    function claimTitleReward(address _user) external onlyPlanOrListed returns(uint256 totalRewardOnetime, uint256 totalReward){
        totalRewardOnetime = claimTitleRewardOnTime(_user);
        claimedOnTimeTitleReward[_user] += totalRewardOnetime;
        totalReward = titalRewards(_user);
        claimedAllTitleReward[_user] += totalReward;
        uint256 sumA = totalReward + totalRewardOnetime;
        require(sumA > 0, "No reward to claim");
        claimedTotalTitleReward[_user] += sumA;
        Turbine.claimedInfo(_user,sumA);

        UserInfo storage u = userDetails[_user];
        uint256 current = userCurrentTitle[_user];
        uint256 currentDirects = userCurrentTitle[u.referrerAddress];
        if(current > 0 && currentDirects > 0 && current == currentDirects) {
            Turbine.extraRewardOnClaim(u.referrerAddress,sumA);
        }

        emit TitleRewardClaimed(_user, totalReward, totalRewardOnetime, block.timestamp);
    }

    // extraRewardOnClaim

}