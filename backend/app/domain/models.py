from enum import Enum
from typing import Optional, Dict, Any, List, Union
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
    tipo: Optional[Dict[str, Any]] = Field(default=None, exclude=True)
    plc: Optional[Dict[str, Any]] = Field(default=None, exclude=True)
    #usuario_id: Optional[str] = None

class EnvioRegistro(BaseModel):
    id: Optional[str] = None
    fecha_envio: Union[datetime, str]
    cantidad_registros: int
    fecha_creacion: Optional[datetime] = None
    plc_id: str

class Configuracion(BaseModel):
    id: Optional[str] = None
    reporte_1: Dict[str, Any] = Field(default_factory=dict)
    reporte_2: Dict[str, Any] = Field(default_factory=dict)
    reporte_3: Dict[str, Any] = Field(default_factory=dict)
    cantidad_horas: Union[int, float] = 0

# Reglas del Dominio para campos mínimos requeridos según el tipo de registro
REQUIRED_FIELDS_BY_TYPE = {
    "barco": {"fecha","hora","plc_id"},
    "industria": {"fecha","hora","plc_id"},
    "camaronera": {"fecha","hora","plc_id"}
}

class KpisVentas(BaseModel):
    ventas: float = 0.0
    clientes: int = 0
    ticket_promedio: float = 0.0

class VentaPorMes(BaseModel):
    mes: str
    total: float = 0.0

class VentaPorCategoria(BaseModel):
    categoria: str
    total: float = 0.0

class DashboardVentas(BaseModel):
    kpis: KpisVentas
    ventas_por_mes: List[VentaPorMes] = Field(default_factory=list)
    ventas_por_categoria: List[VentaPorCategoria] = Field(default_factory=list)

class DashboardOperativo(BaseModel):
    horas_operacion: float = 0.0
    eficiencia_general: float = 0.0
    consumo_energetico_kwh: float = 0.0
    alertas_totales: int = 0
    dispositivos_activos: int = 0

class KpisOperativos(BaseModel):
    horas_operacion: float = 0.0
    eficiencia_general: float = 0.0
    consumo_kwh: float = 0.0
    total_registros: int = 0
    plcs_activos: int = 0

class RegistroPorMes(BaseModel):
    mes: str
    total: int = 0

class DistribucionPorTipo(BaseModel):
    tipo: str
    total_plcs: int = 0
    porcentaje: float = 0.0

class ResumenPLC(BaseModel):
    id: str
    nombre: str
    ubicacion: str
    tipo: str
    total_registros: int = 0
    fecha_registro: Optional[str] = None
    ultima_senal: Optional[str] = None

class EstadoConexion(BaseModel):
    actual:str
    anterior:str

class EstadoDispositivos(BaseModel):
    buenEstado:str
    malEstado:str
    requiereAtencion:str
    total:str

class EstadoDesconexion(BaseModel):
    tipo:str
    porcentaje:str

class DashboardControl(BaseModel):
    kpis: KpisOperativos
    registros_por_mes: List[RegistroPorMes] = Field(default_factory=list)
    distribucion_por_tipo: List[DistribucionPorTipo] = Field(default_factory=list)
    plcs: List[ResumenPLC] = Field(default_factory=list)
    estado_conexion: EstadoConexion
    estado_dispositivos: EstadoDispositivos
    estado_desconexion: List[EstadoDesconexion] = Field(default_factory=list)

    