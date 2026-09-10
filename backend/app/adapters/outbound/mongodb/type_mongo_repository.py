from bson import ObjectId
from typing import Optional, List
from app.domain.models import Tipo
from app.ports.outbound.type_repository import TypeRepository
from app.adapters.outbound.mongodb.connection import MongoDBConnection

class TypeMongoRepository(TypeRepository):
    @property
    def collection(self):
        return MongoDBConnection.get_db()["types"]

    def _to_entity(self, doc: dict) -> Tipo:
        doc_id = str(doc.pop("_id"))
        return Tipo(id=doc_id, **doc)

    async def get_by_id(self, id: str) -> Optional[Tipo]:
        try:
            oid = ObjectId(id)
        except Exception:
            return None
        doc = await self.collection.find_one({"_id": oid})
        return self._to_entity(doc) if doc else None

    async def get_by_user_id(self, user_id: str) -> List[Tipo]:
        cursor = self.collection.find({"usuario_id": user_id})
        docs = await cursor.to_list(length=1000)
        return [self._to_entity(doc) for doc in docs] if docs else []

    async def get_all(self) -> List[Tipo]:
        cursor = self.collection.find()
        docs = await cursor.to_list(length=1000)
        return [self._to_entity(doc) for doc in docs] if docs else []

    async def create(self, tipo: Tipo) -> Tipo:
        tipo_dict = tipo.model_dump(exclude={"id"})
        result = await self.collection.insert_one(tipo_dict)
        tipo.id = str(result.inserted_id)
        return tipo

    async def update(self, tipo: Tipo) -> Tipo:
        if not tipo.id:
            raise ValueError("No se puede actualizar un tipo sin ID.")
        tipo_dict = tipo.model_dump(exclude={"id"})
        await self.collection.replace_one(
            {"_id": ObjectId(tipo.id)},
            tipo_dict
        )
        return tipo

    async def delete(self, id: str) -> bool:
        try:
            oid = ObjectId(id)
        except Exception:
            return False
        result = await self.collection.delete_one({"_id": oid})
        return result.deleted_count > 0
