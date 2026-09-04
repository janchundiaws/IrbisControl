from typing import Optional, List
from datetime import datetime, timezone
from app.domain.models import Tipo, TipoEnum
from app.ports.outbound.type_repository import TypeRepository
from app.ports.outbound.user_repository import UserRepository
from app.domain.exceptions import UserNotFoundError, TypeNotFoundError

class TypeUseCase:
    def __init__(self, type_repository: TypeRepository, user_repository: UserRepository):
        self.type_repository = type_repository
        self.user_repository = user_repository

    async def create_type(
        self,
        usuario_id: str,
        tipo: TipoEnum,
        nombre: str,
        observacion: Optional[str] = None
    ) -> Tipo:
        user = await self.user_repository.get_by_id(usuario_id)
        if not user:
            raise UserNotFoundError("El usuario asociado al tipo no existe.")

        fecha_creacion = datetime.now(timezone.utc)
        new_tipo = Tipo(
            usuario_id=usuario_id,
            tipo=tipo,
            nombre=nombre,
            observacion=observacion,
            fecha_creacion=fecha_creacion
        )
        return await self.type_repository.create(new_tipo)

    async def get_type_by_id(self, id: str) -> Tipo:
        item = await self.type_repository.get_by_id(id)
        if not item:
            raise TypeNotFoundError(f"No se encontró el tipo con id '{id}'.")
        return item

    async def get_types_by_user_id(self, usuario_id: str) -> List[Tipo]:
        return await self.type_repository.get_by_user_id(usuario_id)

    async def get_all_types(self) -> List[Tipo]:
        return await self.type_repository.get_all()

    async def update_type(
        self,
        id: str,
        tipo: Optional[TipoEnum] = None,
        nombre: Optional[str] = None,
        observacion: Optional[str] = None,
        usuario_id: Optional[str] = None
    ) -> Tipo:
        existing = await self.get_type_by_id(id)

        if usuario_id is not None and usuario_id != existing.usuario_id:
            user = await self.user_repository.get_by_id(usuario_id)
            if not user:
                raise UserNotFoundError("El nuevo usuario asociado no existe.")
            existing.usuario_id = usuario_id

        if tipo is not None:
            existing.tipo = tipo
        if nombre is not None:
            existing.nombre = nombre
        if observacion is not None:
            existing.observacion = observacion

        return await self.type_repository.update(existing)

    async def delete_type(self, id: str) -> bool:
        await self.get_type_by_id(id)
        return await self.type_repository.delete(id)
