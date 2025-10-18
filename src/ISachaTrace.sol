// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface ISachaTrace {
    enum LotState {
        EnFinca,
        EnProceso,
        Distribuido
    }

    struct LotInfo {
        uint256 lotId;
        address owner;
        LotState state;
        bytes32 metadataHash;
        uint64 createdAt;
        bool exists;
    }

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
        LotState oldState,
        LotState newState,
        uint64 timestamp
    );

    error LotAlreadyExists(uint256 lotId);
    error LotNotFound(uint256 lotId);
    error NotLotOwner(uint256 lotId, address caller);
    error ActorNotRegistered(address actor);
    error ActorAlreadyRegistered(address actor);
    error InvalidRole(string role);
    error InvalidStateTransition(LotState from, LotState to);
    error ZeroAddress();
    error ZeroAmount();

    function registerActor(address actor, string calldata role) external;
    function revokeActor(address actor) external;

    function mintLot(
        uint256 lotId,
        uint256 amount,
        bytes32 metadataHash
    ) external;

    function recordHarvest(
        uint256 lotId,
        bytes12 locationGeohash,
        bytes32 contentHash
    ) external;

    function recordProcessing(
        uint256 lotId,
        bytes12 locationGeohash,
        bytes32 contentHash
    ) external;

    function transferLot(
        uint256 lotId,
        address to,
        uint256 amount,
        bytes12 fromLocationGeohash,
        bytes12 toLocationGeohash,
        bytes32 contentHash
    ) external;

    function updateLotMetadata(
        uint256 lotId,
        bytes32 newMetadataHash
    ) external;

    function getLotInfo(uint256 lotId) external view returns (LotInfo memory);
    function isActorRegistered(address actor) external view returns (bool);
    function hasActorRole(address actor, string calldata role) external view returns (bool);
}
