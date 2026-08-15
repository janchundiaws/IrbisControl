from enum import Enum
from typing import Optional, Dict, Any
from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict

class UserType(str, Enum):
    BARCO = "barco"
    AUTO = "auto"
    EMPRESA = "empresa"

class Usuario(BaseModel):
    id: Optional[str] = None
    nombre: str
    apellido: str
    cedula: str
    tipo: UserType
    activo: bool = True
    password_hash: str

class Registro(BaseModel):
    model_config = ConfigDict(extra="allow")

    id: Optional[str] = None
    usuario_id: str
    fecha_registro: Optional[datetime] = None

    # Nota: Los campos dinámicos serán procesados por Pydantic y guardados directamente
    # gracias a 'extra="allow"'.

class Configuracion(BaseModel):
    id: Optional[str] = None
    usuario_id: str
    reporte_1: Dict[str, Any] = Field(default_factory=dict)
    reporte_2: Dict[str, Any] = Field(default_factory=dict)
    reporte_3: Dict[str, Any] = Field(default_factory=dict)

# Reglas del Dominio para campos mínimos requeridos según el tipo de registro
REQUIRED_FIELDS_BY_TYPE = {
    UserType.BARCO: {"origen","nombre_embarcacion", "matricula", "eslora"},
    UserType.AUTO: {"origen","placa", "marca", "modelo"},
    UserType.EMPRESA: {"origen","ruc", "razon_social", "direccion"}
}
