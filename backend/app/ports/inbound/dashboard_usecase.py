from datetime import datetime, timezone
from typing import Optional
from app.domain.models import DashboardVentas, DashboardOperativo, DashboardControl
from app.ports.outbound.dashboard_repository import DashboardRepository
from app.domain.exceptions import ValidationError

class DashboardUseCase:
    def __init__(self, dashboard_repository: DashboardRepository):
        self.dashboard_repository = dashboard_repository

    def _parse_date(self, date_str: Optional[str], end_of_day: bool = False) -> Optional[datetime]:
        if not date_str:
            return None
        date_str = date_str.strip()
        try:
            if len(date_str) == 10 and date_str.count("-") == 2:
                dt = datetime.strptime(date_str, "%Y-%m-%d")
                if end_of_day:
                    dt = dt.replace(hour=23, minute=59, second=59, microsecond=999999)
                return dt.replace(tzinfo=timezone.utc)
            dt = datetime.fromisoformat(date_str)
            if dt.tzinfo is None:
                dt = dt.replace(tzinfo=timezone.utc)
            return dt
        except Exception:
            raise ValidationError(f"Formato de fecha inválido '{date_str}'. Use el formato YYYY-MM-DD o ISO 8601.")

    async def get_dashboard_control(
        self,
        desde: Optional[str] = None,
        hasta: Optional[str] = None,
        tipo: Optional[str] = None,
        usuario_id: Optional[str] = None,
        plc_id: Optional[str] = None
    ) -> DashboardControl:
        if tipo:
            tipo_normalizado = tipo.strip().lower()
            if tipo_normalizado not in ["barco", "industria", "camaronera"]:
                raise ValidationError(f"Tipo '{tipo}' inválido. Los tipos permitidos son: 'barco', 'industria', 'camaronera'.")
            tipo = tipo_normalizado

        desde_dt = self._parse_date(desde, end_of_day=False)
        hasta_dt = self._parse_date(hasta, end_of_day=True)
        if desde_dt and hasta_dt and desde_dt > hasta_dt:
            raise ValidationError("La fecha 'desde' no puede ser posterior a la fecha 'hasta'.")

        return await self.dashboard_repository.get_dashboard_control(
            desde=desde_dt,
            hasta=hasta_dt,
            tipo=tipo,
            usuario_id=usuario_id,
            plc_id=plc_id
        )

    async def get_dashboard_ventas(
        self,
        desde: Optional[str] = None,
        hasta: Optional[str] = None,
        usuario_id: Optional[str] = None,
        plc_id: Optional[str] = None
    ) -> DashboardVentas:
        desde_dt = self._parse_date(desde, end_of_day=False)
        hasta_dt = self._parse_date(hasta, end_of_day=True)
        if desde_dt and hasta_dt and desde_dt > hasta_dt:
            raise ValidationError("La fecha 'desde' no puede ser posterior a la fecha 'hasta'.")

        return await self.dashboard_repository.get_dashboard_ventas(
            desde=desde_dt,
            hasta=hasta_dt,
            usuario_id=usuario_id,
            plc_id=plc_id
        )

    async def get_dashboard_operativo(
        self,
        desde: Optional[str] = None,
        hasta: Optional[str] = None,
        usuario_id: Optional[str] = None
    ) -> DashboardOperativo:
        desde_dt = self._parse_date(desde, end_of_day=False)
        hasta_dt = self._parse_date(hasta, end_of_day=True)
        if desde_dt and hasta_dt and desde_dt > hasta_dt:
            raise ValidationError("La fecha 'desde' no puede ser posterior a la fecha 'hasta'.")

        return await self.dashboard_repository.get_dashboard_operativo(
            desde=desde_dt,
            hasta=hasta_dt,
            usuario_id=usuario_id
        )
