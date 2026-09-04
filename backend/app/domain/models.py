from enum import Enum
from typing import Optional, Dict, Any
from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict

class UserRole(str, Enum):
    BASICO = "basico"
    ADMINISTRADOR = "administrador"

class TipoEnum(str, Enum):
    BARCO = "barco"
    INDUSTRIA = "industria"
    CAMARONERA = "camaronera"

class Tipo(BaseModel):
    id: Optional[str] = None
    usuario_id: str
    tipo: TipoEnum
    nombre: str
    observacion: Optional[str] = None
    fecha_creacion: Optional[datetime] = None

class PLC(BaseModel):
    id: Optional[str] = None
    tipo_id: str
    nombre: str
    ubicacion: str
    observacion: Optional[str] = None
    fecha_creacion: Optional[datetime] = None

class Usuario(BaseModel):
    id: Optional[str] = None
    nombre: str
    apellido: str
    cedula: str
    rol: UserRole = UserRole.BASICO
    activo: bool = True
    correo: Optional[str] = None
    direccion: Optional[str] = None
    password_hash: str

class Registro(BaseModel):
    model_config = ConfigDict(extra="allow")
    id: Optional[str] = None
    plc_id: str
    fecha_registro: Optional[datetime] = None
    usuario_id: Optional[str] = None

class Configuracion(BaseModel):
    id: Optional[str] = None
    usuario_id: str
    reporte_1: Dict[str, Any] = Field(default_factory=dict)
    reporte_2: Dict[str, Any] = Field(default_factory=dict)
    reporte_3: Dict[str, Any] = Field(default_factory=dict)

# Reglas del Dominio para campos mínimos requeridos según el tipo de registro
REQUIRED_FIELDS_BY_TYPE = {
    "barco": {"fecha","hora","plc_id"},
    "industria": {"fecha","hora","plc_id"},
    "camaronera": {"fecha","hora","plc_id"}
}
