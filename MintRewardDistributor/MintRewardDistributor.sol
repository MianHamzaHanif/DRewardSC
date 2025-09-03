// SPDX-License-Identifier: MIT
pragma solidity >=0.6.0 <0.8.0;
import "./SafeERC20Upgradeable.sol";
import "./IERC20Upgradeable.sol";
import "./SafeMathUpgradeable.sol";


import "./RewardDistributor.sol";

interface IMint {
    function mint(address account_, uint256 amount_) external;
}

contract MintRewardDistributor is RewardDistributor {
    using SafeERC20Upgradeable for IERC20Upgradeable;
    using SafeMathUpgradeable for uint256;

    address public daoPool;

    function claim() override external {
        address account = msg.sender;
        uint256 amount = claimable(account);
        require(amount > 0, "Not claimable");

        rewardOf[account].claimed = amount.add(rewardOf[account].claimed);
        claimed = amount.add(claimed);

        IMint(token).mint(address(this), amount);

        IERC20Upgradeable(token).safeApprove(turbine, amount);
        ITurbine(turbine).receiveTurbine(account, amount);

        emit RewardClaimed(account, amount);
    }

    function setDaoPool(address _daoPool) external {
        require(msg.sender == accountant, "Unauthorized");
        // require(daoPool == address(0), "Dao pool already set");
        daoPool = _daoPool;
    }

    function daoPoolClaim() external {
         
        uint256 amount = claimable(daoPool);
        require(amount > 0, "No claimable");

        rewardOf[daoPool].claimed = amount.add(rewardOf[daoPool].claimed);
        claimed = amount.add(claimed);

        IMint(token).mint(address(this), amount);
        IERC20Upgradeable(token).transfer(daoPool, amount);

        emit RewardClaimed(daoPool, amount);
    }
}