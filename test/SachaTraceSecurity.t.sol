// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/SachaTrace.sol";

/**
 * @title SachaTraceSecurity
 * @notice Advanced security tests for SachaTrace contract
 * @dev Tests for reentrancy, front-running, and other security vulnerabilities
 */
contract SachaTraceSecurityTest is Test {
    SachaTrace public sachaTrace;

    address public admin;
    address public productor;
    address public procesador;
    address public attacker;

    uint256 constant LOT_ID = 1;
    uint256 constant AMOUNT = 1000;
    bytes32 constant METADATA_HASH = keccak256("metadata");
    bytes12 constant GEOHASH_1 = "ezs42e44yx96";
    bytes12 constant GEOHASH_2 = "ezs42e45ab12";
    bytes32 constant CONTENT_HASH = keccak256("content");

    function setUp() public {
        admin = address(this);
        productor = makeAddr("productor");
        procesador = makeAddr("procesador");
        attacker = makeAddr("attacker");

        sachaTrace = new SachaTrace("ipfs://base-uri/");
        sachaTrace.registerActor(productor, "Productor");
        sachaTrace.registerActor(procesador, "Procesador");
    }

    /*//////////////////////////////////////////////////////////////
                        REENTRANCY ATTACK TESTS
    //////////////////////////////////////////////////////////////*/

    function test_ReentrancyProtection_TransferLot() public {
        // Setup: create lot
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        ReentrancyAttacker attackContract = new ReentrancyAttacker(sachaTrace);
        sachaTrace.registerActor(address(attackContract), "Distribuidor");

        // Try reentrancy attack during transfer
        vm.prank(productor);
        // The transfer will succeed but reentrancy will be blocked
        sachaTrace.transferLot(LOT_ID, address(attackContract), AMOUNT, GEOHASH_1, GEOHASH_2, CONTENT_HASH);

        // Verify only one transfer occurred
        assertEq(sachaTrace.balanceOf(address(attackContract), LOT_ID), AMOUNT);
        assertEq(sachaTrace.balanceOf(productor, LOT_ID), 0);
    }

    /*//////////////////////////////////////////////////////////////
                        ACCESS CONTROL BYPASS TESTS
    //////////////////////////////////////////////////////////////*/

    function test_CannotBypassAccessControl_DirectRoleGrant() public {
        bytes32 productorRole = keccak256("PRODUCTOR_ROLE");

        vm.prank(attacker);
        vm.expectRevert();
        sachaTrace.grantRole(productorRole, attacker);
    }

    function test_CannotBypassAccessControl_SelfGrant() public {
        bytes32 productorRole = keccak256("PRODUCTOR_ROLE");

        vm.prank(productor);
        vm.expectRevert();
        sachaTrace.grantRole(productorRole, productor);
    }

    function test_RoleAdminIsolation() public {
        bytes32 productorRole = keccak256("PRODUCTOR_ROLE");

        // Productor should not be able to grant roles
        vm.prank(productor);
        vm.expectRevert();
        sachaTrace.grantRole(productorRole, attacker);

        // Only admin should be able to register actors
        vm.prank(productor);
        vm.expectRevert();
        sachaTrace.registerActor(attacker, "Productor");
    }

    /*//////////////////////////////////////////////////////////////
                        LOT OWNERSHIP SECURITY
    //////////////////////////////////////////////////////////////*/

    function test_CannotStealLotOwnership() public {
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        // Attacker tries to claim ownership
        vm.prank(attacker);
        vm.expectRevert();
        sachaTrace.updateLotMetadata(LOT_ID, keccak256("malicious"));
    }

    function test_CannotForgeTransfer() public {
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        sachaTrace.registerActor(attacker, "Distribuidor");

        // Attacker tries to transfer someone else's lot
        vm.prank(attacker);
        vm.expectRevert();
        sachaTrace.transferLot(LOT_ID, attacker, AMOUNT, GEOHASH_1, GEOHASH_2, CONTENT_HASH);
    }

    function test_OwnershipPersistenceAfterStateChange() public {
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        // Process the lot
        vm.prank(procesador);
        sachaTrace.recordProcessing(LOT_ID, GEOHASH_1, CONTENT_HASH);

        // Verify original owner is still the owner
        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID);
        assertEq(lot.owner, productor);

        // Only owner can still update metadata
        vm.prank(productor);
        sachaTrace.updateLotMetadata(LOT_ID, keccak256("new-metadata"));
    }

    /*//////////////////////////////////////////////////////////////
                        STATE MANIPULATION TESTS
    //////////////////////////////////////////////////////////////*/

    function test_CannotManipulateStateDirectly() public {
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        // Attacker tries to force state change through recording harvest
        // (should not change state)
        vm.prank(productor);
        sachaTrace.recordHarvest(LOT_ID, GEOHASH_1, CONTENT_HASH);

        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.EnFinca));
    }

    function test_StateTransitionIntegrity() public {
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        // State should be EnFinca
        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.EnFinca));

        // Process should move to EnProceso
        vm.prank(procesador);
        sachaTrace.recordProcessing(LOT_ID, GEOHASH_1, CONTENT_HASH);

        lot = sachaTrace.getLotInfo(LOT_ID);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.EnProceso));

        // Transfer should move to Distribuido
        sachaTrace.registerActor(makeAddr("distribuidor"), "Distribuidor");
        vm.prank(productor);
        sachaTrace.transferLot(LOT_ID, makeAddr("distribuidor"), AMOUNT, GEOHASH_1, GEOHASH_2, CONTENT_HASH);

        lot = sachaTrace.getLotInfo(LOT_ID);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.Distribuido));
    }

    /*//////////////////////////////////////////////////////////////
                        FRONT-RUNNING PROTECTION
    //////////////////////////////////////////////////////////////*/

    function test_NoFrontRunningVulnerability_Registration() public {
        address targetActor = makeAddr("targetActor");

        // Simulate attacker seeing pending registration transaction
        // and trying to register first with different role
        vm.prank(admin);
        sachaTrace.registerActor(targetActor, "Productor");

        // Second registration should fail
        vm.expectRevert();
        sachaTrace.registerActor(targetActor, "Procesador");
    }

    /*//////////////////////////////////////////////////////////////
                        INTEGER OVERFLOW/UNDERFLOW TESTS
    //////////////////////////////////////////////////////////////*/

    function test_NoOverflow_LargeAmountMint() public {
        uint256 maxAmount = type(uint256).max;

        vm.prank(productor);
        // This should not overflow
        sachaTrace.mintLot(LOT_ID, maxAmount, METADATA_HASH);

        assertEq(sachaTrace.balanceOf(productor, LOT_ID), maxAmount);
    }

    function test_NoUnderflow_TransferExactBalance() public {
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        sachaTrace.registerActor(makeAddr("distribuidor"), "Distribuidor");

        vm.prank(productor);
        sachaTrace.transferLot(LOT_ID, makeAddr("distribuidor"), AMOUNT, GEOHASH_1, GEOHASH_2, CONTENT_HASH);

        // Balance should be exactly 0, not underflow
        assertEq(sachaTrace.balanceOf(productor, LOT_ID), 0);
    }

    /*//////////////////////////////////////////////////////////////
                        TIMESTAMP MANIPULATION
    //////////////////////////////////////////////////////////////*/

    function test_TimestampAccuracy() public {
        uint256 beforeTimestamp = block.timestamp;

        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID);

        assertEq(lot.createdAt, beforeTimestamp);
        assertTrue(lot.createdAt >= beforeTimestamp);
    }

    function test_TimestampMonotonicity() public {
        vm.prank(productor);
        sachaTrace.mintLot(1, AMOUNT, METADATA_HASH);

        // Advance time
        vm.warp(block.timestamp + 100);

        vm.prank(productor);
        sachaTrace.mintLot(2, AMOUNT, keccak256("metadata2"));

        SachaTrace.LotInfo memory lot1 = sachaTrace.getLotInfo(1);
        SachaTrace.LotInfo memory lot2 = sachaTrace.getLotInfo(2);

        assertTrue(lot2.createdAt > lot1.createdAt);
    }

    /*//////////////////////////////////////////////////////////////
                        DOS ATTACK RESISTANCE
    //////////////////////////////////////////////////////////////*/

    function test_ResistantToDOS_MassiveLotCreation() public {
        // Create many lots - should not cause DOS
        for (uint256 i = 1; i <= 100; i++) {
            vm.prank(productor);
            sachaTrace.mintLot(i, AMOUNT, bytes32(i));
        }

        // Contract should still function normally
        vm.prank(productor);
        sachaTrace.recordHarvest(50, GEOHASH_1, CONTENT_HASH);
    }

    function test_ResistantToDOS_MassiveActorRegistration() public {
        // Register many actors - should not cause DOS
        for (uint256 i = 0; i < 50; i++) {
            address newActor = makeAddr(string(abi.encodePacked("actor", vm.toString(i))));
            sachaTrace.registerActor(newActor, "Productor");
        }

        // Contract should still function normally
        assertTrue(sachaTrace.isActorRegistered(makeAddr("actor0")));
    }

    /*//////////////////////////////////////////////////////////////
                        PAUSABLE SECURITY
    //////////////////////////////////////////////////////////////*/

    function test_EmergencyPauseBlocksAllOperations() public {
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        // Admin pauses contract
        sachaTrace.pause();

        // All operations should be blocked
        vm.prank(productor);
        vm.expectRevert();
        sachaTrace.mintLot(2, AMOUNT, METADATA_HASH);

        vm.prank(productor);
        vm.expectRevert();
        sachaTrace.recordHarvest(LOT_ID, GEOHASH_1, CONTENT_HASH);

        vm.prank(procesador);
        vm.expectRevert();
        sachaTrace.recordProcessing(LOT_ID, GEOHASH_1, CONTENT_HASH);

        sachaTrace.registerActor(makeAddr("dist"), "Distribuidor");
        vm.prank(productor);
        vm.expectRevert();
        sachaTrace.transferLot(LOT_ID, makeAddr("dist"), AMOUNT, GEOHASH_1, GEOHASH_2, CONTENT_HASH);
    }

    function test_UnpauseRestoresOperations() public {
        sachaTrace.pause();
        sachaTrace.unpause();

        // Operations should work again
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        assertTrue(sachaTrace.getLotInfo(LOT_ID).exists);
    }

    /*//////////////////////////////////////////////////////////////
                        ROLE REVOCATION SECURITY
    //////////////////////////////////////////////////////////////*/

    function test_RevokedActorCannotOperate() public {
        vm.prank(productor);
        sachaTrace.mintLot(LOT_ID, AMOUNT, METADATA_HASH);

        // Revoke productor
        sachaTrace.revokeActor(productor);

        // Productor should not be able to perform any operations
        vm.prank(productor);
        vm.expectRevert();
        sachaTrace.mintLot(2, AMOUNT, METADATA_HASH);

        vm.prank(productor);
        vm.expectRevert();
        sachaTrace.recordHarvest(LOT_ID, GEOHASH_1, CONTENT_HASH);
    }

    function test_RevokedActorLosesAllRoles() public {
        // Register actor with multiple roles by registering twice (if possible)
        // In current implementation, one actor can only have one role
        assertTrue(sachaTrace.hasRole(keccak256("PRODUCTOR_ROLE"), productor));

        sachaTrace.revokeActor(productor);

        assertFalse(sachaTrace.hasRole(keccak256("PRODUCTOR_ROLE"), productor));
        assertFalse(sachaTrace.hasRole(keccak256("PROCESADOR_ROLE"), productor));
        assertFalse(sachaTrace.hasRole(keccak256("DISTRIBUIDOR_ROLE"), productor));
    }

    /*//////////////////////////////////////////////////////////////
                        GAS GRIEFING TESTS
    //////////////////////////////////////////////////////////////*/

    function test_GasEfficiency_BatchOperations() public {
        uint256 gasBefore = gasleft();

        for (uint256 i = 1; i <= 10; i++) {
            vm.prank(productor);
            sachaTrace.mintLot(i, AMOUNT, bytes32(i));
        }

        uint256 gasUsed = gasBefore - gasleft();

        // Gas should scale linearly, not exponentially
        assertTrue(gasUsed < 2_000_000);
    }
}

/**
 * @title ReentrancyAttacker
 * @notice Mock contract to test reentrancy protection
 */
contract ReentrancyAttacker {
    SachaTrace public target;
    uint256 public attackCount;

    constructor(SachaTrace _target) {
        target = _target;
    }

    function attackMint(uint256 lotId, uint256 amount, bytes32 metadata) external {
        target.mintLot(lotId, amount, metadata);
    }

    function onERC1155Received(
        address,
        address,
        uint256,
        uint256,
        bytes calldata
    ) external returns (bytes4) {
        // Try to reenter
        if (attackCount < 2) {
            attackCount++;
            // This should fail due to ReentrancyGuard
            try target.mintLot(999, 100, keccak256("attack")) {
                // Should never reach here
                revert("Reentrancy succeeded - VULNERABILITY!");
            } catch {
                // Expected to fail
            }
        }
        return this.onERC1155Received.selector;
    }

    function onERC1155BatchReceived(
        address,
        address,
        uint256[] calldata,
        uint256[] calldata,
        bytes calldata
    ) external pure returns (bytes4) {
        return this.onERC1155BatchReceived.selector;
    }

    function supportsInterface(bytes4) external pure returns (bool) {
        return true;
    }
}
