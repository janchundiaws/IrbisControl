from typing import Optional, List
from datetime import datetime, timezone
from app.domain.models import PLC
from app.ports.outbound.plc_repository import PLCRepository
from app.ports.outbound.type_repository import TypeRepository
from app.domain.exceptions import PLCNotFoundError, TypeNotFoundError

class PLCUseCase:
    def __init__(self, plc_repository: PLCRepository, type_repository: TypeRepository):
        self.plc_repository = plc_repository
        self.type_repository = type_repository

    async def create_plc(
        self,
        tipo_id: str,
        nombre: str,
        ubicacion: str,
        observacion: Optional[str] = None
    ) -> PLC:
        tipo = await self.type_repository.get_by_id(tipo_id)
        if not tipo:
            raise TypeNotFoundError(f"El tipo con id '{tipo_id}' asociado al PLC no existe.")

        fecha_creacion = datetime.now(timezone.utc)
        new_plc = PLC(
            tipo_id=tipo_id,
            nombre=nombre,
            ubicacion=ubicacion,
            observacion=observacion,
            fecha_creacion=fecha_creacion
        )
        return await self.plc_repository.create(new_plc)

    async def get_plc_by_id(self, id: str) -> PLC:
        item = await self.plc_repository.get_by_id(id)
        if not item:
            raise PLCNotFoundError(f"No se encontró el PLC con id '{id}'.")
        return item

    async def get_plcs_by_tipo_id(self, tipo_id: str) -> List[PLC]:
        return await self.plc_repository.get_by_tipo_id(tipo_id)

    async def get_all_plcs(self) -> List[PLC]:
        return await self.plc_repository.get_all()

    async def update_plc(
        self,
        id: str,
        tipo_id: Optional[str] = None,
        nombre: Optional[str] = None,
        ubicacion: Optional[str] = None,
        observacion: Optional[str] = None
    ) -> PLC:
        existing = await self.get_plc_by_id(id)

        if tipo_id is not None and tipo_id != existing.tipo_id:
            tipo = await self.type_repository.get_by_id(tipo_id)
            if not tipo:
                raise TypeNotFoundError(f"El nuevo tipo con id '{tipo_id}' no existe.")
            existing.tipo_id = tipo_id

        if nombre is not None:
            existing.nombre = nombre
        if ubicacion is not None:
            existing.ubicacion = ubicacion
        if observacion is not None:
            existing.observacion = observacion

        return await self.plc_repository.update(existing)

    async def delete_plc(self, id: str) -> bool:
        await self.get_plc_by_id(id)
        return await self.plc_repository.delete(id)
