from typing import Dict, Any, Optional, List, Union
from datetime import datetime
from pydantic import BaseModel, Field, ConfigDict, model_validator
from app.domain.models import UserRole, TipoEnum

class DeleteRegistriesDTO(BaseModel):
    ids: List[str]

    model_config = ConfigDict(from_attributes=True)

class ApiResponse(BaseModel):
    success: bool
    codigo: int
    mensaje: str
    data: Optional[Any] = None

class UserRegisterDTO(BaseModel):
    nombre: str = Field(..., min_length=2, max_length=50)
    apellido: str = Field(..., min_length=2, max_length=50)
    cedula: str = Field(..., min_length=5, max_length=20)
    password: str = Field(..., min_length=6)
    correo: Optional[str] = None
    direccion: Optional[str] = None
    rol: UserRole = UserRole.BASICO

class UserLoginDTO(BaseModel):
    cedula: str = Field(...)
    password: str = Field(...)

class TokenDTO(BaseModel):
    access_token: str
    token_type: str = "bearer"

class UserResponseDTO(BaseModel):
    id: str
    nombre: str
    apellido: str
    cedula: str
    activo: bool
    correo: Optional[str] = None
    direccion: Optional[str] = None
    rol: UserRole
    password_hash: str

    model_config = ConfigDict(from_attributes=True)

class RegistroCreateDTO(BaseModel):
    model_config = ConfigDict(extra="allow")

class RegistroResponseDTO(BaseModel):
    id: str
    plc_id: Optional[str] = None
    usuario_id: Optional[str] = None

    model_config = ConfigDict(extra="allow", from_attributes=True)

class ConfiguracionUpdateDTO(BaseModel):
    reporte_1: Optional[Dict[str, Any]] = None
    reporte_2: Optional[Dict[str, Any]] = None
    reporte_3: Optional[Dict[str, Any]] = None
    cantidad_horas: Optional[Union[int, float]] = None

class ConfiguracionResponseDTO(BaseModel):
    id: str
    reporte_1: Dict[str, Any]
    reporte_2: Dict[str, Any]
    reporte_3: Dict[str, Any]
    cantidad_horas: Union[int, float] = 0

    model_config = ConfigDict(from_attributes=True)

class UserUpdateDTO(BaseModel):
    nombre: Optional[str] = None
    apellido: Optional[str] = None
    cedula: Optional[str] = None
    activo: Optional[bool] = None
    correo: Optional[str] = None
    direccion: Optional[str] = None
    rol: Optional[UserRole] = None
    password: Optional[str] = None

class TipoCreateDTO(BaseModel):
    usuario_id: Optional[str] = Field(None, description="ID del usuario")
    tipo: TipoEnum
    nombre: str = Field(..., min_length=1)
    observacion: Optional[str] = None

    @model_validator(mode="after")
    def resolve_user_id(self):
        if not self.usuario_id and self.id_usuario:
            self.usuario_id = self.id_usuario
        return self

class TipoUpdateDTO(BaseModel):
    usuario_id: Optional[str] = None
    tipo: Optional[TipoEnum] = None
    nombre: Optional[str] = None
    observacion: Optional[str] = None

class TipoResponseDTO(BaseModel):
    id: str
    usuario_id: str
    tipo: TipoEnum
    nombre: str
    observacion: Optional[str] = None
    fecha_creacion: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)

class PLCCreateDTO(BaseModel):
    tipo_id: Optional[str] = Field(None, description="ID del tipo asociado")
    nombre: str = Field(..., min_length=1)
    ubicacion: str = Field(..., min_length=1)
    observacion: Optional[str] = None


class PLCUpdateDTO(BaseModel):
    tipo_id: Optional[str] = None
    nombre: Optional[str] = None
    ubicacion: Optional[str] = None
    observacion: Optional[str] = None


class PLCResponseDTO(BaseModel):
    id: str
    tipo_id: str
    nombre: str
    ubicacion: str
    observacion: Optional[str] = None
    fecha_creacion: Optional[datetime] = None

    model_config = ConfigDict(from_attributes=True)

