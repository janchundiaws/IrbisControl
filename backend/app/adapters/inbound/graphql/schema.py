from typing import Optional
import strawberry
from strawberry.types import Info
from app.adapters.inbound.graphql.types import (
    DashboardVentasType, DashboardOperativoType, DashboardControlType
)
from app.adapters.inbound.graphql.context import GraphQLContext

@strawberry.type
class Query:
    @strawberry.field(description="Dashboard principal de IrbisControl para telemetría, PLCs y activos por tipo (barco, industria, camaronera)")
    async def dashboard_control(
        self,
        info: Info[GraphQLContext, None],
        desde: Optional[str] = None,
        hasta: Optional[str] = None,
        tipo: Optional[str] = None,
        plc_id: Optional[str] = None
    ) -> DashboardControlType:
        usecase = info.context.dashboard_usecase
        current_user = info.context.current_user
        
        # El dashboard de control operativo es de monitoreo global para administradores
        user_id = None
        if current_user and getattr(current_user, "rol", None) != "administrador":
            user_id = current_user.id

        result = await usecase.get_dashboard_control(
            desde=desde,
            hasta=hasta,
            tipo=tipo,
            usuario_id=user_id,
            plc_id=plc_id
        )
        return DashboardControlType.from_domain(result)

    @strawberry.field(description="Obtiene métricas y agregaciones para el dashboard de ventas por rango de fechas")
    async def dashboard_ventas(
        self,
        info: Info[GraphQLContext, None],
        desde: Optional[str] = None,
        hasta: Optional[str] = None,
        plc_id: Optional[str] = None
    ) -> DashboardVentasType:
        usecase = info.context.dashboard_usecase
        current_user = info.context.current_user
        user_id = current_user.id if current_user else None

        result = await usecase.get_dashboard_ventas(
            desde=desde,
            hasta=hasta,
            usuario_id=user_id,
            plc_id=plc_id
        )
        return DashboardVentasType.from_domain(result)

    @strawberry.field(description="Obtiene métricas operativas de telemetría y PLCs")
    async def dashboard_operativo(
        self,
        info: Info[GraphQLContext, None],
        desde: Optional[str] = None,
        hasta: Optional[str] = None
    ) -> DashboardOperativoType:
        usecase = info.context.dashboard_usecase
        current_user = info.context.current_user
        user_id = current_user.id if current_user else None

        result = await usecase.get_dashboard_operativo(
            desde=desde,
            hasta=hasta,
            usuario_id=user_id
        )
        return DashboardOperativoType.from_domain(result)

schema = strawberry.Schema(query=Query)
