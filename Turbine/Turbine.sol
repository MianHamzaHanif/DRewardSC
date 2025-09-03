// SPDX-License-Identifier: MIT
pragma solidity >=0.6.0 <0.8.0;
pragma abicoder v2;

import "./console.sol";
import "./OwnableUpgradeable.sol";
import "./PausableUpgradeable.sol";
import "./AccessControlUpgradeable.sol";
import "./IERC20Upgradeable.sol";
import "./IERC20Upgradeable.sol";
import "./SafeERC20Upgradeable.sol";
import "./AddressLib.sol";
import "./ICommunity.sol";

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
interface ISwapV2Pair1 {
    function balanceOf(address owner) external view returns (uint);

    function approve(address spender, uint value) external returns (bool);

    function transfer(address to, uint value) external returns (bool);

    function transferFrom(
        address from,
        address to,
        uint value
    ) external returns (bool);

    function token0() external view returns (address);

    function token1() external view returns (address);

    function getReserves()
        external
        view
        returns (uint112 reserve0, uint112 reserve1, uint32 blockTimestampLast);

    function totalSupply() external view returns (uint256);
}
interface ISwapV2Router {
    function factory() external pure returns (address);

    function addLiquidity(
        address tokenA,
        address tokenB,
        uint amountADesired,
        uint amountBDesired,
        uint amountAMin,
        uint amountBMin,
        address to,
        uint deadline
    ) external returns (uint amountA, uint amountB, uint liquidity);

    function swapExactTokensForTokens(
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external returns (uint[] memory amounts);

    function getAmountsOut(
        uint amountIn,
        address[] calldata path
    ) external view returns (uint[] memory amounts);

    function getAmountsIn(
        uint amountOut,
        address[] calldata path
    ) external view returns (uint[] memory amounts);

    function swapExactTokensForTokensSupportingFeeOnTransferTokens(
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline
    ) external;
}
interface ISwapV2Factory {
    function factory() external pure returns (address);

    function getPair(
        address tokenA,
        address tokenB
    ) external view returns (address pair);
}
interface IRewardPool {
    function participate(address user, uint256 qualifiedPaid) external;
}
interface ITaxReceiver {
    function onReceivedTax(uint256 tax) external;
}
interface IDemandStaking {
    function stake(uint256 amount, address recipient) external;
}

contract Turbine is OwnableUpgradeable, PausableUpgradeable {
    using SafeERC20Upgradeable for IERC20Upgradeable;

    event TurbineReceived(
        address indexed _recipient,
        uint indexed _amount,
        address indexed _sender
    );
    event TurbineSilenced(
        address indexed _recipient,
        uint indexed _silenceAmount,
        uint indexed _usdtAmount
    );
    event TurbineRedeemed(address indexed _recipient, uint indexed _amount);

    using SafeMath for uint256;

    using AddressLib for address;

    mapping(address => uint) public turbineBal; // turbine balance
    mapping(address => bool) public isPermitted; // address can receive turbine
    mapping(address => claimData[]) claimInfo; // silence claim info

    address public usdt;
    address public token;
    ISwapV2Router public router;
    ISwapV2Factory public factory;

    uint public vestingTerm;
    address public rewardPool;
    address public taxReceiver;
    address public community;
    address public demandStaking;
    address public phoneDaoRewardDistributor;

    struct claimData {
        uint id; // id
        uint silenceBalance; // silence balance
        uint rewardBalance; // reward balance
        // uint vesting; // in blocks
        uint lastBlock; // silence block
    }

    function initialize(
        address _usdt,
        address _token,
        ISwapV2Router _router,
        uint _vestingTerm,
        address _rewardPool,
        address _taxReceiver,
        address _community
    ) external initializer {
        __Ownable_init();
        __Pausable_init();
        usdt = _usdt;
        token = _token;
        router = _router;
        factory = ISwapV2Factory(_router.factory());
        vestingTerm = _vestingTerm; // 57600
        rewardPool = _rewardPool;
        taxReceiver = _taxReceiver;
        community = _community;
    }

    function getClaimInfo(
        address _receiver
    ) public view returns (claimData[] memory) {
        return claimInfo[_receiver];
    }

    function getTurbineBal(address _receiver) public view returns (uint256) {
        return turbineBal[_receiver];
    }

    function silence(
        address _recipient,
        uint _usdtAmount,
        uint deadline
    ) public {
        // require(
        //   _turbineAmount <= turbineBal[_recipient],
        //   "Insufficient turbine balance."
        // );
        console.log("[debug]silence", _recipient, _usdtAmount, deadline);
        require(_recipient == msg.sender, "Only owner allowed.");

        console.log("[debug]turbineBal[_recipient]", turbineBal[_recipient]);

        uint256 _maxUsdtAmount = getSilenceUSDTAmount(turbineBal[_recipient]);
        require(_usdtAmount <= _maxUsdtAmount, " No enough turbine balance");

        _silence(_recipient, _usdtAmount, deadline);
    }

    function getTax(address recipient, uint amount) public view returns (uint) {
        uint credit = ICommunity(community).getCredit(recipient);
        require(credit >= 0, "Invalid credit");

        uint taxCredit = credit > 150 ? 150 : credit;
        return ((150 - taxCredit) * amount) / 1000;
    }
    
    function _silence(
        address _recipient,
        uint _usdtAmount,
        uint deadline
    ) internal {
        // uint usdtAmount = getSilenceUSDTAmount(_tokenAmount);
        console.log("[debug]silence", _usdtAmount);

        IERC20Upgradeable(usdt).safeTransferFrom(
            _recipient,
            address(this),
            _usdtAmount
        );
        console.log("[debug]transfer usdt to turbine success");

        IERC20Upgradeable(usdt).approve(address(router), _usdtAmount);
        console.log("[debug]approve usdt to router success");
        address[] memory path = new address[](2);
        (path[0], path[1]) = (usdt, token);
        console.log("[debug]path", path[0], path[1]);
        uint beforeTokenBal = IERC20Upgradeable(token).balanceOf(address(this));
        // uint beforeUSDTBal = IERC20Upgradeable(usdt).balanceOf(address(this));
        console.log("[debug]beforeTokenBal", beforeTokenBal);

        router.swapExactTokensForTokensSupportingFeeOnTransferTokens(
            _usdtAmount,
            0,
            path,
            address(this),
            deadline
        );
        console.log(
            "[debug]swapExactTokensForTokensSupportingFeeOnTransferTokens success"
        );

        uint afterTokenBal = IERC20Upgradeable(token).balanceOf(address(this));
        uint bought = afterTokenBal.sub(beforeTokenBal);
        console.log("[debug]bought", bought);

        IRewardPool(rewardPool).participate(_recipient, bought);
        console.log("[debug]participate success");

        uint silenceAmount = bought > turbineBal[_recipient]
            ? turbineBal[_recipient]
            : bought;
        // require(
        //   afterTokenBal.sub(beforeTokenBal) >= _tokenAmount,
        //   "The amount of tokens received is less than the amount of tokens sent."
        // );
        // uint mintTax =

        // uint mintTax = getTax(_recipient,silenceAmount);
        // console.log("[debug]mintTax", mintTax);
        // if(minTax>0){
        //     IERC20Upgradeable(token).transfer(taxReceiver, mintTax);
        //     ITaxReceiver(taxReceiver).onReceivedTax(mintTax);
        //     console.log("[debug]onReceivedTax success");
        // }

        // silenceAmount = silenceAmount.sub(mintTax);

        turbineBal[_recipient] = turbineBal[_recipient].sub(silenceAmount);
        claimInfo[_recipient].push(
            claimData({
                id: claimInfo[_recipient].length,
                silenceBalance: bought,
                rewardBalance: 0,
                lastBlock: block.number
            })
        );
        IERC20Upgradeable(token).transfer(_recipient, silenceAmount);

        emit TurbineSilenced(_recipient, silenceAmount, _usdtAmount);
    }

    function redeemSilence(address _recipient, uint _id) public {
        require(_recipient == msg.sender, "Only owner allowed.");
        console.log("[debug]redeemSilence", _recipient, _id);
        console.log(
            "[debug]claimInfo[_recipient].length",
            claimInfo[_recipient].length
        );

        console.log(
            "[debug]this balance",
            IERC20Upgradeable(token).balanceOf(address(this))
        );

        if (claimInfo[_recipient].length > 0) {
            claimData memory info = claimInfo[_recipient][_id];
            require(info.silenceBalance > 0, "No silence balance.");
            bool isVested = percentVestedFor(_recipient, _id);
            // require(info.silenceBalance > 0, "No silence balance.");
            require(isVested, "Silent time not reached.");
            if (isVested) {
                uint transferAmount = info.silenceBalance;
                console.log("[debug]transferAmount", transferAmount);

                uint tax = getTax(_recipient, transferAmount);
                console.log("[debug]tax:", tax);
                if (tax > 0) {
                    IERC20Upgradeable(token).approve(taxReceiver, tax);
                    ITaxReceiver(taxReceiver).onReceivedTax(tax);
                    transferAmount = transferAmount.sub(tax);
                }
                if (transferAmount > 0) {
                    console.log("[debug]transferAmount:", transferAmount);
                    IERC20Upgradeable(token).transfer(
                        _recipient,
                        transferAmount
                    );
                }
                delete claimInfo[_recipient][_id];
                emit TurbineRedeemed(_recipient, transferAmount);
            }
        }
    }

    function redeemAndStakeSilence(address _recipient, uint _id) public {
        require(_recipient == msg.sender, "Only owner allowed.");
        console.log("[debug]redeemAndStakeSilence", _recipient, _id);
        console.log(
            "[debug]claimInfo[_recipient].length",
            claimInfo[_recipient].length
        );

        console.log(
            "[debug]this balance",
            IERC20Upgradeable(token).balanceOf(address(this))
        );

        if (claimInfo[_recipient].length > 0) {
            claimData memory info = claimInfo[_recipient][_id];
            require(info.silenceBalance > 0, "No silence balance.");
            bool isVested = percentVestedFor(_recipient, _id);
            // require(info.silenceBalance > 0, "No silence balance.");
            require(isVested, "Silent time not reached.");
            if (isVested) {
                uint transferAmount = info.silenceBalance;
                console.log("[debug]transferAmount", transferAmount);

                uint tax = getTax(_recipient, transferAmount);
                console.log("[debug]tax:", tax);
                if (tax > 0) {
                    IERC20Upgradeable(token).approve(taxReceiver, tax);
                    ITaxReceiver(taxReceiver).onReceivedTax(tax);
                    transferAmount = transferAmount.sub(tax);
                }
                if (transferAmount > 0) {
                    console.log("[debug]transferAmount:", transferAmount);
                    // IERC20Upgradeable(token).transfer(_recipient, transferAmount);
                    IERC20Upgradeable(token).approve(
                        demandStaking,
                        transferAmount
                    );
                    IDemandStaking(demandStaking).stake(
                        transferAmount,
                        _recipient
                    );
                }
                delete claimInfo[_recipient][_id];
                emit TurbineRedeemed(_recipient, transferAmount);
            }
        }
    }

    function percentVestedFor(
        address _recipient,
        uint _id
    ) public view returns (bool isVested_) {
        claimData memory info = claimInfo[_recipient][_id];
        uint blocksSinceLast = block.number.sub(info.lastBlock);
        isVested_ = blocksSinceLast >= vestingTerm;
    }

    function getSilenceUSDTAmount(
        uint _tokenAmount
    ) public view returns (uint usdtAmount) {
        address[] memory path = new address[](2);
        path[0] = usdt;
        path[1] = token;
        console.log("[debug]path", path[0], path[1]);
        console.log("[debug]_tokenAmount", _tokenAmount);
        uint[] memory amounts = router.getAmountsIn(_tokenAmount, path);
        console.log("[debug]amounts", amounts[0]);

        usdtAmount = amounts[0];
    }

    function receiveTurbine(
        address _recipient,
        uint _turbineAmount
    ) external returns (bool) {
        IERC20Upgradeable(token).safeTransferFrom(
            msg.sender,
            address(this),
            _turbineAmount
        );
        turbineBal[_recipient] += _turbineAmount;
        emit TurbineReceived(_recipient, _turbineAmount, msg.sender);
        return true;
    }

    function setTaxReceiver(address _taxReceiver) public onlyOwner {
        taxReceiver = _taxReceiver;
    }

    function setDemandStaking(address _demandStaking) public onlyOwner {
        demandStaking = _demandStaking;
    }

    function setVestingTerm(uint _term) public onlyOwner {
        vestingTerm = _term;
    }

    function setPhoneDaoRewardDistributor(
        address _phoneDaoRewardDistributor
    ) public onlyOwner {
        phoneDaoRewardDistributor = _phoneDaoRewardDistributor;
    }

    function receivePhoneReward() external returns (bool) {
        if (phoneDaoRewardDistributor != address(0)) {
            uint amount = turbineBal[phoneDaoRewardDistributor];
            IERC20Upgradeable(token).transfer(address(phoneDaoRewardDistributor), amount);
            turbineBal[phoneDaoRewardDistributor] = 0;
        }
        return true;
    }


}