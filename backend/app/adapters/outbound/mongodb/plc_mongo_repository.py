from bson import ObjectId
from typing import Optional, List
from app.domain.models import PLC
from app.ports.outbound.plc_repository import PLCRepository
from app.adapters.outbound.mongodb.connection import MongoDBConnection

class PLCMongoRepository(PLCRepository):
    @property
    def collection(self):
        return MongoDBConnection.get_db()["plcs"]

    def _to_entity(self, doc: dict) -> PLC:
        doc_id = str(doc.pop("_id"))
        return PLC(id=doc_id, **doc)

    async def get_by_id(self, id: str) -> Optional[PLC]:
        try:
            oid = ObjectId(id)
        except Exception:
            return None
        doc = await self.collection.find_one({"_id": oid})
        return self._to_entity(doc) if doc else None

    async def get_by_tipo_id(self, tipo_id: str) -> List[PLC]:
        cursor = self.collection.find({"tipo_id": tipo_id})
        docs = await cursor.to_list(length=1000)
        return [self._to_entity(doc) for doc in docs] if docs else []

    async def get_by_tipo_ids(self, tipo_ids: List[str]) -> List[PLC]:
        if not tipo_ids:
            return []
        cursor = self.collection.find({"tipo_id": {"$in": tipo_ids}})
        docs = await cursor.to_list(length=1000)
        return [self._to_entity(doc) for doc in docs] if docs else []

    async def get_all(self) -> List[PLC]:
        cursor = self.collection.find()
        docs = await cursor.to_list(length=1000)
        return [self._to_entity(doc) for doc in docs] if docs else []

    async def create(self, plc: PLC) -> PLC:
        plc_dict = plc.model_dump(exclude={"id"})
        result = await self.collection.insert_one(plc_dict)
        plc.id = str(result.inserted_id)
        return plc

    async def update(self, plc: PLC) -> PLC:
        if not plc.id:
            raise ValueError("No se puede actualizar un PLC sin ID.")
        plc_dict = plc.model_dump(exclude={"id"})
        await self.collection.replace_one(
            {"_id": ObjectId(plc.id)},
            plc_dict
        )
        return plc

    async def delete(self, id: str) -> bool:
        try:
            oid = ObjectId(id)
        except Exception:
            return False
        result = await self.collection.delete_one({"_id": oid})
        return result.deleted_count > 0
