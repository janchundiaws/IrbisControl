from abc import ABC, abstractmethod
from typing import Optional
from app.domain.models import Usuario

class UserRepository(ABC):
    @abstractmethod
    async def get_by_id(self, user_id: str) -> Optional[Usuario]:
        pass

    @abstractmethod
    async def get_by_cedula(self, cedula: str) -> Optional[Usuario]:
        pass

    @abstractmethod
    async def create(self, user: Usuario) -> Usuario:
        pass

    @abstractmethod
    async def get_all(self) -> list[Usuario]:
        pass

    @abstractmethod
    async def update(self, user: Usuario) -> Usuario:
        pass
