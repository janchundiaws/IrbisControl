from typing import Dict, Any, Optional
from app.domain.models import Configuracion
from app.ports.outbound.config_repository import ConfigRepository

class ConfigUseCase:
    def __init__(self, config_repository: ConfigRepository):
        self.config_repository = config_repository

    async def get_config_by_user_id(self, user_id: str) -> Configuracion:
        config = await self.config_repository.get_by_user_id(user_id)
        if not config:
            # Crear configuración por defecto si no existe
            default_config = Configuracion(usuario_id=user_id)
            return await self.config_repository.create(default_config)
        return config

    async def update_config(
        self,
        user_id: str,
        reporte_1: Optional[Dict[str, Any]] = None,
        reporte_2: Optional[Dict[str, Any]] = None,
        reporte_3: Optional[Dict[str, Any]] = None
    ) -> Configuracion:
        config = await self.config_repository.get_by_user_id(user_id)
        if not config:
            config = Configuracion(
                usuario_id=user_id,
                reporte_1=reporte_1 or {},
                reporte_2=reporte_2 or {},
                reporte_3=reporte_3 or {}
            )
            return await self.config_repository.create(config)

        if reporte_1 is not None:
            config.reporte_1 = reporte_1
        if reporte_2 is not None:
            config.reporte_2 = reporte_2
        if reporte_3 is not None:
            config.reporte_3 = reporte_3

        return await self.config_repository.update(config)
