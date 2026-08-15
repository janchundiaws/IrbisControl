from abc import ABC, abstractmethod
from typing import Optional
from app.domain.models import Configuracion

class ConfigRepository(ABC):
    @abstractmethod
    async def get_by_user_id(self, user_id: str) -> Optional[Configuracion]:
        pass

    @abstractmethod
    async def create(self, config: Configuracion) -> Configuracion:
        pass

    @abstractmethod
    async def update(self, config: Configuracion) -> Configuracion:
        pass
