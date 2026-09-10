from abc import ABC, abstractmethod
from typing import Optional
from datetime import datetime
from app.domain.models import DashboardVentas, DashboardOperativo, DashboardControl

class DashboardRepository(ABC):
    @abstractmethod
    async def get_dashboard_control(
        self,
        desde: Optional[datetime] = None,
        hasta: Optional[datetime] = None,
        tipo: Optional[str] = None,
        usuario_id: Optional[str] = None,
        plc_id: Optional[str] = None
    ) -> DashboardControl:
        pass

    @abstractmethod
    async def get_dashboard_ventas(
        self,
        desde: Optional[datetime] = None,
        hasta: Optional[datetime] = None,
        usuario_id: Optional[str] = None,
        plc_id: Optional[str] = None
    ) -> DashboardVentas:
        pass

    @abstractmethod
    async def get_dashboard_operativo(
        self,
        desde: Optional[datetime] = None,
        hasta: Optional[datetime] = None,
        usuario_id: Optional[str] = None
    ) -> DashboardOperativo:
        pass
