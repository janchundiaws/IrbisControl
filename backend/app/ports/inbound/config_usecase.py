from typing import Dict, Any, Optional, Union
from app.domain.models import Configuracion
from app.ports.outbound.config_repository import ConfigRepository

class ConfigUseCase:
    def __init__(self, config_repository: ConfigRepository):
        self.config_repository = config_repository

    async def get_config(self) -> Configuracion:
        config = await self.config_repository.get_config()
        if not config:
            # Crear configuración por defecto si no existe
            default_config = Configuracion()
            return await self.config_repository.create(default_config)
        return config

    async def update_config(
        self,
        reporte_1: Optional[Dict[str, Any]] = None,
        reporte_2: Optional[Dict[str, Any]] = None,
        reporte_3: Optional[Dict[str, Any]] = None,
        cantidad_horas: Optional[Union[int, float]] = None
    ) -> Configuracion:
        config = await self.config_repository.get_config()
        if not config:
            config = Configuracion(
                reporte_1=reporte_1 or {},
                reporte_2=reporte_2 or {},
                reporte_3=reporte_3 or {},
                cantidad_horas=cantidad_horas if cantidad_horas is not None else 0
            )
            return await self.config_repository.create(config)

        if reporte_1 is not None:
            config.reporte_1 = reporte_1
        if reporte_2 is not None:
            config.reporte_2 = reporte_2
        if reporte_3 is not None:
            config.reporte_3 = reporte_3
        if cantidad_horas is not None:
            config.cantidad_horas = cantidad_horas

        return await self.config_repository.update(config)
