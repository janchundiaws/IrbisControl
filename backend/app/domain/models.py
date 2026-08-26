from enum import Enum
from typing import Optional, Dict, Any
from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict

class UserType(str, Enum):
    BARCO = "barco"
    AUTO = "auto"
    EMPRESA = "empresa"

class UserRole(str, Enum):
    BASICO = "basico"
    ADMINISTRADOR = "administrador"

class Usuario(BaseModel):
    id: Optional[str] = None
    nombre: str
    apellido: str
    cedula: str
    tipo: UserType
    rol: UserRole = UserRole.BASICO
    activo: bool = True
    correo: Optional[str] = None
    direccion: Optional[str] = None
    password_hash: str

class Registro(BaseModel):
    model_config = ConfigDict(extra="allow")

    id: Optional[str] = None
    usuario_id: str
    fecha_registro: Optional[datetime] = None

class Configuracion(BaseModel):
    id: Optional[str] = None
    usuario_id: str
    reporte_1: Dict[str, Any] = Field(default_factory=dict)
    reporte_2: Dict[str, Any] = Field(default_factory=dict)
    reporte_3: Dict[str, Any] = Field(default_factory=dict)

# Reglas del Dominio para campos mínimos requeridos según el tipo de registro
REQUIRED_FIELDS_BY_TYPE = {
    UserType.BARCO: {"fecha","hora","origen","nombre_embarcacion"},
    UserType.AUTO: {"fecha","hora","origen","placa"},
    UserType.EMPRESA: {"fecha","hora","origen","ruc"}
}
