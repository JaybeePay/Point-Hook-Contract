// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {BaseHook} from "v4-periphery/src/utils/BaseHook.sol";
import {ERC1155} from "solmate/src/tokens/ERC1155.sol";

import {Currency} from "v4-core/types/Currency.sol";
import {PoolKey} from "v4-core/types/PoolKey.sol";
import {PoolId} from "v4-core/types/PoolId.sol";
import {BalanceDelta} from "v4-core/types/BalanceDelta.sol";
import {SwapParams, ModifyLiquidityParams} from "v4-core/types/PoolOperation.sol";

import {IPoolManager} from "v4-core/interfaces/IPoolManager.sol";

import {Hooks} from "v4-core/libraries/Hooks.sol";

contract PointsHook is BaseHook, ERC1155 {
    constructor(IPoolManager _manager) BaseHook(_manager) {}

    // Set up hook permissions to return `true`
    // for the two hook functions we are using
    function getHookPermissions() public pure override returns (Hooks.Permissions memory) {
        return Hooks.Permissions({
            beforeInitialize: false,
            afterInitialize: false,
            beforeAddLiquidity: false,
            beforeRemoveLiquidity: false,
            afterAddLiquidity: false,
            afterRemoveLiquidity: false,
            beforeSwap: false,
            afterSwap: true,
            beforeDonate: false,
            afterDonate: false,
            beforeSwapReturnDelta: false,
            afterSwapReturnDelta: false,
            afterAddLiquidityReturnDelta: false,
            afterRemoveLiquidityReturnDelta: false
        });
    }

    // Implement the ERC1155 `uri` function
    function uri(uint256) public view virtual override returns (string memory) {
        return "https://api.example.com/token/{id}";
    }

    // Stub implementation of `afterSwap`
    function _afterSwap(
        address,
        PoolKey calldata key,
        SwapParams calldata swapParams,
        BalanceDelta delta,
        bytes calldata hookData
    ) internal override returns (bytes4, int128) {
        //only consider when token) is ETH
        if (!key.currency0.isAddressZero()) return (this.afterSwap.selector, 0);

        //only mint when buying TOKEN WITH ETH
        if (!swapParams.zeroForOne) return (this.afterSwap.selector, 0);

        //assign points based on amount of ETH spent
        uint256 points = uint256(int256(-delta.amount0())) / 5;

        _assignPoints(key.toId(), hookData, points);
        return (this.afterSwap.selector, 0);
    }

    function _assignPoints(PoolId poolId, bytes calldata hookData, uint256 points) internal {
        if (hookData.length == 0) return;
        // Decode the `hookData` to get the recipient address
        address recipient = abi.decode(hookData, (address));

        if (recipient == address(0)) return;

        // Mint points to the recipient
        uint256 poolIdUint = uint256(PoolId.unwrap(poolId));
        _mint(recipient, uint256(poolIdUint), points, "");
    }
}
