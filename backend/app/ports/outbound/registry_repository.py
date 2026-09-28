from abc import ABC, abstractmethod
from typing import Optional
from app.domain.models import Registro, EnvioRegistro

class RegistryRepository(ABC):
    @abstractmethod
    async def get_by_plc_id(self, plc_id: str) -> Optional[list[Registro]]:
        pass

    @abstractmethod
    async def get_by_plc_ids(self, plc_ids: list[str]) -> list[Registro]:
        pass

    @abstractmethod
    async def get_by_user_id(self, user_id: str) -> Optional[list[Registro]]:
        pass

    @abstractmethod
    async def create(self, registry: Registro) -> Registro:
        pass

    @abstractmethod
    async def update(self, registry: Registro) -> Registro:
        pass

    @abstractmethod
    async def delete_by_ids(self, ids: list[str]) -> int:
        pass

    @abstractmethod
    async def create_envio(self, envio: EnvioRegistro) -> EnvioRegistro:
        pass
