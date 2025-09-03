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

    // Public mappings accessors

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

contract rebate is Ownable, ReentrancyGuard {
    using SafeMath for uint256;
    IERC20 public token;  

    address public community;

    constructor(address _token, address _community) {
        token = IERC20(_token);
        community = _community;
    }

    function distribute(uint256 amount) external {
        require(amount > 0, "Nothing to distribute");
        uint256[4] memory percents = [uint256(40), 30, 20, 10];
        for (uint256 i = 1; i <= 4; i++) {
            uint256 share = (amount * percents[i-1]) / 100;
            address[] memory members = ICommunity(community).getTitleMembers(i);  // 🔹 Get from Community
            uint256 memberCount = members.length;
            if (memberCount > 0 && share > 0) {
                uint256 perMember = share / memberCount;
                for (uint256 j = 0; j < memberCount; j++) {
                    token.transfer(members[j], perMember);
                }
            }
        }
    }
  
}