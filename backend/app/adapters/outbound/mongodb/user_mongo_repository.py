from bson import ObjectId
from typing import Optional
from app.domain.models import Usuario
from app.ports.outbound.user_repository import UserRepository
from app.adapters.outbound.mongodb.connection import MongoDBConnection

class UserMongoRepository(UserRepository):
    @property
    def collection(self):
        return MongoDBConnection.get_db()["users"]

    def _to_entity(self, doc: dict) -> Usuario:
        # Convertir _id de MongoDB a campo id de dominio (string)
        doc_id = str(doc.pop("_id"))
        return Usuario(id=doc_id, **doc)

    async def get_by_id(self, user_id: str) -> Optional[Usuario]:
        try:
            oid = ObjectId(user_id)
        except Exception:
            return None
        doc = await self.collection.find_one({"_id": oid})
        return self._to_entity(doc) if doc else None

    async def get_by_cedula(self, cedula: str) -> Optional[Usuario]:
        doc = await self.collection.find_one({"cedula": cedula})
        return self._to_entity(doc) if doc else None

    async def create(self, user: Usuario) -> Usuario:
        user_dict = user.model_dump(exclude={"id"})
        result = await self.collection.insert_one(user_dict)
        user.id = str(result.inserted_id)
        return user

    async def get_all(self) -> list[Usuario]:
        cursor = self.collection.find()
        docs = await cursor.to_list(length=1000)
        return [self._to_entity(doc) for doc in docs]

    async def update(self, user: Usuario) -> Usuario:
        user_dict = user.model_dump(exclude={"id"})
        await self.collection.replace_one(
            {"_id": ObjectId(user.id)},
            user_dict
        )
        return user
