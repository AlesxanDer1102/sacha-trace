# 🌱 SachaTrace - Sistema de Trazabilidad Agropecuaria en Blockchain

**SachaTrace** es un sistema de trazabilidad para productos agropecuarios basado en contratos inteligentes que utiliza un flujo simplificado de 3 actores principales.

## 🏗️ Arquitectura de Contratos

### 1. `ActorsRegistry.sol` - Registro de Participantes
- Gestiona identidades de productores, procesadores y retailers
- Control de acceso basado en 3 roles principales:
  - `ROLE_PRODUCER` - Productores
  - `ROLE_PROCESSOR` - Procesadores
  - `ROLE_RETAILER` - Retailers/Distribuidores
- Activación/desactivación de participantes

### 2. `SachaTrace1155.sol` - Contrato Principal de Trazabilidad
- Lotes de productos como tokens ERC-1155
- Sistema de Farm ID basado en wallets de productores (elimina necesidad de FarmNFT)
- Registro de etapas con datos IoT y metadatos
- Linaje de productos (split y procesamiento)
- Estados en tiempo real del producto

## 🔄 Flujo de Trazabilidad

### Etapa 1: 🌾 Producción
- **Actor**: `PRODUCER`
- **Funciones**: `createHarvest()`, `mintLot()`, `setState()`
- **Datos**: Temperatura, humedad, condiciones de cultivo

### Etapa 2: 🏭 Procesamiento
- **Actor**: `PROCESSOR`
- **Funciones**: `stageAnchor()`, `processToChild()`, `declareRoute()`
- **Datos**: Tipo de proceso, condiciones de procesamiento, transformaciones

### Etapa 3: 🏪 Entrega
- **Actor**: `RETAILER`
- **Funciones**: `markDelivered()`
- **Datos**: Ubicación final, fecha de recepción, recibo de entrega

## 📋 Especificaciones Técnicas

### Roles y Permisos
```solidity
ROLE_PRODUCER  = keccak256("PRODUCER")   // Crear harvests y lotes
ROLE_PROCESSOR = keccak256("PROCESSOR")  // Procesar y gestionar rutas
ROLE_RETAILER  = keccak256("RETAILER")   // Marcar como entregado
```

### Estados del Lote
```solidity
enum LotState {
    EnFinca,      // En la finca del productor
    EnProceso,    // Siendo procesado
    EnTransito,   // En camino al destino
    EnAduana,     // En aduana (opcional)
    EnBodega,     // En bodega del retailer
    Entregado,    // Entregado al destino final
    Cerrado       // Proceso completado
}
```

### Etapas de Trazabilidad
```solidity
enum Stage {
    Produccion,      // Datos de campo
    ProcesoEmpaque,  // Procesamiento y empaque
    Transporte,      // Datos de ruta (obsoleto)
    Llegada          // Entrega final
}
```

### Sistema de Farm ID
- Cada wallet de productor obtiene un `farmId` único automáticamente
- `getOrCreateFarmId(address producer)` - Asigna ID si no existe
- `isValidFarmId(uint256 farmId)` - Valida existencia del farm
- Elimina dependencia de NFTs externos

## 🛠️ Comandos de Desarrollo

### Build
```shell
forge build
```

### Test
```shell
forge test
```

### Deploy
```shell
forge script script/Deploy.s.sol --broadcast
```