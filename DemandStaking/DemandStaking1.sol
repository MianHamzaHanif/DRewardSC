// SPDX-License-Identifier: AGPL-3.0-or-later
pragma solidity 0.7.5;

import "./AccessControl.sol";
import "./ITurbine.sol";
import "./console.sol";

library SafeMath {
  function add(uint256 a, uint256 b) internal pure returns (uint256) {
    uint256 c = a + b;
    require(c >= a, "SafeMath: addition overflow");

    return c;
  }

  function sub(uint256 a, uint256 b) internal pure returns (uint256) {
    return sub(a, b, "SafeMath: subtraction overflow");
  }

  function sub(
    uint256 a,
    uint256 b,
    string memory errorMessage
  ) internal pure returns (uint256) {
    require(b <= a, errorMessage);
    uint256 c = a - b;

    return c;
  }

  function mul(uint256 a, uint256 b) internal pure returns (uint256) {
    if (a == 0) {
      return 0;
    }

    uint256 c = a * b;
    require(c / a == b, "SafeMath: multiplication overflow");

    return c;
  }

  function div(uint256 a, uint256 b) internal pure returns (uint256) {
    return div(a, b, "SafeMath: division by zero");
  }

  function div(
    uint256 a,
    uint256 b,
    string memory errorMessage
  ) internal pure returns (uint256) {
    require(b > 0, errorMessage);
    uint256 c = a / b;
    return c;
  }

  function mod(uint256 a, uint256 b) internal pure returns (uint256) {
    return mod(a, b, "SafeMath: modulo by zero");
  }

  function mod(
    uint256 a,
    uint256 b,
    string memory errorMessage
  ) internal pure returns (uint256) {
    require(b != 0, errorMessage);
    return a % b;
  }

  function sqrrt(uint256 a) internal pure returns (uint c) {
    if (a > 3) {
      c = a;
      uint b = add(div(a, 2), 1);
      while (b < c) {
        c = b;
        b = div(add(div(a, b), b), 2);
      }
    } else if (a != 0) {
      c = 1;
    }
  }
}

interface IERC20 {
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
}

interface IsOHM {
    function gonsForBalance(uint256 amount) external view returns (uint256);
    function balanceForGons(uint256 amount) external view returns (uint256);
}

interface IStaking{
  function epoch() external view returns (uint, uint, uint, uint);
  function stake( uint _amount, address _recipient ) external returns ( bool );
  function unstake( uint _amount, bool _trigger ) external;
}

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

    // Public mappings accessors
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



contract DemandStaking is AccessControl {
    using SafeMath for uint256;
    address public wkeyDAO;
    address public sOHM;
    ITurbine public turbine;
    address public staking;
    address public community;
    struct StakeRecord {
        uint256 principal;
        uint256 gons;
        uint256 startEpoch;
        uint256 expiry;
        bool exists;
    }

    mapping(address => StakeRecord) public stakes;
    mapping(address => StakeRecord) public warmupStakes;

    struct StakeDetails {
        uint256 stakedAmount;
        uint256 stakeTimestamp;
        uint256 unStakeTimestamp;
        uint256 perStakeReward;
        uint256 perDayReward;
        uint256 getRewardDay;
        uint256 planDay;
        uint planType;
        bool unstake;
        uint256 startEpoch;
        uint256 gons;
        uint256 expiry;
        bool exists;
    }
    mapping(address => StakeDetails[]) public userStakeDetails;

    uint256 public epochLength;
    uint256 public warmupEpochs;

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    event Staked(address indexed user, uint256 amount);
    event Unstaked(address indexed user, uint256 amount);
    event InterestTransferred(address indexed user, uint256 amount);

    constructor(address _wkeyDAO, address _sOHM, address _staking, address _community, address _turbine, uint _warmupEpochs) {
        wkeyDAO = _wkeyDAO;
        sOHM = _sOHM;
        staking = _staking;
        community =  _community;
        turbine = ITurbine(_turbine);
        warmupEpochs = _warmupEpochs;

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    function stake(uint256 amount, uint _planType, uint8 _day) external {
        require(amount > 0, "Amount must be greater than zero");
        (address referrerAddress,,,,,,,) = ICommunity(community).userDetails(msg.sender);
        require (referrerAddress != address(0), "Please join the community first");
        require(IERC20(wkeyDAO).transferFrom(msg.sender, address(this), amount), "Transfer failed DemandStaking");
        IERC20(wkeyDAO).approve(staking, amount);
        IStaking(staking).stake(amount,msg.sender);
        // StakeRecord memory record = warmupStakes[msg.sender];
        (,uint currentEpoch,,) = IStaking(staking).epoch();
        // warmupStakes[msg.sender] = StakeRecord({
        //     startEpoch: currentEpoch,
        //     principal: record.principal.add(amount),
        //     gons: record.gons.add(IsOHM(sOHM).gonsForBalance(amount)),
        //     expiry: currentEpoch + warmupEpochs,
        //     exists: true
        // });

        userStakeDetails[_msgSender()].push(StakeDetails(
            amount,
            block.number,
            0,
            0,
            0,
            0,
            _day,
            _planType,
            false,
            currentEpoch,
            IsOHM(sOHM).gonsForBalance(amount),
            currentEpoch + warmupEpochs,
            true
        ));

        emit Staked(msg.sender, amount);
    }

    function stake(uint256 amount, address recipient) external {
        console.log("demand staking stake2:",msg.sender,amount,recipient);
        require(amount > 0, "Amount must be greater than zero");

        // Transfer wkeyDAO from user to this contract
        require(IERC20(wkeyDAO).transferFrom(msg.sender, address(this), amount), "Transfer failed");
        console.log("=======>demand staking stake ");

        // Mint swkeyDAO to user
        uint256 principal = amount;
        IERC20(wkeyDAO).approve(staking, principal);
        IStaking(staking).stake(principal,msg.sender);

        // Create a new stake record
        StakeRecord memory record=warmupStakes[recipient];
        (,uint currentEpoch,,) = IStaking(staking).epoch();
        warmupStakes[recipient] = StakeRecord({
            // amount: record.amount.add(amount),
            startEpoch: currentEpoch,
            principal: record.principal.add(principal),
            gons: record.gons.add(IsOHM(sOHM).gonsForBalance(principal)),
            expiry: currentEpoch + warmupEpochs,
            exists: true
        });

        emit Staked(msg.sender, amount);
    }
    
    function claim(address recipient) external {
        StakeRecord memory warmupRecord=warmupStakes[msg.sender];
        require(warmupRecord.exists, "No active stake");
        (,uint epochStaking,,) = IStaking(staking).epoch();
        require(epochStaking >= warmupRecord.startEpoch + warmupEpochs, "Cannot claim before warmup period");

        StakeRecord memory record = stakes[msg.sender];
        stakes[msg.sender] = StakeRecord({
            startEpoch: record.startEpoch,
            principal: record.principal.add(warmupRecord.principal),
            gons: record.gons.add(warmupRecord.gons),
            expiry: 0,
            exists: true
        });
        delete warmupStakes[msg.sender];
    }

    function unstakePrincipal(uint amount) external {
        StakeRecord storage record = stakes[msg.sender];
        require(record.exists, "No active stake");

        require(amount <= record.principal, "Amount exceeds principal");

        uint256 balance = IsOHM(sOHM).balanceForGons(record.gons);

        IERC20(sOHM).approve(staking, amount);
        IStaking(staking).unstake(amount, true);

        record.gons = IsOHM(sOHM).gonsForBalance(balance - amount);

        record.principal = record.principal.sub(amount);

        // Transfer wkeyDAO back to user
        console.log("[debug]balance of wkeydao:", IERC20(wkeyDAO).balanceOf(address(this)));
        IERC20(wkeyDAO).transfer(msg.sender, amount);
        console.log("[debug]transfer wkeydao success");
        emit Unstaked(msg.sender, amount);
    }

    function transferInterestToTurbine(uint amount) external {
        console.log("[debug]transferInterestToTurbine", amount);
        console.log("[debug]sOHM balance",IERC20(sOHM).balanceOf(address(this)));

        StakeRecord storage record = stakes[msg.sender];
        require(record.exists, "No active stake");
        require(record.gons > 0, "Interest amount must be greater than zero");

        uint256 interestAmount = IsOHM(sOHM).balanceForGons(record.gons).sub(record.principal);
        console.log("[debug]interestAmount", interestAmount);

        IERC20(sOHM).approve(staking, interestAmount);
        IStaking(staking).unstake(interestAmount, true);

        console.log("[debug]unstake interest success");

        // Record interest in Turbine contract
        uint balance = IERC20(wkeyDAO).balanceOf(address(this));
        console.log("[debug]transfer interest to turbine", balance);
        
        IERC20(wkeyDAO).approve(address(turbine), interestAmount);
        turbine.receiveTurbine(msg.sender, interestAmount);
        console.log("[debug]transfer interest to turbine success");

        record.gons = IsOHM(sOHM).gonsForBalance(record.principal);

        emit InterestTransferred(msg.sender, interestAmount);
    }

    function setStaking(address _staking) external {
        require(hasRole(ADMIN_ROLE, msg.sender), "Caller is not admin");
        staking = _staking;
    }
}