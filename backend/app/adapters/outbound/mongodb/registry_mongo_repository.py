from bson import ObjectId
from typing import Optional
from app.domain.models import Registro, EnvioRegistro
from app.ports.outbound.registry_repository import RegistryRepository
from app.adapters.outbound.mongodb.connection import MongoDBConnection

class RegistryMongoRepository(RegistryRepository):
    @property
    def collection(self):
        return MongoDBConnection.get_db()["registries"]

    @property
    def envios_collection(self):
        return MongoDBConnection.get_db()["EnviosRegistros"]

    def _to_entity(self, doc: dict) -> Registro:
        doc_id = str(doc.pop("_id"))
        return Registro(id=doc_id, **doc)

    async def get_by_plc_id(self, plc_id: str) -> Optional[list[Registro]]:
        cursor = self.collection.find({"plc_id": plc_id})
        docs = await cursor.to_list(length=1000)
        return [self._to_entity(doc) for doc in docs] if docs else []

    async def get_by_plc_ids(self, plc_ids: list[str]) -> list[Registro]:
        if not plc_ids:
            return []
        cursor = self.collection.find({"plc_id": {"$in": plc_ids}}).sort("fecha_registro", -1)
        docs = await cursor.to_list(length=10000)
        return [self._to_entity(doc) for doc in docs] if docs else []

    async def get_by_user_id(self, user_id: str) -> Optional[list[Registro]]:
        cursor = self.collection.find({"usuario_id": user_id})
        docs = await cursor.to_list(length=100)
        return [self._to_entity(doc) for doc in docs] if docs else []

    async def create(self, registry: Registro) -> Registro:
        # model_dump() incluye tanto campos declarados como dinámicos (extra)
        registry_dict = registry.model_dump(exclude={"id"})
        result = await self.collection.insert_one(registry_dict)
        registry.id = str(result.inserted_id)
        return registry

    async def update(self, registry: Registro) -> Registro:
        if not registry.id:
            raise ValueError("No se puede actualizar un registro sin ID.")
        
        registry_dict = registry.model_dump(exclude={"id"})
        await self.collection.replace_one({"_id": ObjectId(registry.id)}, registry_dict)
        return registry

    async def delete_by_ids(self, ids: list[str]) -> int:
        object_ids = [ObjectId(id_str) for id_str in ids if ObjectId.is_valid(id_str)]
        if not object_ids:
            return 0
        result = await self.collection.delete_many({"_id": {"$in": object_ids}})
        return result.deleted_count

    async def create_envio(self, envio: EnvioRegistro) -> EnvioRegistro:
        envio_dict = envio.model_dump(exclude={"id"})
        result = await self.envios_collection.insert_one(envio_dict)
        envio.id = str(result.inserted_id)
        return envio

