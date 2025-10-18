// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract SachaTrace is ERC1155, AccessControl, Pausable, ReentrancyGuard {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant PRODUCTOR_ROLE = keccak256("PRODUCTOR_ROLE");
    bytes32 public constant PROCESADOR_ROLE = keccak256("PROCESADOR_ROLE");
    bytes32 public constant DISTRIBUIDOR_ROLE = keccak256("DISTRIBUIDOR_ROLE");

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

    mapping(uint256 => LotInfo) public lots;
    mapping(address => bool) public registeredActors;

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

    constructor(string memory uri) ERC1155(uri) {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ADMIN_ROLE, msg.sender);
    }

    modifier onlyRegistered() {
        if (!registeredActors[msg.sender] && !hasRole(ADMIN_ROLE, msg.sender)) {
            revert ActorNotRegistered(msg.sender);
        }
        _;
    }

    modifier onlyLotOwner(uint256 lotId) {
        if (!lots[lotId].exists) revert LotNotFound(lotId);
        if (lots[lotId].owner != msg.sender) revert NotLotOwner(lotId, msg.sender);
        _;
    }

    function registerActor(address actor, string calldata role)
        external
        onlyRole(ADMIN_ROLE)
    {
        if (actor == address(0)) revert ZeroAddress();
        if (registeredActors[actor]) revert ActorAlreadyRegistered(actor);

        bytes32 roleHash;
        if (keccak256(bytes(role)) == keccak256(bytes("Productor"))) {
            roleHash = PRODUCTOR_ROLE;
        } else if (keccak256(bytes(role)) == keccak256(bytes("Procesador"))) {
            roleHash = PROCESADOR_ROLE;
        } else if (keccak256(bytes(role)) == keccak256(bytes("Distribuidor"))) {
            roleHash = DISTRIBUIDOR_ROLE;
        } else {
            revert InvalidRole(role);
        }

        _grantRole(roleHash, actor);
        registeredActors[actor] = true;

        emit ActorRegistered(actor, role, uint64(block.timestamp));
    }

    function revokeActor(address actor)
        external
        onlyRole(ADMIN_ROLE)
    {
        if (!registeredActors[actor]) revert ActorNotRegistered(actor);

        _revokeRole(PRODUCTOR_ROLE, actor);
        _revokeRole(PROCESADOR_ROLE, actor);
        _revokeRole(DISTRIBUIDOR_ROLE, actor);

        registeredActors[actor] = false;

        emit ActorRevoked(actor, uint64(block.timestamp));
    }

    function mintLot(
        uint256 lotId,
        uint256 amount,
        bytes32 metadataHash
    )
        external
        onlyRegistered
        onlyRole(PRODUCTOR_ROLE)
        whenNotPaused
        nonReentrant
    {
        if (lots[lotId].exists) revert LotAlreadyExists(lotId);
        if (amount == 0) revert ZeroAmount();

        lots[lotId] = LotInfo({
            lotId: lotId,
            owner: msg.sender,
            state: LotState.EnFinca,
            metadataHash: metadataHash,
            createdAt: uint64(block.timestamp),
            exists: true
        });

        _mint(msg.sender, lotId, amount, "");

        emit LotMinted(
            lotId,
            msg.sender,
            amount,
            metadataHash,
            uint64(block.timestamp)
        );
    }

    function recordHarvest(
        uint256 lotId,
        bytes12 locationGeohash,
        bytes32 contentHash
    )
        external
        onlyRegistered
        onlyLotOwner(lotId)
        whenNotPaused
    {
        emit HarvestRecorded(
            lotId,
            msg.sender,
            locationGeohash,
            contentHash,
            uint64(block.timestamp)
        );
    }

    function recordProcessing(
        uint256 lotId,
        bytes12 locationGeohash,
        bytes32 contentHash
    )
        external
        onlyRegistered
        onlyRole(PROCESADOR_ROLE)
        whenNotPaused
    {
        if (!lots[lotId].exists) revert LotNotFound(lotId);

        LotState oldState = lots[lotId].state;
        lots[lotId].state = LotState.EnProceso;

        emit ProcessingRecorded(
            lotId,
            msg.sender,
            locationGeohash,
            contentHash,
            uint64(block.timestamp)
        );

        emit LotStateChanged(
            lotId,
            oldState,
            LotState.EnProceso,
            uint64(block.timestamp)
        );
    }

    function transferLot(
        uint256 lotId,
        address to,
        uint256 amount,
        bytes12 fromLocationGeohash,
        bytes12 toLocationGeohash,
        bytes32 contentHash
    )
        external
        onlyRegistered
        onlyLotOwner(lotId)
        whenNotPaused
        nonReentrant
    {
        if (to == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroAmount();
        if (!registeredActors[to]) revert ActorNotRegistered(to);

        LotState oldState = lots[lotId].state;
        lots[lotId].owner = to;
        lots[lotId].state = LotState.Distribuido;

        safeTransferFrom(msg.sender, to, lotId, amount, "");

        emit TransferRecorded(
            lotId,
            msg.sender,
            to,
            fromLocationGeohash,
            toLocationGeohash,
            contentHash,
            uint64(block.timestamp)
        );

        emit LotStateChanged(
            lotId,
            oldState,
            LotState.Distribuido,
            uint64(block.timestamp)
        );
    }

    function updateLotMetadata(
        uint256 lotId,
        bytes32 newMetadataHash
    )
        external
        onlyLotOwner(lotId)
        whenNotPaused
    {
        lots[lotId].metadataHash = newMetadataHash;
    }

    function getLotInfo(uint256 lotId)
        external
        view
        returns (LotInfo memory)
    {
        if (!lots[lotId].exists) revert LotNotFound(lotId);
        return lots[lotId];
    }

    function isActorRegistered(address actor)
        external
        view
        returns (bool)
    {
        return registeredActors[actor];
    }

    function hasActorRole(address actor, string calldata role)
        external
        view
        returns (bool)
    {
        bytes32 roleHash;
        if (keccak256(bytes(role)) == keccak256(bytes("Productor"))) {
            roleHash = PRODUCTOR_ROLE;
        } else if (keccak256(bytes(role)) == keccak256(bytes("Procesador"))) {
            roleHash = PROCESADOR_ROLE;
        } else if (keccak256(bytes(role)) == keccak256(bytes("Distribuidor"))) {
            roleHash = DISTRIBUIDOR_ROLE;
        } else {
            return false;
        }
        return hasRole(roleHash, actor);
    }

    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }

    function setURI(string memory newuri) external onlyRole(ADMIN_ROLE) {
        _setURI(newuri);
    }

    function supportsInterface(bytes4 interfaceId)
        public
        view
        override(ERC1155, AccessControl)
        returns (bool)
    {
        return super.supportsInterface(interfaceId);
    }
}
