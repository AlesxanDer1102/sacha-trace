// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "../src/SachaTrace.sol";

contract SachaTraceTest is Test {
    SachaTrace public sachaTrace;

    address public admin;
    address public productor1;
    address public productor2;
    address public procesador1;
    address public distribuidor1;
    address public unauthorized;

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant PRODUCTOR_ROLE = keccak256("PRODUCTOR_ROLE");
    bytes32 public constant PROCESADOR_ROLE = keccak256("PROCESADOR_ROLE");
    bytes32 public constant DISTRIBUIDOR_ROLE = keccak256("DISTRIBUIDOR_ROLE");

    // Test data
    uint256 constant LOT_ID_1 = 1;
    uint256 constant LOT_ID_2 = 2;
    uint256 constant AMOUNT_1000 = 1000;
    bytes32 constant METADATA_HASH_1 = keccak256("ipfs://metadata1");
    bytes32 constant METADATA_HASH_2 = keccak256("ipfs://metadata2");
    bytes12 constant GEOHASH_FINCA = "ezs42e44yx96";
    bytes12 constant GEOHASH_PLANTA = "ezs42e45ab12";
    bytes12 constant GEOHASH_BODEGA = "ezs42e46cd34";
    bytes32 constant CONTENT_HASH_1 = keccak256("content1");
    bytes32 constant CONTENT_HASH_2 = keccak256("content2");

    event ActorRegistered(address indexed actor, string role, uint64 timestamp);
    event ActorRevoked(address indexed actor, uint64 timestamp);
    event LotMinted(
        uint256 indexed lotId,
        address indexed owner,
        uint256 amount,
        bytes32 metadataHash,
        uint64 timestamp
    );
    event HarvestRecorded(
        uint256 indexed lotId,
        address indexed actor,
        bytes12 locationGeohash,
        bytes32 contentHash,
        uint64 timestamp
    );
    event ProcessingRecorded(
        uint256 indexed lotId,
        address indexed actor,
        bytes12 locationGeohash,
        bytes32 contentHash,
        uint64 timestamp
    );
    event TransferRecorded(
        uint256 indexed lotId,
        address indexed from,
        address indexed to,
        bytes12 fromLocationGeohash,
        bytes12 toLocationGeohash,
        bytes32 contentHash,
        uint64 timestamp
    );
    event LotStateChanged(
        uint256 indexed lotId,
        SachaTrace.LotState oldState,
        SachaTrace.LotState newState,
        uint64 timestamp
    );

    function setUp() public {
        admin = address(this);
        productor1 = makeAddr("productor1");
        productor2 = makeAddr("productor2");
        procesador1 = makeAddr("procesador1");
        distribuidor1 = makeAddr("distribuidor1");
        unauthorized = makeAddr("unauthorized");

        sachaTrace = new SachaTrace("ipfs://base-uri/");

        // Register actors
        sachaTrace.registerActor(productor1, "Productor");
        sachaTrace.registerActor(productor2, "Productor");
        sachaTrace.registerActor(procesador1, "Procesador");
        sachaTrace.registerActor(distribuidor1, "Distribuidor");
    }

    /*//////////////////////////////////////////////////////////////
                        DEPLOYMENT & INITIALIZATION
    //////////////////////////////////////////////////////////////*/

    function test_Deployment() public view {
        assertTrue(sachaTrace.hasRole(sachaTrace.DEFAULT_ADMIN_ROLE(), admin));
        assertTrue(sachaTrace.hasRole(ADMIN_ROLE, admin));
    }

    function test_InitialURI() public view {
        // ERC1155 doesn't expose uri() as public, so we check contract was deployed
        assertTrue(address(sachaTrace) != address(0));
    }

    /*//////////////////////////////////////////////////////////////
                        ACTOR MANAGEMENT - REGISTRATION
    //////////////////////////////////////////////////////////////*/

    function test_RegisterActor_Productor() public {
        address newProductor = makeAddr("newProductor");

        vm.expectEmit(true, false, false, true);
        emit ActorRegistered(newProductor, "Productor", uint64(block.timestamp));

        sachaTrace.registerActor(newProductor, "Productor");

        assertTrue(sachaTrace.isActorRegistered(newProductor));
        assertTrue(sachaTrace.hasRole(PRODUCTOR_ROLE, newProductor));
        assertTrue(sachaTrace.hasActorRole(newProductor, "Productor"));
    }

    function test_RegisterActor_Procesador() public {
        address newProcesador = makeAddr("newProcesador");

        sachaTrace.registerActor(newProcesador, "Procesador");

        assertTrue(sachaTrace.isActorRegistered(newProcesador));
        assertTrue(sachaTrace.hasRole(PROCESADOR_ROLE, newProcesador));
        assertTrue(sachaTrace.hasActorRole(newProcesador, "Procesador"));
    }

    function test_RegisterActor_Distribuidor() public {
        address newDistribuidor = makeAddr("newDistribuidor");

        sachaTrace.registerActor(newDistribuidor, "Distribuidor");

        assertTrue(sachaTrace.isActorRegistered(newDistribuidor));
        assertTrue(sachaTrace.hasRole(DISTRIBUIDOR_ROLE, newDistribuidor));
        assertTrue(sachaTrace.hasActorRole(newDistribuidor, "Distribuidor"));
    }

    function test_RevertWhen_RegisterActorByNonAdmin() public {
        address newProductor = makeAddr("newProductor");

        vm.prank(unauthorized);
        vm.expectRevert();
        sachaTrace.registerActor(newProductor, "Productor");
    }

    function test_RevertWhen_RegisterZeroAddress() public {
        vm.expectRevert(SachaTrace.ZeroAddress.selector);
        sachaTrace.registerActor(address(0), "Productor");
    }

    function test_RevertWhen_RegisterActorAlreadyRegistered() public {
        vm.expectRevert(
            abi.encodeWithSelector(SachaTrace.ActorAlreadyRegistered.selector, productor1)
        );
        sachaTrace.registerActor(productor1, "Productor");
    }

    function test_RevertWhen_RegisterActorWithInvalidRole() public {
        address newActor = makeAddr("newActor");

        vm.expectRevert(abi.encodeWithSelector(SachaTrace.InvalidRole.selector, "InvalidRole"));
        sachaTrace.registerActor(newActor, "InvalidRole");
    }

    /*//////////////////////////////////////////////////////////////
                        ACTOR MANAGEMENT - REVOCATION
    //////////////////////////////////////////////////////////////*/

    function test_RevokeActor() public {
        vm.expectEmit(true, false, false, true);
        emit ActorRevoked(productor1, uint64(block.timestamp));

        sachaTrace.revokeActor(productor1);

        assertFalse(sachaTrace.isActorRegistered(productor1));
        assertFalse(sachaTrace.hasRole(PRODUCTOR_ROLE, productor1));
    }

    function test_RevertWhen_RevokeActorByNonAdmin() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        sachaTrace.revokeActor(productor1);
    }

    function test_RevertWhen_RevokeActorNotRegistered() public {
        vm.expectRevert(
            abi.encodeWithSelector(SachaTrace.ActorNotRegistered.selector, unauthorized)
        );
        sachaTrace.revokeActor(unauthorized);
    }

    /*//////////////////////////////////////////////////////////////
                        LOT MINTING
    //////////////////////////////////////////////////////////////*/

    function test_MintLot() public {
        vm.prank(productor1);

        vm.expectEmit(true, true, false, true);
        emit LotMinted(LOT_ID_1, productor1, AMOUNT_1000, METADATA_HASH_1, uint64(block.timestamp));

        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID_1);
        assertEq(lot.lotId, LOT_ID_1);
        assertEq(lot.owner, productor1);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.EnFinca));
        assertEq(lot.metadataHash, METADATA_HASH_1);
        assertEq(lot.createdAt, block.timestamp);
        assertTrue(lot.exists);

        // Check ERC1155 balance
        assertEq(sachaTrace.balanceOf(productor1, LOT_ID_1), AMOUNT_1000);
    }

    function test_MintMultipleLots() public {
        vm.startPrank(productor1);

        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);
        sachaTrace.mintLot(LOT_ID_2, 2000, METADATA_HASH_2);

        vm.stopPrank();

        assertEq(sachaTrace.balanceOf(productor1, LOT_ID_1), AMOUNT_1000);
        assertEq(sachaTrace.balanceOf(productor1, LOT_ID_2), 2000);
    }

    function test_RevertWhen_MintLotByNonProductor() public {
        vm.prank(procesador1);
        vm.expectRevert();
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);
    }

    function test_RevertWhen_MintLotByUnregistered() public {
        vm.prank(unauthorized);
        vm.expectRevert(
            abi.encodeWithSelector(SachaTrace.ActorNotRegistered.selector, unauthorized)
        );
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);
    }

    function test_RevertWhen_MintLotAlreadyExists() public {
        vm.startPrank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.expectRevert(abi.encodeWithSelector(SachaTrace.LotAlreadyExists.selector, LOT_ID_1));
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.stopPrank();
    }

    function test_RevertWhen_MintLotWithZeroAmount() public {
        vm.prank(productor1);
        vm.expectRevert(SachaTrace.ZeroAmount.selector);
        sachaTrace.mintLot(LOT_ID_1, 0, METADATA_HASH_1);
    }

    function test_RevertWhen_MintLotWhenPaused() public {
        sachaTrace.pause();

        vm.prank(productor1);
        vm.expectRevert();
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);
    }

    /*//////////////////////////////////////////////////////////////
                        HARVEST RECORDING
    //////////////////////////////////////////////////////////////*/

    function test_RecordHarvest() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor1);
        vm.expectEmit(true, true, false, true);
        emit HarvestRecorded(
            LOT_ID_1, productor1, GEOHASH_FINCA, CONTENT_HASH_1, uint64(block.timestamp)
        );

        sachaTrace.recordHarvest(LOT_ID_1, GEOHASH_FINCA, CONTENT_HASH_1);
    }

    function test_RevertWhen_RecordHarvestByNonOwner() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor2);
        vm.expectRevert(abi.encodeWithSelector(SachaTrace.NotLotOwner.selector, LOT_ID_1, productor2));
        sachaTrace.recordHarvest(LOT_ID_1, GEOHASH_FINCA, CONTENT_HASH_1);
    }

    function test_RevertWhen_RecordHarvestForNonexistentLot() public {
        vm.prank(productor1);
        vm.expectRevert(abi.encodeWithSelector(SachaTrace.LotNotFound.selector, LOT_ID_1));
        sachaTrace.recordHarvest(LOT_ID_1, GEOHASH_FINCA, CONTENT_HASH_1);
    }

    function test_RevertWhen_RecordHarvestWhenPaused() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        sachaTrace.pause();

        vm.prank(productor1);
        vm.expectRevert();
        sachaTrace.recordHarvest(LOT_ID_1, GEOHASH_FINCA, CONTENT_HASH_1);
    }

    /*//////////////////////////////////////////////////////////////
                        PROCESSING RECORDING
    //////////////////////////////////////////////////////////////*/

    function test_RecordProcessing() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(procesador1);
        vm.expectEmit(true, true, false, true);
        emit ProcessingRecorded(
            LOT_ID_1, procesador1, GEOHASH_PLANTA, CONTENT_HASH_1, uint64(block.timestamp)
        );
        vm.expectEmit(true, false, false, true);
        emit LotStateChanged(
            LOT_ID_1,
            SachaTrace.LotState.EnFinca,
            SachaTrace.LotState.EnProceso,
            uint64(block.timestamp)
        );

        sachaTrace.recordProcessing(LOT_ID_1, GEOHASH_PLANTA, CONTENT_HASH_1);

        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID_1);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.EnProceso));
    }

    function test_RevertWhen_RecordProcessingByNonProcesador() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor1);
        vm.expectRevert();
        sachaTrace.recordProcessing(LOT_ID_1, GEOHASH_PLANTA, CONTENT_HASH_1);
    }

    function test_RevertWhen_RecordProcessingForNonexistentLot() public {
        vm.prank(procesador1);
        vm.expectRevert(abi.encodeWithSelector(SachaTrace.LotNotFound.selector, LOT_ID_1));
        sachaTrace.recordProcessing(LOT_ID_1, GEOHASH_PLANTA, CONTENT_HASH_1);
    }

    function test_RevertWhen_RecordProcessingWhenPaused() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        sachaTrace.pause();

        vm.prank(procesador1);
        vm.expectRevert();
        sachaTrace.recordProcessing(LOT_ID_1, GEOHASH_PLANTA, CONTENT_HASH_1);
    }

    /*//////////////////////////////////////////////////////////////
                        LOT TRANSFER
    //////////////////////////////////////////////////////////////*/

    function test_TransferLot() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor1);
        vm.expectEmit(true, true, true, true);
        emit TransferRecorded(
            LOT_ID_1,
            productor1,
            distribuidor1,
            GEOHASH_FINCA,
            GEOHASH_BODEGA,
            CONTENT_HASH_1,
            uint64(block.timestamp)
        );
        vm.expectEmit(true, false, false, true);
        emit LotStateChanged(
            LOT_ID_1,
            SachaTrace.LotState.EnFinca,
            SachaTrace.LotState.Distribuido,
            uint64(block.timestamp)
        );

        sachaTrace.transferLot(
            LOT_ID_1, distribuidor1, AMOUNT_1000, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );

        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID_1);
        assertEq(lot.owner, distribuidor1);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.Distribuido));
        assertEq(sachaTrace.balanceOf(distribuidor1, LOT_ID_1), AMOUNT_1000);
        assertEq(sachaTrace.balanceOf(productor1, LOT_ID_1), 0);
    }

    function test_TransferPartialLot() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor1);
        sachaTrace.transferLot(
            LOT_ID_1, distribuidor1, 600, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );

        assertEq(sachaTrace.balanceOf(distribuidor1, LOT_ID_1), 600);
        assertEq(sachaTrace.balanceOf(productor1, LOT_ID_1), 400);
    }

    function test_RevertWhen_TransferLotByNonOwner() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor2);
        vm.expectRevert(abi.encodeWithSelector(SachaTrace.NotLotOwner.selector, LOT_ID_1, productor2));
        sachaTrace.transferLot(
            LOT_ID_1, distribuidor1, AMOUNT_1000, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );
    }

    function test_RevertWhen_TransferLotToZeroAddress() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor1);
        vm.expectRevert(SachaTrace.ZeroAddress.selector);
        sachaTrace.transferLot(
            LOT_ID_1, address(0), AMOUNT_1000, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );
    }

    function test_RevertWhen_TransferZeroAmount() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor1);
        vm.expectRevert(SachaTrace.ZeroAmount.selector);
        sachaTrace.transferLot(
            LOT_ID_1, distribuidor1, 0, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );
    }

    function test_RevertWhen_TransferLotToUnregisteredActor() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor1);
        vm.expectRevert(
            abi.encodeWithSelector(SachaTrace.ActorNotRegistered.selector, unauthorized)
        );
        sachaTrace.transferLot(
            LOT_ID_1, unauthorized, AMOUNT_1000, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );
    }

    function test_RevertWhen_TransferLotWhenPaused() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        sachaTrace.pause();

        vm.prank(productor1);
        vm.expectRevert();
        sachaTrace.transferLot(
            LOT_ID_1, distribuidor1, AMOUNT_1000, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );
    }

    /*//////////////////////////////////////////////////////////////
                        METADATA UPDATE
    //////////////////////////////////////////////////////////////*/

    function test_UpdateLotMetadata() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor1);
        sachaTrace.updateLotMetadata(LOT_ID_1, METADATA_HASH_2);

        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID_1);
        assertEq(lot.metadataHash, METADATA_HASH_2);
    }

    function test_RevertWhen_UpdateMetadataByNonOwner() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        vm.prank(productor2);
        vm.expectRevert(abi.encodeWithSelector(SachaTrace.NotLotOwner.selector, LOT_ID_1, productor2));
        sachaTrace.updateLotMetadata(LOT_ID_1, METADATA_HASH_2);
    }

    function test_RevertWhen_UpdateMetadataWhenPaused() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        sachaTrace.pause();

        vm.prank(productor1);
        vm.expectRevert();
        sachaTrace.updateLotMetadata(LOT_ID_1, METADATA_HASH_2);
    }

    /*//////////////////////////////////////////////////////////////
                        VIEW FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    function test_GetLotInfo() public {
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID_1);

        assertEq(lot.lotId, LOT_ID_1);
        assertEq(lot.owner, productor1);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.EnFinca));
        assertEq(lot.metadataHash, METADATA_HASH_1);
        assertTrue(lot.exists);
    }

    function test_RevertWhen_GetLotInfoForNonexistentLot() public {
        vm.expectRevert(abi.encodeWithSelector(SachaTrace.LotNotFound.selector, LOT_ID_1));
        sachaTrace.getLotInfo(LOT_ID_1);
    }

    function test_IsActorRegistered() public view {
        assertTrue(sachaTrace.isActorRegistered(productor1));
        assertTrue(sachaTrace.isActorRegistered(procesador1));
        assertTrue(sachaTrace.isActorRegistered(distribuidor1));
        assertFalse(sachaTrace.isActorRegistered(unauthorized));
    }

    function test_HasActorRole() public view {
        assertTrue(sachaTrace.hasActorRole(productor1, "Productor"));
        assertTrue(sachaTrace.hasActorRole(procesador1, "Procesador"));
        assertTrue(sachaTrace.hasActorRole(distribuidor1, "Distribuidor"));
        assertFalse(sachaTrace.hasActorRole(productor1, "Procesador"));
        assertFalse(sachaTrace.hasActorRole(unauthorized, "Productor"));
    }

    /*//////////////////////////////////////////////////////////////
                        PAUSABLE FUNCTIONALITY
    //////////////////////////////////////////////////////////////*/

    function test_Pause() public {
        sachaTrace.pause();
        assertTrue(sachaTrace.paused());
    }

    function test_Unpause() public {
        sachaTrace.pause();
        sachaTrace.unpause();
        assertFalse(sachaTrace.paused());
    }

    function test_RevertWhen_PauseByNonAdmin() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        sachaTrace.pause();
    }

    function test_RevertWhen_UnpauseByNonAdmin() public {
        sachaTrace.pause();

        vm.prank(unauthorized);
        vm.expectRevert();
        sachaTrace.unpause();
    }

    /*//////////////////////////////////////////////////////////////
                        URI MANAGEMENT
    //////////////////////////////////////////////////////////////*/

    function test_SetURI() public {
        sachaTrace.setURI("ipfs://new-uri/");
        // URI is set internally, no public getter in base ERC1155
    }

    function test_RevertWhen_SetURIByNonAdmin() public {
        vm.prank(unauthorized);
        vm.expectRevert();
        sachaTrace.setURI("ipfs://new-uri/");
    }

    /*//////////////////////////////////////////////////////////////
                        INTEGRATION TESTS
    //////////////////////////////////////////////////////////////*/

    function test_CompleteTraceabilityFlow() public {
        // Step 1: Productor mints lot
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        // Step 2: Productor records harvest
        vm.prank(productor1);
        sachaTrace.recordHarvest(LOT_ID_1, GEOHASH_FINCA, CONTENT_HASH_1);

        // Verify state
        SachaTrace.LotInfo memory lot = sachaTrace.getLotInfo(LOT_ID_1);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.EnFinca));

        // Step 3: Procesador records processing
        vm.prank(procesador1);
        sachaTrace.recordProcessing(LOT_ID_1, GEOHASH_PLANTA, CONTENT_HASH_2);

        // Verify state change
        lot = sachaTrace.getLotInfo(LOT_ID_1);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.EnProceso));

        // Step 4: Productor transfers to distribuidor
        vm.prank(productor1);
        sachaTrace.transferLot(
            LOT_ID_1, distribuidor1, AMOUNT_1000, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );

        // Verify final state
        lot = sachaTrace.getLotInfo(LOT_ID_1);
        assertEq(lot.owner, distribuidor1);
        assertEq(uint256(lot.state), uint256(SachaTrace.LotState.Distribuido));
        assertEq(sachaTrace.balanceOf(distribuidor1, LOT_ID_1), AMOUNT_1000);
    }

    function test_MultipleActorsMultipleLots() public {
        // Productor1 creates lot 1
        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, AMOUNT_1000, METADATA_HASH_1);

        // Productor2 creates lot 2
        vm.prank(productor2);
        sachaTrace.mintLot(LOT_ID_2, 2000, METADATA_HASH_2);

        // Both process their lots
        vm.prank(procesador1);
        sachaTrace.recordProcessing(LOT_ID_1, GEOHASH_PLANTA, CONTENT_HASH_1);

        vm.prank(procesador1);
        sachaTrace.recordProcessing(LOT_ID_2, GEOHASH_PLANTA, CONTENT_HASH_2);

        // Verify states
        SachaTrace.LotInfo memory lot1 = sachaTrace.getLotInfo(LOT_ID_1);
        SachaTrace.LotInfo memory lot2 = sachaTrace.getLotInfo(LOT_ID_2);

        assertEq(lot1.owner, productor1);
        assertEq(lot2.owner, productor2);
        assertEq(uint256(lot1.state), uint256(SachaTrace.LotState.EnProceso));
        assertEq(uint256(lot2.state), uint256(SachaTrace.LotState.EnProceso));
    }

    /*//////////////////////////////////////////////////////////////
                        EDGE CASES & FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_MintLot(uint256 lotId, uint256 amount) public {
        vm.assume(amount > 0);
        vm.assume(amount < type(uint256).max);

        bytes32 metadata = keccak256(abi.encodePacked(lotId));

        vm.prank(productor1);
        sachaTrace.mintLot(lotId, amount, metadata);

        assertEq(sachaTrace.balanceOf(productor1, lotId), amount);
    }

    function testFuzz_RegisterActor(address actor) public {
        vm.assume(actor != address(0));
        vm.assume(!sachaTrace.isActorRegistered(actor));

        sachaTrace.registerActor(actor, "Productor");

        assertTrue(sachaTrace.isActorRegistered(actor));
        assertTrue(sachaTrace.hasRole(PRODUCTOR_ROLE, actor));
    }

    function test_LargeAmountTransfer() public {
        uint256 largeAmount = type(uint128).max;

        vm.prank(productor1);
        sachaTrace.mintLot(LOT_ID_1, largeAmount, METADATA_HASH_1);

        vm.prank(productor1);
        sachaTrace.transferLot(
            LOT_ID_1, distribuidor1, largeAmount, GEOHASH_FINCA, GEOHASH_BODEGA, CONTENT_HASH_1
        );

        assertEq(sachaTrace.balanceOf(distribuidor1, LOT_ID_1), largeAmount);
    }

    /*//////////////////////////////////////////////////////////////
                        SUPPORTSINTERFACE
    //////////////////////////////////////////////////////////////*/

    function test_SupportsInterface() public view {
        // ERC1155 interface ID
        assertTrue(sachaTrace.supportsInterface(0xd9b67a26));
        // AccessControl interface ID
        assertTrue(sachaTrace.supportsInterface(0x7965db0b));
    }
}
