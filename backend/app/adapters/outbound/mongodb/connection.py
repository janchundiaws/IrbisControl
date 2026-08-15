from motor.motor_asyncio import AsyncIOMotorClient
from app.core.config import settings

class MongoDBConnection:
    client: AsyncIOMotorClient = None
    db = None

    @classmethod
    async def connect(cls):
        if cls.client is None:
            cls.client = AsyncIOMotorClient(settings.MONGODB_URI)
            # Extrae el nombre de la BD desde la URI o usa uno por defecto
            try:
                db_name = settings.MONGODB_URI.split("/")[-1].split("?")[0]
                if not db_name:
                    db_name = "irbis_db"
            except Exception:
                db_name = "irbis_db"
            cls.db = cls.client[db_name]
            print(f"Conexión establecida con MongoDB: {db_name}")

    @classmethod
    async def disconnect(cls):
        if cls.client is not None:
            cls.client.close()
            cls.client = None
            cls.db = None
            print("Conexión cerrada con MongoDB")

    @classmethod
    def get_db(cls):
        if cls.db is None:
            raise RuntimeError("Base de datos no inicializada. Llame a connect() primero.")
        return cls.db
