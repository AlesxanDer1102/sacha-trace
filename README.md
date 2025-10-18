# 🌱 SachaTrace - Sistema de Trazabilidad Agropecuaria en Blockchain

**SachaTrace** es un sistema de trazabilidad para productos agropecuarios basado en contratos inteligentes que utiliza un flujo simplificado de 3 actores principales.

## 🏗️ Arquitectura del Contrato

### `SachaTrace.sol` - Contrato Unificado de Trazabilidad

El contrato **SachaTrace** integra todas las funcionalidades en un solo contrato inteligente:

- **ERC-1155**: Gestión de lotes como tokens fungibles/semi-fungibles
- **Registro de Actores**: Sistema integrado de registro y gestión de participantes
- **Control de Acceso**: AccessControl de OpenZeppelin con 3 roles principales
- **Trazabilidad**: Registro inmutable de eventos de cosecha, procesamiento y transferencia
- **Seguridad**: Pausable y ReentrancyGuard para protección adicional

#### Características Principales:
- Lotes de productos como tokens ERC-1155
- Registro integrado de actores con roles específicos
- Trazabilidad completa con geolocalización (geohash)
- Metadata hash para almacenamiento off-chain
- Estados del lote en tiempo real
- Eventos completos para auditoría

## 🔄 Flujo de Trazabilidad

### Etapa 1: 🌾 Producción
- **Actor**: `PRODUCTOR_ROLE`
- **Funciones**:
  - `mintLot()` - Crea un nuevo lote con metadata hash
  - `recordHarvest()` - Registra evento de cosecha con geolocalización
  - `updateLotMetadata()` - Actualiza metadata del lote
- **Datos**: Geohash de ubicación, contentHash con datos IoT (temperatura, humedad, condiciones)
- **Estado Inicial**: `EnFinca`

### Etapa 2: 🏭 Procesamiento
- **Actor**: `PROCESADOR_ROLE`
- **Funciones**:
  - `recordProcessing()` - Registra evento de procesamiento
- **Datos**: Geohash del procesador, contentHash con tipo de proceso y condiciones
- **Transición de Estado**: `EnFinca` → `EnProceso`

### Etapa 3: 🚚 Distribución
- **Actor**: `DISTRIBUIDOR_ROLE` (o cualquier actor registrado con ownership del lote)
- **Funciones**:
  - `transferLot()` - Transfiere lote con registro de ubicaciones
- **Datos**: Geohash origen/destino, contentHash con detalles de transferencia
- **Transición de Estado**: `EnProceso` → `Distribuido`

## 📋 Especificaciones Técnicas

### Roles y Permisos
```solidity
ADMIN_ROLE        = keccak256("ADMIN_ROLE")        // Administrador del sistema
PRODUCTOR_ROLE    = keccak256("PRODUCTOR_ROLE")    // Crear y gestionar lotes
PROCESADOR_ROLE   = keccak256("PROCESADOR_ROLE")   // Procesar lotes
DISTRIBUIDOR_ROLE = keccak256("DISTRIBUIDOR_ROLE") // Distribuir productos
```

### Estados del Lote
```solidity
enum LotState {
    EnFinca,      // En la finca del productor
    EnProceso,    // Siendo procesado
    Distribuido   // Distribuido/Entregado
}
```

### Estructura del Lote
```solidity
struct LotInfo {
    uint256 lotId;           // ID único del lote (token ID)
    address owner;           // Propietario actual del lote
    LotState state;          // Estado actual del lote
    bytes32 metadataHash;    // Hash de metadata (IPFS/Arweave)
    uint64 createdAt;        // Timestamp de creación
    bool exists;             // Flag de existencia
}
```

### Geolocalización
- Uso de **geohash** (bytes12) para ubicaciones precisas y compactas
- Almacenamiento eficiente on-chain
- Soporta precisión hasta ~3.7m con 12 caracteres

### Content Hash
- **bytes32** para hash de contenido off-chain
- Almacena referencias a datos IoT, imágenes, documentos
- Compatible con IPFS CIDv0/CIDv1, Arweave, etc.

## 📝 Funciones Principales

### Gestión de Actores (Admin)
```solidity
registerActor(address actor, string role)  // Registra nuevo actor
revokeActor(address actor)                 // Revoca acceso de actor
```

### Gestión de Lotes (Productor)
```solidity
mintLot(uint256 lotId, uint256 amount, bytes32 metadataHash)  // Crea nuevo lote
recordHarvest(uint256 lotId, bytes12 locationGeohash, bytes32 contentHash)  // Registra cosecha
updateLotMetadata(uint256 lotId, bytes32 newMetadataHash)  // Actualiza metadata
```

### Procesamiento (Procesador)
```solidity
recordProcessing(uint256 lotId, bytes12 locationGeohash, bytes32 contentHash)  // Registra procesamiento
```

### Transferencia (Owner del Lote)
```solidity
transferLot(
    uint256 lotId,
    address to,
    uint256 amount,
    bytes12 fromLocationGeohash,
    bytes12 toLocationGeohash,
    bytes32 contentHash
)  // Transfiere lote con trazabilidad
```

### Consultas (View)
```solidity
getLotInfo(uint256 lotId)                    // Obtiene información del lote
isActorRegistered(address actor)             // Verifica si actor está registrado
hasActorRole(address actor, string role)     // Verifica rol de actor
```

## 📡 Eventos

```solidity
// Gestión de actores
event ActorRegistered(address indexed actor, string role, uint64 timestamp)
event ActorRevoked(address indexed actor, uint64 timestamp)

// Gestión de lotes
event LotMinted(uint256 indexed lotId, address indexed owner, uint256 amount, bytes32 metadataHash, uint64 timestamp)
event LotStateChanged(uint256 indexed lotId, LotState oldState, LotState newState, uint64 timestamp)

// Trazabilidad
event HarvestRecorded(uint256 indexed lotId, address indexed actor, bytes12 locationGeohash, bytes32 contentHash, uint64 timestamp)
event ProcessingRecorded(uint256 indexed lotId, address indexed actor, bytes12 locationGeohash, bytes32 contentHash, uint64 timestamp)
event TransferRecorded(uint256 indexed lotId, address indexed from, address indexed to, bytes12 fromLocationGeohash, bytes12 toLocationGeohash, bytes32 contentHash, uint64 timestamp)
```

## 🛠️ Comandos de Desarrollo

### Build
```shell
forge build
```

### Test
```shell
# Ejecutar todos los tests
forge test

# Ejecutar tests con verbosidad
forge test -vv

# Ejecutar tests con reporte de gas
forge test --gas-report

# Ejecutar coverage
forge coverage
```

### Coverage
El proyecto cuenta con **74 tests** que verifican fiabilidad y seguridad:

```
╭------------------------+--------+--------+---------╮
| Test Suite             | Passed | Failed | Skipped |
+====================================================+
| SachaTraceTest         | 53     | 0      | 0       |
| SachaTraceSecurityTest | 21     | 0      | 0       |
╰------------------------+--------+--------+---------╯

File: src/SachaTrace.sol
- Lines:      98.73% (78/79)
- Statements: 98.86% (87/88)
- Branches:   88.00% (22/25)
- Functions:  100.00% (17/17)
```

**Tests incluidos:**
- ✅ Deployment e inicialización
- ✅ Gestión de actores (registro/revocación)
- ✅ Creación y gestión de lotes
- ✅ Trazabilidad (harvest, processing, transfer)
- ✅ Control de acceso y permisos
- ✅ Seguridad (reentrancy, pausable, DOS)
- ✅ Casos edge y validaciones
- ✅ Fuzz testing (512 runs totales)

#### 🔒 Vectores de Ataque Verificados
- ✅ Reentrancy attacks (ReentrancyGuard)
- ✅ Access control bypass
- ✅ Ownership manipulation
- ✅ State manipulation
- ✅ Integer overflow/underflow
- ✅ DOS attacks (100 lotes, 50 actores)
- ✅ Front-running protection
- ✅ Zero address/amount validation

#### ⚡ Costos de Gas
| Función | Min | Avg | Max |
|---------|-----|-----|-----|
| `mintLot` | 27.5k | 149k | 152k |
| `transferLot` | 31k | 59k | 110k |
| `recordProcessing` | 28k | 38k | 43k |
| `recordHarvest` | 28k | 32k | 34k |

**Nivel de Confianza**: ⭐⭐⭐⭐⭐ (5/5) - Listo para testnet

Ver [TEST_REPORT.md](./TEST_REPORT.md) para el reporte completo de tests y seguridad.

### Deploy
```shell
forge script script/Deploy.s.sol --broadcast
```

## 💡 Ejemplo de Uso

### 1. Despliegue y Configuración Inicial
```solidity
// Desplegar contrato
SachaTrace sachaTrace = new SachaTrace("ipfs://metadata-base-uri/");

// Registrar actores
sachaTrace.registerActor(productorAddress, "Productor");
sachaTrace.registerActor(procesadorAddress, "Procesador");
sachaTrace.registerActor(distribuidorAddress, "Distribuidor");
```

### 2. Flujo Completo de Trazabilidad

#### Paso 1: Productor crea lote y registra cosecha
```solidity
// Crear lote de café (1000 kg)
uint256 lotId = 1;
bytes32 metadataHash = keccak256("ipfs://Qm.../lote-cafe-001.json");
sachaTrace.mintLot(lotId, 1000, metadataHash);

// Registrar cosecha
bytes12 fincaGeohash = "ezs42e44yx96";  // Coordenadas de la finca
bytes32 harvestData = keccak256("ipfs://Qm.../harvest-data.json");
sachaTrace.recordHarvest(lotId, fincaGeohash, harvestData);
```

#### Paso 2: Procesador recibe y procesa
```solidity
// Registrar procesamiento
bytes12 plantaGeohash = "ezs42e45ab12";
bytes32 processData = keccak256("ipfs://Qm.../process-data.json");
sachaTrace.recordProcessing(lotId, plantaGeohash, processData);
```

#### Paso 3: Transferir a distribuidor
```solidity
// Transferir lote
bytes12 origenGeohash = "ezs42e45ab12";
bytes12 destinoGeohash = "ezs42e46cd34";
bytes32 transferData = keccak256("ipfs://Qm.../transfer-data.json");

sachaTrace.transferLot(
    lotId,
    distribuidorAddress,
    1000,
    origenGeohash,
    destinoGeohash,
    transferData
);
```

#### Paso 4: Consultar información del lote
```solidity
// Obtener información completa
LotInfo memory info = sachaTrace.getLotInfo(lotId);
// info.state == LotState.Distribuido
// info.owner == distribuidorAddress

// Verificar roles
bool isProcessor = sachaTrace.hasActorRole(procesadorAddress, "Procesador");
```

## 🔐 Seguridad

- **AccessControl**: Control granular de permisos por rol
- **ReentrancyGuard**: Protección contra ataques de reentrada
- **Pausable**: Capacidad de pausar en caso de emergencia
- **Custom Errors**: Gas-efficient error handling
- **Ownership Verification**: Validación de propiedad en transferencias

## 📄 Licencia

MIT