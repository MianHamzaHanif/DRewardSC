// SPDX-License-Identifier: MIT
pragma solidity >=0.6.0 <0.8.0;
pragma abicoder v2;

import "./AccessControlUpgradeable.sol";
import "./SafeERC20Upgradeable.sol";
import "./IERC20Upgradeable.sol";
import "./SafeMathUpgradeable.sol";

interface IsToken is IERC20Upgradeable {
    struct StakeRecord {
        uint256 principal;
        uint256 gons;
        uint256 startEpoch;
        uint256 expiry;
        bool exists;
    }

    function stakes(address) external view returns (StakeRecord memory);
    function warmupStakes(address) external view returns (StakeRecord memory);
    function balanceForGons(uint256 gons) external view returns (uint256);
}

interface IStaking {
    struct Claim {
        uint256 deposit;
        uint256 gons;
        uint256 expiry;
        bool lock; // prevents malicious delays
    }

    function warmupInfo(address _address) external view returns (Claim memory);
}

interface IStakingEx {
    struct Claim {
        uint256 deposit;
        uint256 gons;
        uint256 expiry;
        bool lock; // prevents malicious delays
    }
    function stakeExClaimInfo(
        address _address
    ) external view returns (Claim memory);
}

interface IStakeBond {
    function getDepositorBalance(address) external view returns (uint);
}

interface IPhoneStake {
    function getStakedAmount(address user) external view returns (uint256);
}

contract DaoRewardPool is AccessControlUpgradeable {
    using SafeMathUpgradeable for uint256;
    using SafeERC20Upgradeable for IERC20Upgradeable;

    bytes32 public constant RATIO_OPERATOR = keccak256("RATIO_OPERATOR");
    bytes32 public constant REWARD_OPERATOR = keccak256("REWARD_OPERATOR");
    bytes32 public constant WITHDRAW = keccak256("WITHDRAW");

    uint256 public constant precision = 100e3;
    uint256 public discipleRewardRatio;
    uint256 public masterRewardRatio;
    address public token;
    address public daoPoolRewardDistributor;
    address public demandStaking;

    mapping(uint256 => DistributeStatus) public distributedAtEpoch;
    address[] public stakeBonds;

    address public stakingEx;
    address public stakingEx2;

    address public phoneStake;
    struct DistributeStatus {
        uint256 amt;
        bool distributed;
    }

    modifier onlyRole(bytes32 role) {
        require(
            hasRole(role, msg.sender),
            string(abi.encodePacked("Require role ", role))
        );
        _;
    }

    event InviteError(address from, address to, string errorMessage);
    event InviteErrorBytes(address from, address to, bytes errorBytes);
    event DistributeDaoPoolReward(address distributor, uint256 amt);
    event Withdrawn(address asset, address recipient, uint256 amt);

    function initialize(
        address _ratioOperator,
        address _rewardOperator,
        address _token,
        address _daoPoolRewardDistributor,
        address _demandStaking
    ) external initializer {
        __AccessControl_init();

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);

        _setupRole(RATIO_OPERATOR, msg.sender);
        _setupRole(RATIO_OPERATOR, _ratioOperator);

        _setupRole(REWARD_OPERATOR, _rewardOperator);

        _setupRole(WITHDRAW, msg.sender);

        masterRewardRatio = (precision * 13) / 10000;
        discipleRewardRatio = (precision * 1) / 1000;
        token = _token;
        daoPoolRewardDistributor = _daoPoolRewardDistributor;
        demandStaking = _demandStaking;
    }

    function withdrawToken(
        address asset,
        address recipient,
        uint amt
    ) external onlyRole(WITHDRAW) {
        IERC20Upgradeable(asset).safeTransfer(recipient, amt);
        emit Withdrawn(asset, recipient, amt);
    }

    function distributeReward(
        uint256 epoch,
        uint256 amt
    ) external onlyRole(REWARD_OPERATOR) {
        if (!distributedAtEpoch[epoch].distributed) {
            distributedAtEpoch[epoch].distributed = true;
            distributedAtEpoch[epoch].amt = amt;
            if (amt > 0) {
                IERC20Upgradeable(token).safeTransfer(
                    daoPoolRewardDistributor,
                    amt
                );
            }
            emit DistributeDaoPoolReward(token, amt);
        }
    }

    function setRatio(
        uint8 ratioType,
        uint256 ratio
    ) external onlyRole(RATIO_OPERATOR) {
        require(ratio <= precision, "Exceeds precision");

        if (ratioType == 0) {
            discipleRewardRatio = ratio;
        } else if (ratioType == 1) {
            masterRewardRatio = ratio;
        } else {
            revert("Wrong ratio");
        }
        require(discipleRewardRatio <= masterRewardRatio, "!Disciple");
    }

    function getStakedAmount(
        address sToken,
        address stakingContract,
        address user
    ) public view returns (uint256 _stakedAmount) {
        IsToken.StakeRecord memory stakeRecord = IsToken(demandStaking).stakes(
            user
        );
        uint256 stakeAmount = IsToken(sToken).balanceForGons(stakeRecord.gons);

        IsToken.StakeRecord memory warnupStakeRecord = IsToken(demandStaking)
            .warmupStakes(user);
        uint256 warmupStakeAmount = IsToken(sToken).balanceForGons(
            warnupStakeRecord.gons
        );

        _stakedAmount = stakeAmount.add(warmupStakeAmount);

        uint256 i = 0;
        uint256 len = stakeBonds.length;

        for (; i < len; i++) {
            _stakedAmount += IStakeBond(stakeBonds[i]).getDepositorBalance(
                user
            );
        }
        if(phoneStake != address(0)) {
            _stakedAmount += IPhoneStake(phoneStake).getStakedAmount(user);
        }
    }

    function batchGetStakedAmount(
        address sToken,
        address stakingContract,
        address[] calldata users
    ) external view returns (uint256[] memory stakedAmts) {
        stakedAmts = new uint[](users.length);
        for (uint256 i = 0; i < users.length; ++i) {
            stakedAmts[i] = getStakedAmount(sToken, stakingContract, users[i]);
        }
    }

    function setStakingEx(
        address _stakingEx
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        stakingEx = _stakingEx;
    }
    function setStakingEx2(
        address _stakingEx2
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        stakingEx2 = _stakingEx2;
    }

    function setStakeBonds(
        address[] calldata _stakeBonds
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        stakeBonds = _stakeBonds;
    }

    function setStakeBond(
        uint index,
        address _stakeBond
    ) external onlyRole(DEFAULT_ADMIN_ROLE) {
        stakeBonds[index] = _stakeBond;
    }

    function setPhoneStake(address _phoneStake) external onlyRole(DEFAULT_ADMIN_ROLE) {
        phoneStake = _phoneStake;
    }
}