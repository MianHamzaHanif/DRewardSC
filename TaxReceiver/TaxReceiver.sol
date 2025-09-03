// SPDX-License-Identifier: MIT
pragma solidity ^0.7.5;

import "./Initializable.sol";
import "./OwnableUpgradeable.sol";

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

interface ITaxReceiver {
    function onReceivedTax(uint256 tax) external;
}

interface IOHM {
    function burn(uint256 amount) external;
}

interface IDemandStaking {
    function stake(uint256 amount, address recipient) external;
}

contract TaxReceiver is Initializable, OwnableUpgradeable, ITaxReceiver {
    using SafeMath for uint256;
    uint256 public totalTax;
    uint256 public ratioDestory;// decimal:10000
    uint256 public ratioDevelop;// decimal:10000
    uint256 public ratioContribute;
    address public token;
    address public developmentAddress;
    address public contributionAddress;

    address public taxOperator;

    uint256 public version;
    uint256 public claimed;
    uint256 public allocation;
    uint256 public lastAllocateBlock;
    address public demandStaking;
    mapping(address => uint256) public claimableTax;
    

    event TaxReceived(address indexed sender, uint256 tax);
    event TaxAllocated(address indexed recipient, uint256 amount);
    event TaxClaimed(address indexed recipient, uint256 amount);

    // Initializer function to replace constructor
    function initialize(address _token, uint256 _ratioDestory, uint256 _ratioDevelop, uint256 _ratioContribute, address _developmentAddress, address _contributionAddress) public initializer {
        token = _token;
        ratioDestory = _ratioDestory;
        ratioDevelop = _ratioDevelop;
        ratioContribute = _ratioContribute;
        developmentAddress = _developmentAddress;
        contributionAddress = _contributionAddress;
        totalTax = 0;
        __Ownable_init();
    }
    
    function reinitialize(address _demandStaking) public onlyOwner {
        require(version < 2, "Contract already reinitialized to version 2");
        demandStaking = _demandStaking;
        version = 2;
    }

    // Implementing the onReceivedTax function
    function onReceivedTax(uint256 tax) external override {
        IERC20(token).transferFrom(msg.sender, address(this), tax);

        uint256 toDestroy = tax.mul(ratioDestory).div(10000);
        uint256 toDevelop = tax.mul(ratioDevelop).div(10000);
        uint256 toContribution = tax.mul(ratioContribute).div(10000);

        processDestroy(toDestroy);
        processDevelop(toDevelop);
        processContribution(toContribution);
        
        totalTax += tax;
        emit TaxReceived(msg.sender, tax);
    }

    function processDestroy(uint256 part) internal {
        // IERC20(token).transfer(address(0), part);
        IOHM(token).burn(part);
    }

    function processDevelop(uint256 part) internal {
        IERC20(token).transfer(address(developmentAddress), part);
    }

    function processContribution(uint256 part) internal {  
        if(contributionAddress != address(0)){
            IERC20(token).transfer(address(contributionAddress), part);
        }
    }

    function setToken(address _token) external onlyOwner {
        token = _token;
    }

    function setTaxOperator(address _taxOperator) external onlyOwner {
        taxOperator = _taxOperator;
    }

    function setDevelopmentAddress(address _developmentAddress) external {
        require(msg.sender == taxOperator, "TaxReceiver: Only taxOperator can set development address");
        developmentAddress = _developmentAddress;
    }
    
    function setContributionAddress(address _contributionAddress) external {
        require(msg.sender == taxOperator, "TaxReceiver: Only taxOperator can set contribution address");
        contributionAddress = _contributionAddress;
    }

    function allocate(address _recipient, uint256 _amount) public {
        require(msg.sender == taxOperator, "TaxReceiver: Only taxOperator can batch allocate");
        allocation += _amount;
        claimableTax[_recipient] += _amount;
        emit TaxAllocated(_recipient, _amount);
    }
    function claim() external {
        uint256 amount = claimableTax[msg.sender];
        require(amount > 0, "TaxReceiver: No claimable tax");
        claimableTax[msg.sender] = 0;
        claimed += amount;
        IERC20(token).transfer(msg.sender, amount);
        emit TaxClaimed(msg.sender, amount);
    }

    function claimAndStake() external {
        uint256 amount = claimableTax[msg.sender];
        require(amount > 0, "TaxReceiver: No claimable tax");
        claimableTax[msg.sender] = 0;
        claimed += amount;
        IERC20(token).approve(demandStaking, amount);
        IDemandStaking(demandStaking).stake(amount,msg.sender);
        emit TaxClaimed(msg.sender, amount);
    }

    function batchAllocate(address[] memory _recipients, uint256[] memory _amounts) external  {
        require(msg.sender == taxOperator, "TaxReceiver: Only taxOperator can batch allocate");
        require(_recipients.length == _amounts.length, "TaxReceiver: Recipients and amounts length mismatch");
        for (uint256 i = 0; i < _recipients.length; i++) {
            allocate(_recipients[i], _amounts[i]);
        }
    }
    function endAllocate() external {
        require(msg.sender == taxOperator, "TaxReceiver: Only taxOperator can set last allocate block");
        lastAllocateBlock = block.number;
    }

    function getAllocableTax() external view returns (uint256) {
        return IERC20(token).balanceOf(address(this)).add(claimed).sub(allocation);
    }
}