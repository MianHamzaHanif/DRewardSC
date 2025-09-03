// SPDX-License-Identifier: MIT
pragma solidity >=0.6.0 <0.8.0;

import "./OwnableUpgradeable.sol";
import "./SafeERC20Upgradeable.sol";
import "./IERC20Upgradeable.sol";
import "./SafeMathUpgradeable.sol";

import "./ITurbine.sol";

contract RewardDistributor is OwnableUpgradeable {
    using SafeERC20Upgradeable for IERC20Upgradeable;
    using SafeMathUpgradeable for uint256;

    address public token;
    address public accountant;
    address public turbine;

    struct Reward {
        uint256 total;
        uint256 claimed;
    }

    mapping(address => Reward) public rewardOf;

    uint256 public total;
    uint256 public claimed;

    event RewardIncreased(address indexed account, uint256 amount);
    event RewardClaimed(address indexed account, uint256 amount);

    function _onlyAccountant() internal view {
        require(msg.sender == accountant, "Unauthorized");
    }

    function initialize(address _token, address _accountant, address _turbine) external initializer {
        __Ownable_init();
        token = _token;
        accountant = _accountant;
        turbine = _turbine;
    }

    function setAccount(address _accountant) external onlyOwner {
        accountant = _accountant;
    }

    function setTurbine(address _turbine) external onlyOwner {
        turbine = _turbine;
    }

    function increaseRewards(address[] calldata accounts, uint256[] calldata amounts) external {
        _onlyAccountant();
        require(accounts.length == amounts.length, "Length not match");

        uint256 _total;
        for (uint256 idx = 0; idx < accounts.length; idx++) {
            address account = accounts[idx];
            uint256 amount = amounts[idx];
            require(account != address(0), "Illegal account");

            rewardOf[account].total = rewardOf[account].total.add(amount);
            _total = _total.add(amount);
            emit RewardIncreased(account, amount);
        }

        total = _total.add(total);
    }

    function claimable(address account) public view returns (uint256) {
        Reward storage reward = rewardOf[account];
        return reward.total > reward.claimed ? reward.total - reward.claimed : 0;
    }

    function claim() external virtual {
        address account = msg.sender;
        uint256 amount = claimable(account);
        require(amount > 0, "Not claimable");

        rewardOf[account].claimed = amount.add(rewardOf[account].claimed);
        claimed = amount.add(claimed);
        IERC20Upgradeable(token).safeApprove(turbine, amount);
        ITurbine(turbine).receiveTurbine(account, amount);

        emit RewardClaimed(account, amount);
    }
}