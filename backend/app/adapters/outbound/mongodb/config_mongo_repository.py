from bson import ObjectId
from typing import Optional
from app.domain.models import Configuracion
from app.ports.outbound.config_repository import ConfigRepository
from app.adapters.outbound.mongodb.connection import MongoDBConnection

class ConfigMongoRepository(ConfigRepository):
    @property
    def collection(self):
        return MongoDBConnection.get_db()["configurations"]

    def _to_entity(self, doc: dict) -> Configuracion:
        doc_id = str(doc.pop("_id"))
        return Configuracion(id=doc_id, **doc)

    async def get_by_user_id(self, user_id: str) -> Optional[Configuracion]:
        doc = await self.collection.find_one({"usuario_id": user_id})
        return self._to_entity(doc) if doc else None

    async def create(self, config: Configuracion) -> Configuracion:
        config_dict = config.model_dump(exclude={"id"})
        result = await self.collection.insert_one(config_dict)
        config.id = str(result.inserted_id)
        return config

    async def update(self, config: Configuracion) -> Configuracion:
        if not config.id:
            raise ValueError("No se puede actualizar una configuración sin ID.")
        
        config_dict = config.model_dump(exclude={"id"})
        await self.collection.replace_one({"_id": ObjectId(config.id)}, config_dict)
        return config
