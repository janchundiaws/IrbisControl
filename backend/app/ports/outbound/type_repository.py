from abc import ABC, abstractmethod
from typing import Optional, List
from app.domain.models import Tipo

class TypeRepository(ABC):
    @abstractmethod
    async def get_by_id(self, id: str) -> Optional[Tipo]:
        pass

    @abstractmethod
    async def get_by_user_id(self, user_id: str) -> List[Tipo]:
        pass

    @abstractmethod
    async def get_all(self) -> List[Tipo]:
        pass

    @abstractmethod
    async def create(self, tipo: Tipo) -> Tipo:
        pass

    @abstractmethod
    async def update(self, tipo: Tipo) -> Tipo:
        pass

    @abstractmethod
    async def delete(self, id: str) -> bool:
        pass
