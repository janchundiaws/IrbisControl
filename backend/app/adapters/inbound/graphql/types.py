from typing import List, Optional
import strawberry
from app.domain.models import (
    DashboardVentas, KpisVentas, VentaPorMes, VentaPorCategoria, DashboardOperativo
)

@strawberry.type(name="KpisVentas", description="KPIs clave para el dashboard de ventas")
class KpisVentasType:
    ventas: float
    clientes: int
    ticket_promedio: float

    @classmethod
    def from_domain(cls, entity: KpisVentas) -> "KpisVentasType":
        return cls(
            ventas=entity.ventas,
            clientes=entity.clientes,
            ticket_promedio=entity.ticket_promedio
        )

@strawberry.type(name="VentaPorMes", description="Métricas de ventas agrupadas por mes")
class VentaPorMesType:
    mes: str
    total: float

    @classmethod
    def from_domain(cls, entity: VentaPorMes) -> "VentaPorMesType":
        return cls(
            mes=entity.mes,
            total=entity.total
        )

@strawberry.type(name="VentaPorCategoria", description="Métricas de ventas agrupadas por categoría")
class VentaPorCategoriaType:
    categoria: str
    total: float

    @classmethod
    def from_domain(cls, entity: VentaPorCategoria) -> "VentaPorCategoriaType":
        return cls(
            categoria=entity.categoria,
            total=entity.total
        )

@strawberry.type(name="DashboardVentas", description="Datos integrales del dashboard de ventas")
class DashboardVentasType:
    kpis: KpisVentasType
    ventas_por_mes: List[VentaPorMesType]
    ventas_por_categoria: List[VentaPorCategoriaType]

    @classmethod
    def from_domain(cls, entity: DashboardVentas) -> "DashboardVentasType":
        return cls(
            kpis=KpisVentasType.from_domain(entity.kpis),
            ventas_por_mes=[VentaPorMesType.from_domain(item) for item in entity.ventas_por_mes],
            ventas_por_categoria=[VentaPorCategoriaType.from_domain(item) for item in entity.ventas_por_categoria]
        )

@strawberry.type(name="DashboardOperativo", description="Métricas operativas del sistema y PLCs")
class DashboardOperativoType:
    horas_operacion: float
    eficiencia_general: float
    consumo_energetico_kwh: float
    alertas_totales: int
    dispositivos_activos: int

    @classmethod
    def from_domain(cls, entity: DashboardOperativo) -> "DashboardOperativoType":
        return cls(
            horas_operacion=entity.horas_operacion,
            eficiencia_general=entity.eficiencia_general,
            consumo_energetico_kwh=entity.consumo_energetico_kwh,
            alertas_totales=entity.alertas_totales,
            dispositivos_activos=entity.dispositivos_activos
        )

@strawberry.type(name="KpisControl", description="KPIs operativos de IrbisControl")
class KpisOperativosType:
    horas_operacion: float
    eficiencia_general: float
    consumo_kwh: float
    total_registros: int
    plcs_activos: int

    @classmethod
    def from_domain(cls, entity) -> "KpisOperativosType":
        return cls(
            horas_operacion=entity.horas_operacion,
            eficiencia_general=entity.eficiencia_general,
            consumo_kwh=entity.consumo_kwh,
            total_registros=entity.total_registros,
            plcs_activos=entity.plcs_activos
        )

@strawberry.type(name="RegistroPorMes", description="Total de registros/telemetría por mes")
class RegistroPorMesType:
    mes: str
    total: int

    @classmethod
    def from_domain(cls, entity) -> "RegistroPorMesType":
        return cls(
            mes=entity.mes,
            total=entity.total
        )

@strawberry.type(name="DistribucionPorTipo", description="Distribución de PLCs y activos por tipo (barco, industria, camaronera)")
class DistribucionPorTipoType:
    tipo: str
    total_plcs: int
    porcentaje: float

    @classmethod
    def from_domain(cls, entity) -> "DistribucionPorTipoType":
        return cls(
            tipo=entity.tipo,
            total_plcs=entity.total_plcs,
            porcentaje=entity.porcentaje
        )

@strawberry.type(name="ResumenPLC", description="Resumen de estado de dispositivo PLC")
class ResumenPLCType:
    id: str
    nombre: str
    ubicacion: str
    tipo: str
    total_registros: int
    fecha_registro: Optional[str] = strawberry.field(name="fechaRegistro", default=None, description="Fecha del último registro del PLC")
    fecha_registro_raw: Optional[str] = strawberry.field(name="fecha_registro", default=None, description="Fecha del último registro del PLC (snake_case)")
    ultima_senal: Optional[str] = strawberry.field(name="ultimaSenal", default=None, description="Última señal recibida")
    ultima_senal_raw: Optional[str] = strawberry.field(name="ultima_senal", default=None, description="Última señal recibida (snake_case)")

    @classmethod
    def from_domain(cls, entity) -> "ResumenPLCType":
        fecha = getattr(entity, "fecha_registro", None) or getattr(entity, "ultima_senal", None)
        return cls(
            id=entity.id,
            nombre=entity.nombre,
            ubicacion=entity.ubicacion,
            tipo=entity.tipo,
            total_registros=entity.total_registros,
            fecha_registro=fecha,
            fecha_registro_raw=fecha,
            ultima_senal=fecha,
            ultima_senal_raw=fecha,
        )

@strawberry.type(name="DashboardControl", description="Dashboard integral de IrbisControl para Barcos, Industria y Camaroneras")
class DashboardControlType:
    kpis: KpisOperativosType
    registros_por_mes: List[RegistroPorMesType]
    distribucion_por_tipo: List[DistribucionPorTipoType]
    plcs: List[ResumenPLCType]

    @classmethod
    def from_domain(cls, entity) -> "DashboardControlType":
        return cls(
            kpis=KpisOperativosType.from_domain(entity.kpis),
            registros_por_mes=[RegistroPorMesType.from_domain(item) for item in entity.registros_por_mes],
            distribucion_por_tipo=[DistribucionPorTipoType.from_domain(item) for item in entity.distribucion_por_tipo],
            plcs=[ResumenPLCType.from_domain(item) for item in entity.plcs]
        )
