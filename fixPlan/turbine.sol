// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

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
    function getTitleMembers(uint256 titleId) external view returns (address[] memory);
}

interface IERC20 {
    /**
     * @dev Emitted when `value` tokens are moved from one account (`from`) to
     * another (`to`).
     *
     * Note that `value` may be zero.
     */
    event Transfer(address indexed from, address indexed to, uint256 value);

    /**
     * @dev Emitted when the allowance of a `spender` for an `owner` is set by
     * a call to {approve}. `value` is the new allowance.
     */
    event Approval(address indexed owner, address indexed spender, uint256 value);

    /**
     * @dev Returns the value of tokens in existence.
     */
    function totalSupply() external view returns (uint256);

    /**
     * @dev Returns the value of tokens owned by `account`.
     */
    function balanceOf(address account) external view returns (uint256);

    /**
     * @dev Moves a `value` amount of tokens from the caller's account to `to`.
     *
     * Returns a boolean value indicating whether the operation succeeded.
     *
     * Emits a {Transfer} event.
     */
    function transfer(address to, uint256 value) external returns (bool);

    /**
     * @dev Returns the remaining number of tokens that `spender` will be
     * allowed to spend on behalf of `owner` through {transferFrom}. This is
     * zero by default.
     *
     * This value changes when {approve} or {transferFrom} are called.
     */
    function allowance(address owner, address spender) external view returns (uint256);

    /**
     * @dev Sets a `value` amount of tokens as the allowance of `spender` over the
     * caller's tokens.
     *
     * Returns a boolean value indicating whether the operation succeeded.
     *
     * IMPORTANT: Beware that changing an allowance with this method brings the risk
     * that someone may use both the old and the new allowance by unfortunate
     * transaction ordering. One possible solution to mitigate this race
     * condition is to first reduce the spender's allowance to 0 and set the
     * desired value afterwards:
     * https://github.com/ethereum/EIPs/issues/20#issuecomment-263524729
     *
     * Emits an {Approval} event.
     */
    function approve(address spender, uint256 value) external returns (bool);

    /**
     * @dev Moves a `value` amount of tokens from `from` to `to` using the
     * allowance mechanism. `value` is then deducted from the caller's
     * allowance.
     *
     * Returns a boolean value indicating whether the operation succeeded.
     *
     * Emits a {Transfer} event.
     */
    function transferFrom(address from, address to, uint256 value) external returns (bool);
}

contract Turbine is Ownable, ReentrancyGuard {
    using SafeMath for uint256;
    IERC20 public token; 
    ICommunity public Community;

    uint256 public autoLockedDayInSecond = 300;
    // uint256 public autoLockedDayInSecond = 43200;

    struct claimDetails {
        uint256 claimReward;
        uint256 unStakeTimestamp;
        uint256 perDayClaimReward;
        uint256 getRewardDay;
        uint256 planDay;
        bool isWithdraw;
    }
    mapping(address => claimDetails[]) public userClaimDetails;

    struct Claim {
        uint256 amount;
        uint256 time;
        bool status;
    }
    mapping(address => bool) public contractisted;
    mapping(address => Claim[]) public userClaims;
    mapping(uint256 => uint256) public dayPercentage;
    mapping(address => uint256) public userTotalClaimedAmount;
    mapping(address => uint256) public userTotalWithdrawAmount;
    mapping(address => uint256) public userPendingClaimedAmount;
    mapping(address => uint256) public userTotalRebatedAmount;

    struct serviceDetails {
        uint256 value;
        uint256 time;
    }
    mapping(address => serviceDetails[]) public userServiceDetails;

    struct directDetails {
        uint256 value;
        uint256 time;
    }
    mapping(address => directDetails[]) public userDirectDetails;

    struct withdrawDetails {
        uint256 amount;
        uint256 time;
    }
    mapping(address => withdrawDetails[]) public userWithdrawDetails;

    struct Distribution {
        uint256 amount;
        uint256 time;  
    }
    mapping(address => Distribution[]) public userRebateDistributions;

    struct ExtraReward {
        uint256 amount;
        uint256 time;  
    }
    mapping(address => ExtraReward[]) public userExtraReward;

    event RebaseDistribute(uint256 _amount);
    event Contractisted(address indexed user, bool status);
    event Withdraw(address indexed _user, uint256 _amount, uint256 fee, uint256 half);
    event ServiceReward(address indexed caller, address indexed user, uint256 time);
    event ExtraRewardOnClaim(address indexed caller, address indexed user, uint256 time);
    event ClaimedInfo(address indexed caller, address indexed _user, uint256 _amount);


    constructor(address _token, address _community){
        dayPercentage[5] = 15;
        dayPercentage[10] = 10;
        dayPercentage[15] = 5;
        dayPercentage[20] = 1;
        token = IERC20(_token);
        Community= ICommunity(_community);
    }

    function claimedInfo(address _user, uint256 _amount) external {
        // require(contractisted[msg.sender],"Only those Contract can call this function");
        userClaims[_user].push(
            Claim({
                amount: _amount,
                time: block.timestamp,
                status: true
            })
        );
        userTotalClaimedAmount[_user] += _amount;
        userPendingClaimedAmount[_user] += _amount;
        emit ClaimedInfo(msg.sender, _user,_amount);
    }

    function directReward(address _user, uint256 _amount) external {
        // require(contractisted[msg.sender],"Only those Contract can call this function");
        uint256 value = (_amount * 2) / 100;
        userDirectDetails[_user].push(directDetails({
                value: value,
                time: block.timestamp
            })
        );
        userTotalClaimedAmount[_user] += value;
        userPendingClaimedAmount[_user] += value;       
        emit ServiceReward(msg.sender, _user, _amount);
    }

    function serviceReward(address _user, uint256 _amount) external {
        // require(msg.sender == address(Community), "Community address call this function");
        uint256 value = (_amount * 5) / 100;
        userServiceDetails[_user].push(serviceDetails({
                value: value,
                time: block.timestamp
            })
        );
        userTotalClaimedAmount[_user] += value;
        userPendingClaimedAmount[_user] += value;       
        emit ServiceReward(msg.sender, _user, _amount);
    }

    function extraRewardOnClaim(address _user, uint256 _amount) external {
        // require(msg.sender == address(Community), "Community address call this function");
        uint256 value = (_amount * 2) / 100;
        userExtraReward[_user].push(ExtraReward({
                amount: value,
                time: block.timestamp
            })
        );
        userTotalClaimedAmount[_user] += value;
        userPendingClaimedAmount[_user] += value;    
        emit ExtraRewardOnClaim(msg.sender, _user, _amount);   
    }

    function withdraw(uint256 _day) external nonReentrant {
        require(msg.sender == tx.origin,"External Access Not Allowed");
        address _user = msg.sender;
        uint256 totalReward = updateWithdrawReward(_user);
        require(userPendingClaimedAmount[_user] > 0 || totalReward > 0, "No Reward");
        if(totalReward > 0 || userTotalRebatedAmount[_user] > 0 ) { 
            userTotalWithdrawAmount[_user] += totalReward;
            userTotalWithdrawAmount[_user] += userTotalRebatedAmount[_user];
            totalReward += userTotalRebatedAmount[_user]; 
            userWithdrawDetails[_user].push(withdrawDetails({
                amount: totalReward,
                time: block.timestamp
                })
            );
            userTotalRebatedAmount[_user] = 0;
            require(token.transfer(_user, totalReward),"transfer failed"); 
        } 
        // if(userTotalRebatedAmount[_user] > 0 ){
        //     require(token.transfer(_user, userTotalRebatedAmount[_user]),"transfer failed");
        //     userTotalWithdrawAmount[_user] += userTotalRebatedAmount[_user];
        //     userTotalRebatedAmount[_user] = 0;
        // }
        uint256 cutAmount = 0;
        uint256 half = 0;
        if((_day == 5 || _day == 10 || _day == 15 || _day == 20) && userPendingClaimedAmount[_user] > 0){
            cutAmount = (userPendingClaimedAmount[_user].mul(dayPercentage[_day])).div(100);
            uint256 _rewards = userPendingClaimedAmount[_user].sub(cutAmount);
            half = cutAmount / 2;
            userClaimDetails[_user].push(claimDetails(
            _rewards,
            block.timestamp,
            (_rewards.div(_day)),
            0,
            _day,
            false
            ));
            userPendingClaimedAmount[_user] = 0;
            rebaseDistribute(half);
        }
        emit Withdraw(_user, totalReward, cutAmount, half);
    }

    function updateWithdrawReward(address _user) internal returns(uint256 totalReward) {
        for (uint256 i = 0; i < userClaimDetails[_user].length; i++) {
            claimDetails storage claim = userClaimDetails[_user][i];
            uint256 daysPassed = (block.timestamp.sub(claim.unStakeTimestamp)).div(autoLockedDayInSecond);
            if (daysPassed > 0 && !claim.isWithdraw) {
                uint256 reward;
                daysPassed = daysPassed.sub(claim.getRewardDay);
                if (daysPassed <= (claim.planDay.sub(claim.getRewardDay))) {
                    reward = claim.perDayClaimReward.mul(daysPassed);
                    claim.getRewardDay += daysPassed;
                } else {
                    daysPassed = claim.planDay.sub(claim.getRewardDay);
                    reward = claim.perDayClaimReward.mul(daysPassed);
                    claim.getRewardDay += daysPassed;
                }
                if(claim.getRewardDay == claim.planDay){
                    claim.isWithdraw = true;
                }
                totalReward += reward;
            }
        }
    }

    function getUpdateWithdrawReward(address _user) public view returns(uint256 totalReward) {
        for (uint256 i = 0; i < userClaimDetails[_user].length; i++) {
            claimDetails storage claim = userClaimDetails[_user][i];
            uint256 daysPassed = (block.timestamp.sub(claim.unStakeTimestamp)).div(autoLockedDayInSecond);
            if (daysPassed > 0 && !claim.isWithdraw) {
                uint256 reward;
                daysPassed = daysPassed.sub(claim.getRewardDay);
                if (daysPassed <= (claim.planDay.sub(claim.getRewardDay))) {
                    reward = claim.perDayClaimReward.mul(daysPassed);
                    // claim.getRewardDay += daysPassed;
                } else {
                    daysPassed = claim.planDay.sub(claim.getRewardDay);
                    reward = claim.perDayClaimReward.mul(daysPassed);
                    // claim.getRewardDay += daysPassed;
                }
                // if(claim.getRewardDay == claim.planDay){
                //     claim.isWithdraw = true;
                // }
                totalReward += reward;
            }
        }

        totalReward += userTotalRebatedAmount[_user];
    }

    function rebaseDistribute(uint256 amount) internal {
        require(amount > 0, "Nothing to distribute");

        uint256[4] memory percents = [uint256(40), 30, 20, 10];

        for (uint256 i = 1; i <= 4; i++) {
            uint256 share = (amount * percents[i-1]) / 100;
            address[] memory members = ICommunity(Community).getTitleMembers(i);

            uint256 memberCount = members.length;
            if (memberCount > 0 && share > 0) {
                uint256 perMember = share.div(memberCount);
                for (uint256 j = 0; j < memberCount; j++) {
                    userTotalRebatedAmount[members[j]] += perMember;
                    userRebateDistributions[members[j]].push(
                        Distribution({
                            amount: perMember,
                            time: block.timestamp
                        })
                    );
                }
            }
        }
        emit RebaseDistribute(amount);
    }

    function getCurrentWithdrawReward(address _user) public view returns (uint256 totalReward) {
        for (uint256 i = 0; i < userClaimDetails[_user].length; i++) {
            claimDetails memory claim = userClaimDetails[_user][i];
            uint256 daysPassed = (block.timestamp.sub(claim.unStakeTimestamp)).div(autoLockedDayInSecond);
            if (daysPassed > 0 && !claim.isWithdraw) {
                uint256 reward;
                daysPassed = daysPassed.sub(claim.getRewardDay);
                if (daysPassed <= (claim.planDay.sub(claim.getRewardDay))) {
                    reward = claim.perDayClaimReward.mul(daysPassed);
                } else {
                    daysPassed = claim.planDay.sub(claim.getRewardDay);
                    reward = claim.perDayClaimReward.mul(daysPassed);
                }
                totalReward += reward;
            }
        }
        return totalReward;
    }

    function getUserServiceDetailsLength(address _user) external view returns (uint256) {
        return userServiceDetails[_user].length;
    }

    function getUserDirectDetailsLength(address _user) external view returns (uint256) {
        return userDirectDetails[_user].length;
    }

    function getUserClaimsLength(address _user) external view returns (uint256) {
        return userClaims[_user].length;
    }

    function getUserClaimDetailsLength(address _user) external view returns (uint256) {
        return userClaimDetails[_user].length;
    }

    function getUserWithdrawDetailsLength(address _user) external view returns (uint256) {
        return userWithdrawDetails[_user].length;
    }

    function getUserDistributionsLength(address _user) external view returns (uint256) {
        return userRebateDistributions[_user].length;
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
}