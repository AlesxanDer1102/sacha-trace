# Estructuras de Base de Datos - Trazabilidad Blockchain

## Modificaciones a Tablas Existentes

### EMPRESAS
```sql
CREATE TABLE empresas (
    id_empresa SERIAL PRIMARY KEY,
    ruc VARCHAR(11) UNIQUE NOT NULL,
    nombre_empresa VARCHAR(200) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    telefono VARCHAR(20),
    password_hash VARCHAR(255) NOT NULL,
    estado VARCHAR(20) DEFAULT 'activa',
    sensores_disponibles INTEGER DEFAULT 0,
    fecha_registro TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    smart_account_address VARCHAR(42) UNIQUE,
    signer_address VARCHAR(42),
    blockchain_role VARCHAR(20),
    blockchain_active BOOLEAN DEFAULT false
);

CREATE INDEX idx_empresas_ruc ON empresas(ruc);
CREATE INDEX idx_empresas_email ON empresas(email);
CREATE INDEX idx_empresas_estado ON empresas(estado);
CREATE INDEX idx_empresas_smart_account ON empresas(smart_account_address);
CREATE INDEX idx_empresas_signer ON empresas(signer_address);
```

### TRABAJADORES
```sql
CREATE TABLE trabajadores (
    id_trabajador SERIAL PRIMARY KEY,
    id_empresa INTEGER NOT NULL REFERENCES empresas(id_empresa) ON DELETE CASCADE,
    dni VARCHAR(8) UNIQUE NOT NULL,
    email VARCHAR(100) UNIQUE,
    nombre_completo VARCHAR(200) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    rol VARCHAR(20) DEFAULT 'worker',
    activo BOOLEAN DEFAULT TRUE,
    fecha_creacion TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    smart_account_address VARCHAR(42) UNIQUE,
    signer_address VARCHAR(42)
);

CREATE INDEX idx_trabajadores_dni ON trabajadores(dni);
CREATE INDEX idx_trabajadores_email ON trabajadores(email);
CREATE INDEX idx_trabajadores_rol ON trabajadores(rol);
CREATE INDEX idx_trabajadores_activo ON trabajadores(activo);
CREATE INDEX idx_trabajadores_smart_account ON trabajadores(smart_account_address);
CREATE INDEX idx_trabajadores_signer ON trabajadores(signer_address);
```

## Nuevas Tablas

### FARMS
```sql
CREATE TABLE farms (
    id BIGSERIAL PRIMARY KEY,
    id_empresa INTEGER NOT NULL REFERENCES empresas(id_empresa) ON DELETE CASCADE,

    farm_name VARCHAR(200) NOT NULL,
    farm_code VARCHAR(50) UNIQUE,

    location_address TEXT,
    location_geohash VARCHAR(12),
    latitude DECIMAL(10, 8),
    longitude DECIMAL(11, 8),

    area_hectares DECIMAL(10, 2),
    altitude_meters INTEGER,

    description TEXT,
    active BOOLEAN DEFAULT true,

    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_farms_empresa ON farms(id_empresa);
CREATE INDEX idx_farms_code ON farms(farm_code);
CREATE INDEX idx_farms_geohash ON farms(location_geohash);
CREATE INDEX idx_farms_active ON farms(active);
```

### FARM_CERTIFICATIONS
```sql
CREATE TABLE farm_certifications (
    id BIGSERIAL PRIMARY KEY,
    id_farm BIGINT NOT NULL REFERENCES farms(id) ON DELETE CASCADE,

    certification_type VARCHAR(50) NOT NULL,
    certifier_name VARCHAR(200) NOT NULL,
    certification_number VARCHAR(100),

    issue_date DATE,
    expiry_date DATE,

    document_url TEXT,
    document_hash VARCHAR(66),

    active BOOLEAN DEFAULT true,

    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_cert_farm ON farm_certifications(id_farm);
CREATE INDEX idx_cert_type ON farm_certifications(certification_type);
CREATE INDEX idx_cert_active ON farm_certifications(active);
CREATE INDEX idx_cert_expiry ON farm_certifications(expiry_date);
```

### LOTS
```sql
CREATE TABLE lots (
    lot_id BIGINT PRIMARY KEY,
    id_empresa INTEGER NOT NULL REFERENCES empresas(id_empresa) ON DELETE CASCADE,
    id_farm BIGINT REFERENCES farms(id) ON DELETE SET NULL,

    product_name VARCHAR(100) NOT NULL,
    product_variety VARCHAR(100),
    quantity DECIMAL(12, 2) NOT NULL,
    unit VARCHAR(20) NOT NULL,

    harvest_date DATE,

    current_state VARCHAR(20) NOT NULL DEFAULT 'EnFinca',
    current_owner VARCHAR(42) NOT NULL,

    token_uri VARCHAR(500),
    metadata_hash VARCHAR(66),

    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_lots_empresa ON lots(id_empresa);
CREATE INDEX idx_lots_farm ON lots(id_farm);
CREATE INDEX idx_lots_state ON lots(current_state);
CREATE INDEX idx_lots_owner ON lots(current_owner);
CREATE INDEX idx_lots_harvest ON lots(harvest_date);
```

### HARVEST_EVENTS
```sql
CREATE TABLE harvest_events (
    id BIGSERIAL PRIMARY KEY,
    lot_id BIGINT NOT NULL REFERENCES lots(lot_id) ON DELETE CASCADE,

    actor_address VARCHAR(42) NOT NULL,
    actor_name VARCHAR(200),

    harvest_date DATE NOT NULL,
    location_geohash VARCHAR(12),
    location_name VARCHAR(200),

    quality_score INTEGER,
    weather_conditions VARCHAR(100),
    notes TEXT,

    tx_hash VARCHAR(66) UNIQUE,
    block_number BIGINT,

    event_time TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_harvest_lot ON harvest_events(lot_id);
CREATE INDEX idx_harvest_actor ON harvest_events(actor_address);
CREATE INDEX idx_harvest_tx ON harvest_events(tx_hash);
CREATE INDEX idx_harvest_date ON harvest_events(harvest_date);
```

### PROCESSING_EVENTS
```sql
CREATE TABLE processing_events (
    id BIGSERIAL PRIMARY KEY,
    lot_id BIGINT NOT NULL REFERENCES lots(lot_id) ON DELETE CASCADE,

    actor_address VARCHAR(42) NOT NULL,
    actor_name VARCHAR(200),

    process_type VARCHAR(100) NOT NULL,
    process_date DATE NOT NULL,

    location_geohash VARCHAR(12),
    location_name VARCHAR(200),

    input_quantity DECIMAL(12, 2),
    output_quantity DECIMAL(12, 2),
    unit VARCHAR(20),

    duration_hours INTEGER,
    temperature DECIMAL(5, 2),
    humidity DECIMAL(5, 2),

    quality_result INTEGER,
    notes TEXT,

    tx_hash VARCHAR(66) UNIQUE,
    block_number BIGINT,

    event_time TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_process_lot ON processing_events(lot_id);
CREATE INDEX idx_process_actor ON processing_events(actor_address);
CREATE INDEX idx_process_type ON processing_events(process_type);
CREATE INDEX idx_process_tx ON processing_events(tx_hash);
CREATE INDEX idx_process_date ON processing_events(process_date);
```

### TRANSFER_EVENTS
```sql
CREATE TABLE transfer_events (
    id BIGSERIAL PRIMARY KEY,
    lot_id BIGINT NOT NULL REFERENCES lots(lot_id) ON DELETE CASCADE,

    from_address VARCHAR(42) NOT NULL,
    from_name VARCHAR(200),

    to_address VARCHAR(42) NOT NULL,
    to_name VARCHAR(200),

    transfer_date DATE NOT NULL,

    from_location_geohash VARCHAR(12),
    from_location_name VARCHAR(200),

    to_location_geohash VARCHAR(12),
    to_location_name VARCHAR(200),

    quantity_transferred DECIMAL(12, 2),
    unit VARCHAR(20),

    transport_method VARCHAR(100),
    estimated_delivery DATE,

    notes TEXT,

    tx_hash VARCHAR(66) UNIQUE,
    block_number BIGINT,

    event_time TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_transfer_lot ON transfer_events(lot_id);
CREATE INDEX idx_transfer_from ON transfer_events(from_address);
CREATE INDEX idx_transfer_to ON transfer_events(to_address);
CREATE INDEX idx_transfer_tx ON transfer_events(tx_hash);
CREATE INDEX idx_transfer_date ON transfer_events(transfer_date);
```

### BLOCKCHAIN_SYNC
```sql
CREATE TABLE blockchain_sync (
    id BIGSERIAL PRIMARY KEY,

    tx_hash VARCHAR(66) UNIQUE NOT NULL,
    block_number BIGINT NOT NULL,
    log_index INTEGER NOT NULL,

    event_name VARCHAR(50) NOT NULL,
    contract_address VARCHAR(42) NOT NULL,

    lot_id BIGINT,
    event_table VARCHAR(50),
    event_id BIGINT,

    processed BOOLEAN DEFAULT false,
    processed_at TIMESTAMP WITH TIME ZONE,
    error_message TEXT,

    block_timestamp TIMESTAMP WITH TIME ZONE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE INDEX idx_sync_tx ON blockchain_sync(tx_hash);
CREATE INDEX idx_sync_block ON blockchain_sync(block_number);
CREATE INDEX idx_sync_processed ON blockchain_sync(processed);
CREATE INDEX idx_sync_event ON blockchain_sync(event_name);
CREATE INDEX idx_sync_lot ON blockchain_sync(lot_id);
```

## Tipos TypeScript

```typescript
export enum LotState {
  EnFinca = "EnFinca",
  EnProceso = "EnProceso",
  Distribuido = "Distribuido"
}

export enum BlockchainRole {
  Productor = "Productor",
  Procesador = "Procesador",
  Distribuidor = "Distribuidor"
}

export enum CertificationType {
  Organic = "Organic",
  FairTrade = "FairTrade",
  RainforestAlliance = "RainforestAlliance",
  GlobalGAP = "GlobalGAP",
  UTZ = "UTZ"
}

export interface Empresa {
  id_empresa: number;
  ruc: string;
  nombre_empresa: string;
  email: string;
  telefono?: string;
  password_hash: string;
  estado: string;
  sensores_disponibles: number;
  fecha_registro: Date;
  smart_account_address?: string;
  signer_address?: string;
  blockchain_role?: BlockchainRole;
  blockchain_active: boolean;
}

export interface Trabajador {
  id_trabajador: number;
  id_empresa: number;
  dni: string;
  email?: string;
  nombre_completo: string;
  password_hash: string;
  rol: string;
  activo: boolean;
  fecha_creacion: Date;
  smart_account_address?: string;
  signer_address?: string;
}

export interface Farm {
  id: bigint;
  id_empresa: number;
  farm_name: string;
  farm_code?: string;
  location_address?: string;
  location_geohash?: string;
  latitude?: number;
  longitude?: number;
  area_hectares?: number;
  altitude_meters?: number;
  description?: string;
  active: boolean;
  created_at: Date;
  updated_at: Date;
}

export interface FarmCertification {
  id: bigint;
  id_farm: bigint;
  certification_type: string;
  certifier_name: string;
  certification_number?: string;
  issue_date?: Date;
  expiry_date?: Date;
  document_url?: string;
  document_hash?: string;
  active: boolean;
  created_at: Date;
  updated_at: Date;
}

export interface Lot {
  lot_id: bigint;
  id_empresa: number;
  id_farm?: bigint;
  product_name: string;
  product_variety?: string;
  quantity: number;
  unit: string;
  harvest_date?: Date;
  current_state: LotState;
  current_owner: string;
  token_uri?: string;
  metadata_hash?: string;
  created_at: Date;
  updated_at: Date;
}

export interface HarvestEvent {
  id: bigint;
  lot_id: bigint;
  actor_address: string;
  actor_name?: string;
  harvest_date: Date;
  location_geohash?: string;
  location_name?: string;
  quality_score?: number;
  weather_conditions?: string;
  notes?: string;
  tx_hash?: string;
  block_number?: bigint;
  event_time: Date;
  created_at: Date;
}

export interface ProcessingEvent {
  id: bigint;
  lot_id: bigint;
  actor_address: string;
  actor_name?: string;
  process_type: string;
  process_date: Date;
  location_geohash?: string;
  location_name?: string;
  input_quantity?: number;
  output_quantity?: number;
  unit?: string;
  duration_hours?: number;
  temperature?: number;
  humidity?: number;
  quality_result?: number;
  notes?: string;
  tx_hash?: string;
  block_number?: bigint;
  event_time: Date;
  created_at: Date;
}

export interface TransferEvent {
  id: bigint;
  lot_id: bigint;
  from_address: string;
  from_name?: string;
  to_address: string;
  to_name?: string;
  transfer_date: Date;
  from_location_geohash?: string;
  from_location_name?: string;
  to_location_geohash?: string;
  to_location_name?: string;
  quantity_transferred?: number;
  unit?: string;
  transport_method?: string;
  estimated_delivery?: Date;
  notes?: string;
  tx_hash?: string;
  block_number?: bigint;
  event_time: Date;
  created_at: Date;
}

export interface BlockchainSync {
  id: bigint;
  tx_hash: string;
  block_number: bigint;
  log_index: number;
  event_name: string;
  contract_address: string;
  lot_id?: bigint;
  event_table?: string;
  event_id?: bigint;
  processed: boolean;
  processed_at?: Date;
  error_message?: string;
  block_timestamp: Date;
  created_at: Date;
}

export interface CreateFarmDTO {
  farm_name: string;
  farm_code?: string;
  location_address?: string;
  location_geohash?: string;
  latitude?: number;
  longitude?: number;
  area_hectares?: number;
  altitude_meters?: number;
  description?: string;
}

export interface CreateFarmCertificationDTO {
  id_farm: bigint;
  certification_type: string;
  certifier_name: string;
  certification_number?: string;
  issue_date?: Date;
  expiry_date?: Date;
  document_url?: string;
  document_hash?: string;
}

export interface CreateLotDTO {
  lot_id: bigint;
  id_farm?: bigint;
  product_name: string;
  product_variety?: string;
  quantity: number;
  unit: string;
  harvest_date?: Date;
  current_owner: string;
}

export interface CreateHarvestEventDTO {
  lot_id: bigint;
  actor_address: string;
  actor_name?: string;
  harvest_date: Date;
  location_geohash?: string;
  location_name?: string;
  quality_score?: number;
  weather_conditions?: string;
  notes?: string;
  event_time: Date;
}

export interface CreateProcessingEventDTO {
  lot_id: bigint;
  actor_address: string;
  actor_name?: string;
  process_type: string;
  process_date: Date;
  location_geohash?: string;
  location_name?: string;
  input_quantity?: number;
  output_quantity?: number;
  unit?: string;
  duration_hours?: number;
  temperature?: number;
  humidity?: number;
  quality_result?: number;
  notes?: string;
  event_time: Date;
}

export interface CreateTransferEventDTO {
  lot_id: bigint;
  from_address: string;
  from_name?: string;
  to_address: string;
  to_name?: string;
  transfer_date: Date;
  from_location_geohash?: string;
  from_location_name?: string;
  to_location_geohash?: string;
  to_location_name?: string;
  quantity_transferred?: number;
  unit?: string;
  transport_method?: string;
  estimated_delivery?: Date;
  notes?: string;
  event_time: Date;
}
```

## Tipos Python

```python
from enum import Enum
from datetime import datetime, date
from decimal import Decimal
from typing import Optional
from pydantic import BaseModel

class LotState(str, Enum):
    EN_FINCA = "EnFinca"
    EN_PROCESO = "EnProceso"
    DISTRIBUIDO = "Distribuido"

class BlockchainRole(str, Enum):
    PRODUCTOR = "Productor"
    PROCESADOR = "Procesador"
    DISTRIBUIDOR = "Distribuidor"

class CertificationType(str, Enum):
    ORGANIC = "Organic"
    FAIR_TRADE = "FairTrade"
    RAINFOREST_ALLIANCE = "RainforestAlliance"
    GLOBAL_GAP = "GlobalGAP"
    UTZ = "UTZ"

class Empresa(BaseModel):
    id_empresa: int
    ruc: str
    nombre_empresa: str
    email: str
    telefono: Optional[str] = None
    password_hash: str
    estado: str
    sensores_disponibles: int
    fecha_registro: datetime
    smart_account_address: Optional[str] = None
    signer_address: Optional[str] = None
    blockchain_role: Optional[BlockchainRole] = None
    blockchain_active: bool

class Trabajador(BaseModel):
    id_trabajador: int
    id_empresa: int
    dni: str
    email: Optional[str] = None
    nombre_completo: str
    password_hash: str
    rol: str
    activo: bool
    fecha_creacion: datetime
    smart_account_address: Optional[str] = None
    signer_address: Optional[str] = None

class Farm(BaseModel):
    id: int
    id_empresa: int
    farm_name: str
    farm_code: Optional[str] = None
    location_address: Optional[str] = None
    location_geohash: Optional[str] = None
    latitude: Optional[Decimal] = None
    longitude: Optional[Decimal] = None
    area_hectares: Optional[Decimal] = None
    altitude_meters: Optional[int] = None
    description: Optional[str] = None
    active: bool
    created_at: datetime
    updated_at: datetime

class FarmCertification(BaseModel):
    id: int
    id_farm: int
    certification_type: str
    certifier_name: str
    certification_number: Optional[str] = None
    issue_date: Optional[date] = None
    expiry_date: Optional[date] = None
    document_url: Optional[str] = None
    document_hash: Optional[str] = None
    active: bool
    created_at: datetime
    updated_at: datetime

class Lot(BaseModel):
    lot_id: int
    id_empresa: int
    id_farm: Optional[int] = None
    product_name: str
    product_variety: Optional[str] = None
    quantity: Decimal
    unit: str
    harvest_date: Optional[date] = None
    current_state: LotState
    current_owner: str
    token_uri: Optional[str] = None
    metadata_hash: Optional[str] = None
    created_at: datetime
    updated_at: datetime

class HarvestEvent(BaseModel):
    id: int
    lot_id: int
    actor_address: str
    actor_name: Optional[str] = None
    harvest_date: date
    location_geohash: Optional[str] = None
    location_name: Optional[str] = None
    quality_score: Optional[int] = None
    weather_conditions: Optional[str] = None
    notes: Optional[str] = None
    tx_hash: Optional[str] = None
    block_number: Optional[int] = None
    event_time: datetime
    created_at: datetime

class ProcessingEvent(BaseModel):
    id: int
    lot_id: int
    actor_address: str
    actor_name: Optional[str] = None
    process_type: str
    process_date: date
    location_geohash: Optional[str] = None
    location_name: Optional[str] = None
    input_quantity: Optional[Decimal] = None
    output_quantity: Optional[Decimal] = None
    unit: Optional[str] = None
    duration_hours: Optional[int] = None
    temperature: Optional[Decimal] = None
    humidity: Optional[Decimal] = None
    quality_result: Optional[int] = None
    notes: Optional[str] = None
    tx_hash: Optional[str] = None
    block_number: Optional[int] = None
    event_time: datetime
    created_at: datetime

class TransferEvent(BaseModel):
    id: int
    lot_id: int
    from_address: str
    from_name: Optional[str] = None
    to_address: str
    to_name: Optional[str] = None
    transfer_date: date
    from_location_geohash: Optional[str] = None
    from_location_name: Optional[str] = None
    to_location_geohash: Optional[str] = None
    to_location_name: Optional[str] = None
    quantity_transferred: Optional[Decimal] = None
    unit: Optional[str] = None
    transport_method: Optional[str] = None
    estimated_delivery: Optional[date] = None
    notes: Optional[str] = None
    tx_hash: Optional[str] = None
    block_number: Optional[int] = None
    event_time: datetime
    created_at: datetime

class BlockchainSync(BaseModel):
    id: int
    tx_hash: str
    block_number: int
    log_index: int
    event_name: str
    contract_address: str
    lot_id: Optional[int] = None
    event_table: Optional[str] = None
    event_id: Optional[int] = None
    processed: bool
    processed_at: Optional[datetime] = None
    error_message: Optional[str] = None
    block_timestamp: datetime
    created_at: datetime

class CreateFarmDTO(BaseModel):
    farm_name: str
    farm_code: Optional[str] = None
    location_address: Optional[str] = None
    location_geohash: Optional[str] = None
    latitude: Optional[Decimal] = None
    longitude: Optional[Decimal] = None
    area_hectares: Optional[Decimal] = None
    altitude_meters: Optional[int] = None
    description: Optional[str] = None

class CreateFarmCertificationDTO(BaseModel):
    id_farm: int
    certification_type: str
    certifier_name: str
    certification_number: Optional[str] = None
    issue_date: Optional[date] = None
    expiry_date: Optional[date] = None
    document_url: Optional[str] = None
    document_hash: Optional[str] = None

class CreateLotDTO(BaseModel):
    lot_id: int
    id_farm: Optional[int] = None
    product_name: str
    product_variety: Optional[str] = None
    quantity: Decimal
    unit: str
    harvest_date: Optional[date] = None
    current_owner: str

class CreateHarvestEventDTO(BaseModel):
    lot_id: int
    actor_address: str
    actor_name: Optional[str] = None
    harvest_date: date
    location_geohash: Optional[str] = None
    location_name: Optional[str] = None
    quality_score: Optional[int] = None
    weather_conditions: Optional[str] = None
    notes: Optional[str] = None
    event_time: datetime

class CreateProcessingEventDTO(BaseModel):
    lot_id: int
    actor_address: str
    actor_name: Optional[str] = None
    process_type: str
    process_date: date
    location_geohash: Optional[str] = None
    location_name: Optional[str] = None
    input_quantity: Optional[Decimal] = None
    output_quantity: Optional[Decimal] = None
    unit: Optional[str] = None
    duration_hours: Optional[int] = None
    temperature: Optional[Decimal] = None
    humidity: Optional[Decimal] = None
    quality_result: Optional[int] = None
    notes: Optional[str] = None
    event_time: datetime

class CreateTransferEventDTO(BaseModel):
    lot_id: int
    from_address: str
    from_name: Optional[str] = None
    to_address: str
    to_name: Optional[str] = None
    transfer_date: date
    from_location_geohash: Optional[str] = None
    from_location_name: Optional[str] = None
    to_location_geohash: Optional[str] = None
    to_location_name: Optional[str] = None
    quantity_transferred: Optional[Decimal] = None
    unit: Optional[str] = None
    transport_method: Optional[str] = None
    estimated_delivery: Optional[date] = None
    notes: Optional[str] = None
    event_time: datetime
```
