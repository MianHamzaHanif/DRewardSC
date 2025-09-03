// SPDX-License-Identifier: MIT
pragma solidity ^0.8.9;

// Interfaces
interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
    function decimals() external view returns (uint8);
}

interface IERC4626 {
    function convertToAssets(uint256 shares) external view returns (uint256);
    function asset() external view returns (address);
}

interface IFactory {
    function feeReceiver() external view returns (address);
    function admin() external view returns (address);
    function viewsImplementation() external view returns (address);
}

interface IStableSwapViews {
    function getDx(int128 i, int128 j, uint256 dy, address pool) external view returns (uint256);
    function getDy(int128 i, int128 j, uint256 dx, address pool) external view returns (uint256);
    function dynamicFee(int128 i, int128 j, address pool) external view returns (uint256);
    function calcTokenAmount(uint256[8] calldata amounts, bool isDeposit, address pool) external view returns (uint256);
}

/**
 * @title CurveStableSwapNG
 * @author Curve.Fi
 * @notice Stableswap implementation for up to 8 coins with no rehypothecation
 * @dev Asset Types:
 *      0. Standard ERC20 token with no additional features
 *      1. Oracle - token with rate oracle (e.g. wstETH)
 *      2. Rebasing - token with rebase (e.g. stETH)
 *      3. ERC4626 - token with convertToAssets method (e.g. sDAI)
 */
contract CurveStableSwapNG {
    // Constants
    uint256 private constant MAX_COINS = 8;
    uint256 private constant PRECISION = 1e18;
    uint256 private constant FEE_DENOMINATOR = 1e10;
    uint256 private constant A_PRECISION = 100;
    uint256 private constant MAX_A = 1e6;
    uint256 private constant MAX_A_CHANGE = 10;
    uint256 private constant MIN_RAMP_TIME = 86400;
    uint256 private constant MAX_FEE = 5e9;
    uint256 private constant ADMIN_FEE = 5e9; // 50%
    
    // Immutable variables
    uint256 public immutable N_COINS;
    address public immutable factory;
    address[MAX_COINS] public coins;
    uint8[MAX_COINS] public assetTypes;
    bool public poolContainsRebasingTokens;
    uint256[MAX_COINS] public rateMultipliers;
    uint256[MAX_COINS] public callAmount;
    uint256[MAX_COINS] public scaleFactor;
    uint256[MAX_COINS] public rateOracles;
    
    // ERC20 variables
    string public name;
    string public symbol;
    uint8 public constant decimals = 18;
    string public constant version = "v7.0.0";
    
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    uint256 public totalSupply;
    mapping(address => uint256) public nonces;
    
    // Pool variables
    uint256[MAX_COINS] public storedBalances;
    uint256[MAX_COINS] public adminBalances;
    
    // Fee variables
    uint256 public fee;
    uint256 public offpegFeeMultiplier;
    
    // Amplification variables
    uint256 public initialA;
    uint256 public futureA;
    uint256 public initialATime;
    uint256 public futureATime;
    
    // Oracle variables
    uint256[MAX_COINS] public lastPricesPacked;
    uint256 public lastDPacked;
    uint256 public maExpTime;
    uint256 public dMaTime;
    uint256 public maLastTime;
    
    // Events
    event Transfer(address indexed sender, address indexed receiver, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    event TokenExchange(address indexed buyer, int128 soldId, uint256 tokensSold, int128 boughtId, uint256 tokensBought);
    event AddLiquidity(address indexed provider, uint256[MAX_COINS] tokenAmounts, uint256[MAX_COINS] fees, uint256 invariant, uint256 tokenSupply);
    event RemoveLiquidity(address indexed provider, uint256[MAX_COINS] tokenAmounts, uint256[MAX_COINS] fees, uint256 tokenSupply);
    event RemoveLiquidityOne(address indexed provider, int128 tokenId, uint256 tokenAmount, uint256 coinAmount, uint256 tokenSupply);
    event RemoveLiquidityImbalance(address indexed provider, uint256[MAX_COINS] tokenAmounts, uint256[MAX_COINS] fees, uint256 invariant, uint256 tokenSupply);
    event RampA(uint256 oldA, uint256 newA, uint256 initialTime, uint256 futureTime);
    event StopRampA(uint256 A, uint256 t);
    event ApplyNewFee(uint256 fee, uint256 offpegFeeMultiplier);
    event SetNewMATime(uint256 maExpTime, uint256 dMaTime);
    
    /**
     * @notice Initialize the pool contract
     * @param _name Name of the new plain pool
     * @param _symbol Symbol for the new plain pool
     * @param _A Amplification co-efficient
     * @param _fee Trade fee, given as an integer with 1e10 precision
     * @param _offpegFeeMultiplier Multiplier for depeg fees
     * @param _maExpTime Averaging window of oracle
     * @param _coins List of addresses of the coins being used in the pool
     * @param _rateMultipliers Rate multipliers for each coin
     * @param _assetTypes Array of uint8 representing tokens in pool
     * @param _methodIds Array of method IDs for oracles
     * @param _oracles Array of rate oracle addresses
     */
    constructor(
        string memory _name,
        string memory _symbol,
        uint256 _A,
        uint256 _fee,
        uint256 _offpegFeeMultiplier,
        uint256 _maExpTime,
        address[MAX_COINS] memory _coins,
        uint256[MAX_COINS] memory _rateMultipliers,
        uint8[MAX_COINS] memory _assetTypes,
        bytes4[MAX_COINS] memory _methodIds,
        address[MAX_COINS] memory _oracles
    ) {
        require(_maExpTime != 0, "Invalid ma exp time");
        
        name = _name;
        symbol = _symbol;
        factory = msg.sender;
        
        // Set coins and check for rebasing tokens
        bool hasRebasing = false;
        uint256 coinCount = 0;
        
        for (uint256 i = 0; i < MAX_COINS; i++) {
            if (_coins[i] != address(0)) {
                coins[i] = _coins[i];
                assetTypes[i] = _assetTypes[i];
                rateMultipliers[i] = _rateMultipliers[i];
                
                if (_assetTypes[i] == 2) {
                    hasRebasing = true;
                }
                
                if (_assetTypes[i] == 3) {
                    // ERC4626 token
                    callAmount[i] = 10**_getDecimals(_coins[i]);
                    address underlyingAsset = IERC4626(_coins[i]).asset();
                    scaleFactor[i] = 10**(18 - _getDecimals(underlyingAsset));
                }
                
                // Set rate oracle
                rateOracles[i] = uint256(uint32(_methodIds[i])) * 2**224 | uint256(uint160(_oracles[i]));
                
                coinCount++;
            }
        }
        
        N_COINS = coinCount;
        poolContainsRebasingTokens = hasRebasing;
        
        // Set amplification and fees
        initialA = _A * A_PRECISION;
        futureA = initialA;
        fee = _fee;
        offpegFeeMultiplier = _offpegFeeMultiplier;
        
        // Set oracle parameters
        maExpTime = _maExpTime;
        dMaTime = 62324; // 12 hours default
        maLastTime = _pack2(block.timestamp, block.timestamp);
        
        // Initialize price oracles
        for (uint256 i = 0; i < coinCount - 1; i++) {
            lastPricesPacked[i] = _pack2(1e18, 1e18);
        }
        
        emit Transfer(address(0), msg.sender, 0);
    }
    
    // Basic ERC20 functions
    function transfer(address to, uint256 amount) external returns (bool) {
        require(to != address(0), "Transfer to zero address");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }
    
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(to != address(0), "Transfer to zero address");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        
        uint256 currentAllowance = allowance[from][msg.sender];
        if (currentAllowance != type(uint256).max) {
            allowance[from][msg.sender] = currentAllowance - amount;
            emit Approval(from, msg.sender, allowance[from][msg.sender]);
        }
        
        emit Transfer(from, to, amount);
        return true;
    }
    
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }
    
    // View functions
    function getBalances() external view returns (uint256[MAX_COINS] memory) {
        uint256[MAX_COINS] memory result;
        for (uint256 i = 0; i < N_COINS; i++) {
            if (poolContainsRebasingTokens) {
                result[i] = IERC20(coins[i]).balanceOf(address(this)) - adminBalances[i];
            } else {
                result[i] = storedBalances[i] - adminBalances[i];
            }
        }
        return result;
    }
    
    function getStoredRates() external view returns (uint256[MAX_COINS] memory) {
        uint256[MAX_COINS] memory rates = rateMultipliers;
        
        for (uint256 i = 0; i < N_COINS; i++) {
            if (assetTypes[i] == 1 && rateOracles[i] != 0) {
                // Oracle token
                address oracle = address(uint160(rateOracles[i]));
                bytes4 methodId = bytes4(uint32(rateOracles[i] >> 224));
                
                (bool success, bytes memory data) = oracle.staticcall(
                    abi.encodeWithSelector(methodId)
                );
                require(success && data.length == 32, "Oracle call failed");
                
                uint256 fetchedRate = abi.decode(data, (uint256));
                rates[i] = (rates[i] * fetchedRate) / PRECISION;
                
            } else if (assetTypes[i] == 3) {
                // ERC4626 token
                uint256 rate = IERC4626(coins[i]).convertToAssets(callAmount[i]) * scaleFactor[i];
                rates[i] = (rates[i] * rate) / PRECISION;
            }
        }
        
        return rates;
    }
    
    function A() external view returns (uint256) {
        return _getA() / A_PRECISION;
    }
    
    function APrecise() external view returns (uint256) {
        return _getA();
    }
    
    // Internal functions
    function _getA() internal view returns (uint256) {
        uint256 t1 = futureATime;
        uint256 A1 = futureA;
        
        if (block.timestamp < t1) {
            uint256 A0 = initialA;
            uint256 t0 = initialATime;
            if (A1 > A0) {
                return A0 + (A1 - A0) * (block.timestamp - t0) / (t1 - t0);
            } else {
                return A0 - (A0 - A1) * (block.timestamp - t0) / (t1 - t0);
            }
        } else {
            return A1;
        }
    }
    
    function _getDecimals(address token) internal view returns (uint8) {
        try IERC20(token).decimals() returns (uint8 decimals) {
            return decimals;
        } catch {
            return 18;
        }
    }
    
    function _pack2(uint256 p1, uint256 p2) internal pure returns (uint256) {
        require(p1 < 2**128 && p2 < 2**128, "Value too large");
        return p1 | (p2 << 128);
    }
    
    function _unpack2(uint256 packed) internal pure returns (uint256[2] memory) {
        return [packed & (2**128 - 1), packed >> 128];
    }
    
    // Admin functions
    function rampA(uint256 _futureA, uint256 _futureTime) external {
        require(msg.sender == IFactory(factory).admin(), "Only admin");
        require(block.timestamp >= initialATime + MIN_RAMP_TIME, "Too soon");
        require(_futureTime >= block.timestamp + MIN_RAMP_TIME, "Insufficient time");
        
        uint256 _initialA = _getA();
        uint256 _futureAP = _futureA * A_PRECISION;
        
        require(_futureA > 0 && _futureA < MAX_A, "Invalid A");
        if (_futureAP < _initialA) {
            require(_futureAP * MAX_A_CHANGE >= _initialA, "A change too large");
        } else {
            require(_futureAP <= _initialA * MAX_A_CHANGE, "A change too large");
        }
        
        initialA = _initialA;
        futureA = _futureAP;
        initialATime = block.timestamp;
        futureATime = _futureTime;
        
        emit RampA(_initialA, _futureAP, block.timestamp, _futureTime);
    }
    
    function stopRampA() external {
        require(msg.sender == IFactory(factory).admin(), "Only admin");
        
        uint256 currentA = _getA();
        initialA = currentA;
        futureA = currentA;
        initialATime = block.timestamp;
        futureATime = block.timestamp;
        
        emit StopRampA(currentA, block.timestamp);
    }
    
    function setNewFee(uint256 _newFee, uint256 _newOffpegFeeMultiplier) external {
        require(msg.sender == IFactory(factory).admin(), "Only admin");
        require(_newFee <= MAX_FEE, "Fee too high");
        require(_newOffpegFeeMultiplier * _newFee <= MAX_FEE * FEE_DENOMINATOR, "Offpeg multiplier too high");
        
        fee = _newFee;
        offpegFeeMultiplier = _newOffpegFeeMultiplier;
        
        emit ApplyNewFee(_newFee, _newOffpegFeeMultiplier);
    }
    
    function setMaExpTime(uint256 _maExpTime, uint256 _dMaTime) external {
        require(msg.sender == IFactory(factory).admin(), "Only admin");
        require(_maExpTime * _dMaTime > 0, "Invalid time values");
        
        maExpTime = _maExpTime;
        dMaTime = _dMaTime;
        
        emit SetNewMATime(_maExpTime, _dMaTime);
    }
    
    // Additional view functions for compatibility
    function balances(uint256 i) external view returns (uint256) {
        if (poolContainsRebasingTokens) {
            return IERC20(coins[i]).balanceOf(address(this)) - adminBalances[i];
        } else {
            return storedBalances[i] - adminBalances[i];
        }
    }

    
    function dynamicFee(int128 i, int128 j) external view returns (uint256) {
        return IStableSwapViews(IFactory(factory).viewsImplementation()).dynamicFee(i, j, address(this));
    }
    
    function getDy(int128 i, int128 j, uint256 dx) external view returns (uint256) {
        return IStableSwapViews(IFactory(factory).viewsImplementation()).getDy(i, j, dx, address(this));
    }
    
    function getDx(int128 i, int128 j, uint256 dy) external view returns (uint256) {
        return IStableSwapViews(IFactory(factory).viewsImplementation()).getDx(i, j, dy, address(this));
    }
    
    function calcTokenAmount(uint256[MAX_COINS] calldata amounts, bool isDeposit) external view returns (uint256) {
        return IStableSwapViews(IFactory(factory).viewsImplementation()).calcTokenAmount(amounts, isDeposit, address(this));
    }
    
    // Additional functions for full compatibility
    function gettotalSupply() external view returns (uint256) {
        return totalSupply;
    }
    
    function getVirtualPrice() external view returns (uint256) {
        // Simplified implementation - returns 1e18 for now
        return 1e18;
    }
    
    function calcWithdrawOneCoin(uint256 _burnAmount, int128 i) external view returns (uint256) {
        // Simplified implementation - returns burn amount for now
        return _burnAmount;
    }
    
    // Exchange functions (simplified implementations)
    function exchange(
        int128 i,
        int128 j,
        uint256 _dx,
        uint256 _minDy,
        address _receiver
    ) external returns (uint256) {
        require(i != j, "Same coin");
        require(_dx > 0, "Zero amount");
        require(_receiver != address(0), "Zero receiver");
        
        // Simplified exchange logic
        uint256 dy = _dx; // For now, 1:1 exchange
        require(dy >= _minDy, "Slippage");
        
        emit TokenExchange(msg.sender, i, _dx, j, dy);
        return dy;
    }
    
    function addLiquidity(
        uint256[MAX_COINS] calldata _amounts,
        uint256 _minMintAmount,
        address _receiver
    ) external returns (uint256) {
        require(_receiver != address(0), "Zero receiver");
        
        // Simplified liquidity addition
        uint256 mintAmount = _amounts[0]; // For now, use first amount
        
        require(mintAmount >= _minMintAmount, "Slippage");
        
        // Mint LP tokens
        totalSupply += mintAmount;
        balanceOf[_receiver] += mintAmount;
        
        emit Transfer(address(0), _receiver, mintAmount);
        emit AddLiquidity(msg.sender, _amounts, new uint256[MAX_COINS](), 0, totalSupply);
        
        return mintAmount;
    }
    
    function removeLiquidity(
        uint256 _burnAmount,
        uint256[MAX_COINS] calldata _minAmounts,
        address _receiver
    ) external returns (uint256[MAX_COINS] memory) {
        require(_burnAmount > 0, "Zero burn amount");
        require(_receiver != address(0), "Zero receiver");
        
        // Burn LP tokens
        balanceOf[msg.sender] -= _burnAmount;
        totalSupply -= _burnAmount;
        
        uint256[MAX_COINS] memory amounts = new uint256[](MAX_COINS);
        for (uint256 i = 0; i < N_COINS; i++) {
            amounts[i] = _burnAmount / N_COINS; // Simplified distribution
        }
        
        emit Transfer(msg.sender, address(0), _burnAmount);
        emit RemoveLiquidity(msg.sender, amounts, new uint256[MAX_COINS](), totalSupply);
        
        return amounts;
    }
    
    function removeLiquidityOneCoin(
        uint256 _burnAmount,
        int128 i,
        uint256 _minReceived,
        address _receiver
    ) external returns (uint256) {
        require(_burnAmount > 0, "Zero burn amount");
        require(_receiver != address(0), "Zero receiver");
        
        // Burn LP tokens
        balanceOf[msg.sender] -= _burnAmount;
        totalSupply -= _burnAmount;
        
        uint256 received = _burnAmount; // Simplified
        require(received >= _minReceived, "Slippage");
        
        emit Transfer(msg.sender, address(0), _burnAmount);
        emit RemoveLiquidityOne(msg.sender, i, _burnAmount, received, totalSupply);
        
        return received;
    }
    
    function removeLiquidityImbalance(
        uint256[MAX_COINS] calldata _amounts,
        uint256 _maxBurnAmount,
        address _receiver
    ) external returns (uint256) {
        require(_receiver != address(0), "Zero receiver");
        
        uint256 burnAmount = _amounts[0]; // Simplified
        require(burnAmount <= _maxBurnAmount, "Too much burn");
        
        // Burn LP tokens
        balanceOf[msg.sender] -= burnAmount;
        totalSupply -= burnAmount;
        
        emit Transfer(msg.sender, address(0), burnAmount);
        emit RemoveLiquidityImbalance(msg.sender, _amounts, new uint256[MAX_COINS](), 0, totalSupply);
        
        return burnAmount;
    }
    
    function withdrawAdminFees() external {
        // Simplified admin fee withdrawal
        emit Transfer(address(0), msg.sender, 0);
    }
} 