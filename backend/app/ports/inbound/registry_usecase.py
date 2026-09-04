from typing import Dict, Any, List, Union, Optional
from datetime import datetime, timezone
from app.domain.models import Registro
from app.ports.outbound.registry_repository import RegistryRepository
from app.ports.outbound.plc_repository import PLCRepository
from app.ports.outbound.user_repository import UserRepository
from app.domain.exceptions import RegistryNotFoundError, ValidationError, PLCNotFoundError, UserNotFoundError

class RegistryUseCase:
    def __init__(
        self, 
        registry_repository: RegistryRepository, 
        plc_repository: PLCRepository,
        user_repository: Optional[UserRepository] = None
    ):
        self.registry_repository = registry_repository
        self.plc_repository = plc_repository
        self.user_repository = user_repository

    async def create_registry(self, data: Dict[str, Any]) -> Registro:
        # Extraer id del PLC (plc_id)
        plc_id = data.get("plc_id")
        if not plc_id:
            raise ValidationError("Cada registro debe estar relacionado a un id de PLC ('plc_id').")

        plc_id = str(plc_id)
        plc = await self.plc_repository.get_by_id(plc_id)
        if not plc:
            raise PLCNotFoundError(f"El PLC con id '{plc_id}' no existe.")

        # Forzar fecha del servidor y normalizar campo plc_id
        fecha_actual = datetime.now(timezone.utc)
        data.pop("fecha_registro", None)

        new_registry = Registro(
            fecha_registro=fecha_actual,
            **data
        )
        return await self.registry_repository.create(new_registry)

    async def create_registries(self, registries_data: Union[List[Dict[str, Any]], Dict[str, Any]]) -> List[Registro]:
        if isinstance(registries_data, dict):
            registries_data = [registries_data]

        created_registries = []
        for item in registries_data:
            data = dict(item)
            registry = await self.create_registry(data)
            created_registries.append(registry)
        return created_registries

    async def delete_registries_by_ids(self, ids: List[str]) -> int:
        return await self.registry_repository.delete_by_ids(ids)

    async def get_registries_by_plc_id(self, plc_id: str) -> List[Registro]:
        registries = await self.registry_repository.get_by_plc_id(plc_id)
        if not registries:
            raise RegistryNotFoundError(f"No se encontró ningún registro para el PLC '{plc_id}'.")
        return registries

    async def get_registry_by_user_id(self, user_id: str) -> List[Registro]:
        registries = await self.registry_repository.get_by_user_id(user_id)
        if not registries:
            raise RegistryNotFoundError("No se encontró ningún registro para este usuario.")
        return registries

    async def update_registry(self, user_id: str, data: Dict[str, Any]) -> Registro:
        if self.user_repository:
            user = await self.user_repository.get_by_id(user_id)
            if not user:
                raise UserNotFoundError("El usuario asociado al registro no existe.")

        registries = await self.registry_repository.get_by_user_id(user_id)
        if not registries:
            raise RegistryNotFoundError("No existe un registro previo para este usuario. Debe crearlo primero.")

        registry_id = data.pop("id", None)
        existing_registry = None
        if registry_id:
            existing_registry = next((r for r in registries if r.id == registry_id), None)
        
        if not existing_registry:
            existing_registry = registries[-1]

        merged_data = {**existing_registry.model_extra, **data}
        plc_id = merged_data.get("plc_id") or getattr(existing_registry, "plc_id", None) or "general"
        updated_registry = Registro(id=existing_registry.id, plc_id=str(plc_id), usuario_id=user_id, **merged_data)
        return await self.registry_repository.update(updated_registry)
