from typing import Dict, Any, List, Union, Optional
from datetime import datetime, timezone
from zoneinfo import ZoneInfo
from app.domain.models import Registro, EnvioRegistro
from app.ports.outbound.registry_repository import RegistryRepository
from app.ports.outbound.plc_repository import PLCRepository
from app.ports.outbound.type_repository import TypeRepository
from app.ports.outbound.user_repository import UserRepository
from app.domain.exceptions import RegistryNotFoundError, ValidationError, PLCNotFoundError, UserNotFoundError

ECUADOR_TZ = ZoneInfo("America/Guayaquil")

class RegistryUseCase:
    def __init__(
        self, 
        registry_repository: RegistryRepository, 
        plc_repository: PLCRepository,
        user_repository: Optional[UserRepository] = None,
        type_repository: Optional[TypeRepository] = None
    ):
        self.registry_repository = registry_repository
        self.plc_repository = plc_repository
        self.user_repository = user_repository
        self.type_repository = type_repository

    async def create_registry(self, data: Dict[str, Any]) -> Registro:
        # Extraer id del PLC (plc_id)
        plc_id = data.get("plc_id")
        if not plc_id:
            raise ValidationError("Cada registro debe estar relacionado a un id de PLC ('plc_id').")

        plc_id = str(plc_id)
        plc = await self.plc_repository.get_by_id(plc_id)
        if not plc:
            raise PLCNotFoundError(f"El PLC con id '{plc_id}' no existe.")

        # Forzar fecha del servidor en zona horaria de Ecuador y normalizar campo plc_id
        fecha_actual = datetime.now(ECUADOR_TZ)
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

    async def record_envio(
        self,
        plc_id: str,
        cantidad_registros: int,
        fecha_envio: Optional[Union[datetime, str]] = None
    ) -> EnvioRegistro:
        fecha_creacion = datetime.now(ECUADOR_TZ)
        if fecha_envio is None:
            fecha_envio_final = fecha_creacion
        elif isinstance(fecha_envio, datetime):
            fecha_envio_final = fecha_envio.astimezone(ECUADOR_TZ) if fecha_envio.tzinfo else fecha_envio.replace(tzinfo=ECUADOR_TZ)
        elif isinstance(fecha_envio, str):
            val_clean = fecha_envio.strip()
            try:
                dt_p = datetime.fromisoformat(val_clean.replace("Z", "+00:00"))
                if dt_p.tzinfo is None:
                    dt_p = dt_p.replace(tzinfo=ECUADOR_TZ)
                fecha_envio_final = dt_p.astimezone(ECUADOR_TZ)
            except Exception:
                try:
                    fecha_envio_final = datetime.strptime(val_clean, "%Y-%m-%d %H:%M:%S").replace(tzinfo=ECUADOR_TZ)
                except Exception:
                    fecha_envio_final = val_clean
        else:
            fecha_envio_final = fecha_creacion

        envio = EnvioRegistro(
            fecha_envio=fecha_envio_final,
            cantidad_registros=cantidad_registros,
            fecha_creacion=fecha_creacion,
            plc_id=plc_id
        )
        return await self.registry_repository.create_envio(envio)

    async def delete_registries_by_ids(self, ids: List[str]) -> int:
        return await self.registry_repository.delete_by_ids(ids)

    async def get_registries_by_plc_id(self, plc_id: str) -> List[Registro]:
        registries = await self.registry_repository.get_by_plc_id(plc_id)
        if not registries:
            raise RegistryNotFoundError(f"No se encontró ningún registro para el PLC '{plc_id}'.")

        plc_dict = None
        tipo_dict = None
        if self.plc_repository:
            plc = await self.plc_repository.get_by_id(plc_id)
            if plc:
                plc_dict = {"nombre": plc.nombre}
                if plc.tipo_id and self.type_repository:
                    t = await self.type_repository.get_by_id(plc.tipo_id)
                    if t:
                        tipo_dict = {
                            "tipo": t.tipo.value if hasattr(t.tipo, "value") else str(t.tipo),
                            "nombre": t.nombre
                        }

        for reg in registries:
            reg.plc = plc_dict
            reg.tipo = tipo_dict

        return registries

    async def get_registry_by_user_id(self, user_id: str) -> List[Registro]:
        # 1. Validar existencia del usuario
        if self.user_repository:
            user = await self.user_repository.get_by_id(user_id)
            if not user:
                raise UserNotFoundError(f"El usuario con id '{user_id}' no existe.")

        # 2. Resolver Usuario -> Tipo
        if not self.type_repository:
            registries = await self.registry_repository.get_by_user_id(user_id)
            if not registries:
                raise RegistryNotFoundError("No se encontró ningún registro para este usuario.")
            return registries

        tipos = await self.type_repository.get_by_user_id(user_id)
        if not tipos:
            raise RegistryNotFoundError("No se encontró ningún registro para este usuario.")

        tipo_ids = [t.id for t in tipos if t.id]
        if not tipo_ids:
            raise RegistryNotFoundError("No se encontró ningún registro para este usuario.")

        # 3. Resolver Tipo -> PLC
        plcs = await self.plc_repository.get_by_tipo_ids(tipo_ids)
        if not plcs:
            raise RegistryNotFoundError("No se encontró ningún registro para este usuario.")

        plc_ids = [p.id for p in plcs if p.id]
        if not plc_ids:
            raise RegistryNotFoundError("No se encontró ningún registro para este usuario.")

        # 4. Resolver PLC -> Registro
        registries = await self.registry_repository.get_by_plc_ids(plc_ids)
        if not registries:
            raise RegistryNotFoundError("No se encontró ningún registro para este usuario.")

        # 5. Enriquecer cada registro con tipo y plc
        tipo_map = {str(t.id): t for t in tipos if t.id}
        plc_map = {str(p.id): p for p in plcs if p.id}

        for reg in registries:
            p = plc_map.get(str(reg.plc_id))
            if p:
                reg.plc = {"nombre": p.nombre}
                t = tipo_map.get(str(p.tipo_id))
                if t:
                    reg.tipo = {
                        "tipo": t.tipo.value if hasattr(t.tipo, "value") else str(t.tipo),
                        "nombre": t.nombre
                    }
                else:
                    reg.tipo = None
            else:
                reg.plc = None
                reg.tipo = None

        return registries

    async def update_registry(self, user_id: str, data: Dict[str, Any]) -> Registro:
        if self.user_repository:
            user = await self.user_repository.get_by_id(user_id)
            if not user:
                raise UserNotFoundError("El usuario asociado al registro no existe.")

        registries = await self.get_registry_by_user_id(user_id)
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
