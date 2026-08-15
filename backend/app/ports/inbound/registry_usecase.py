from typing import Dict, Any, List
from datetime import datetime, timezone
from app.domain.models import Registro, REQUIRED_FIELDS_BY_TYPE
from app.ports.outbound.registry_repository import RegistryRepository
from app.ports.outbound.user_repository import UserRepository
from app.domain.exceptions import UserNotFoundError, RegistryNotFoundError, ValidationError

class RegistryUseCase:
    def __init__(self, registry_repository: RegistryRepository, user_repository: UserRepository):
        self.registry_repository = registry_repository
        self.user_repository = user_repository

    async def create_registry(self, user_id: str, data: Dict[str, Any]) -> Registro:
        user = await self.user_repository.get_by_id(user_id)
        if not user:
            raise UserNotFoundError("El usuario asociado al registro no existe.")

        # Validar campos mínimos requeridos según el tipo de usuario
        required_fields = REQUIRED_FIELDS_BY_TYPE.get(user.tipo, set())
        missing_fields = required_fields - set(data.keys())
        if missing_fields:
            raise ValidationError(
                f"Faltan campos obligatorios para el tipo '{user.tipo.value}': {', '.join(missing_fields)}"
            )

        # Crear el registro (Pydantic capturará todos los campos extras gracias a ConfigDict(extra="allow"))
        fecha_actual = datetime.now(timezone.utc)
        data.pop("fecha_registro", None)  # Forzar fecha del servidor
        
        new_registry = Registro(
            usuario_id=user_id,
            fecha_registro=fecha_actual,
            **data
        )
        return await self.registry_repository.create(new_registry)

    async def create_registries(self, registries_data: List[Dict[str, Any]], default_user_id: str) -> List[Registro]:
        created_registries = []
        for data in registries_data:
            user_id = data.pop("usuario_id", default_user_id)
            registry = await self.create_registry(user_id, data)
            created_registries.append(registry)
        return created_registries

    async def delete_registries_by_ids(self, ids: List[str]) -> int:
        return await self.registry_repository.delete_by_ids(ids)

    async def get_registry_by_user_id(self, user_id: str) -> Registro:
        registry = await self.registry_repository.get_by_user_id(user_id)
        if not registry:
            raise RegistryNotFoundError("No se encontró ningún registro para este usuario.")
        return registry

    async def update_registry(self, user_id: str, data: Dict[str, Any]) -> Registro:
        user = await self.user_repository.get_by_id(user_id)
        if not user:
            raise UserNotFoundError("El usuario asociado al registro no existe.")

        existing_registry = await self.registry_repository.get_by_user_id(user_id)
        if not existing_registry:
            raise RegistryNotFoundError("No existe un registro previo para este usuario. Debe crearlo primero.")

        # Validar que los campos actualizados contengan los requeridos (o mantener los que ya estaban)
        # Unimos los datos existentes con los nuevos para la validación de campos requeridos
        merged_data = {**existing_registry.model_extra, **data}
        # También incluir campos base del modelo si se hubieran guardado allí
        # (aunque en Registro el único campo base es usuario_id, por lo que todo lo demás queda en model_extra)
        
        required_fields = REQUIRED_FIELDS_BY_TYPE.get(user.tipo, set())
        missing_fields = required_fields - set(merged_data.keys())
        if missing_fields:
            raise ValidationError(
                f"La actualización elimina campos obligatorios para el tipo '{user.tipo.value}': {', '.join(missing_fields)}"
            )

        # Actualizar datos dinámicos
        updated_registry = Registro(id=existing_registry.id, usuario_id=user_id, **merged_data)
        return await self.registry_repository.update(updated_registry)
