from abc import ABC, abstractmethod
from typing import Optional, List
from app.domain.models import PLC

class PLCRepository(ABC):
    @abstractmethod
    async def get_by_id(self, id: str) -> Optional[PLC]:
        pass

    @abstractmethod
    async def get_by_tipo_id(self, tipo_id: str) -> List[PLC]:
        pass

    @abstractmethod
    async def get_by_tipo_ids(self, tipo_ids: List[str]) -> List[PLC]:
        pass

    @abstractmethod
    async def get_all(self) -> List[PLC]:
        pass

    @abstractmethod
    async def create(self, plc: PLC) -> PLC:
        pass

    @abstractmethod
    async def update(self, plc: PLC) -> PLC:
        pass

    @abstractmethod
    async def delete(self, id: str) -> bool:
        pass
