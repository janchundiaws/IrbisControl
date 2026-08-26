from typing import Dict, Any, Optional, List
from pydantic import BaseModel, Field, ConfigDict
from app.domain.models import UserType, UserRole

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
    tipo: UserType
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
    tipo: UserType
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
    usuario_id: str

    model_config = ConfigDict(extra="allow", from_attributes=True)

class ConfiguracionUpdateDTO(BaseModel):
    reporte_1: Optional[Dict[str, Any]] = None
    reporte_2: Optional[Dict[str, Any]] = None
    reporte_3: Optional[Dict[str, Any]] = None

class ConfiguracionResponseDTO(BaseModel):
    id: str
    usuario_id: str
    reporte_1: Dict[str, Any]
    reporte_2: Dict[str, Any]
    reporte_3: Dict[str, Any]

    model_config = ConfigDict(from_attributes=True)

class UserUpdateDTO(BaseModel):
    nombre: Optional[str] = None
    apellido: Optional[str] = None
    cedula: Optional[str] = None
    tipo: Optional[UserType] = None
    activo: Optional[bool] = None
    correo: Optional[str] = None
    direccion: Optional[str] = None
    rol: Optional[UserRole] = None
    password: Optional[str] = None
