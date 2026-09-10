from typing import Optional, Any, Dict
from fastapi import Request
from strawberry.fastapi import BaseContext
from app.core.security import decode_access_token
from app.adapters.inbound.dependencies import user_repository, get_dashboard_usecase
from app.domain.models import Usuario

class GraphQLContext(BaseContext):
    def __init__(
        self,
        request: Optional[Request] = None,
        current_user: Optional[Usuario] = None,
        dashboard_usecase: Any = None
    ):
        super().__init__()
        self.request = request
        self.current_user = current_user
        self.dashboard_usecase = dashboard_usecase

    def __getitem__(self, key: str) -> Any:
        return getattr(self, key)

    def get(self, key: str, default: Any = None) -> Any:
        return getattr(self, key, default)

async def get_graphql_context(request: Request) -> GraphQLContext:
    current_user: Optional[Usuario] = None
    auth_header = request.headers.get("Authorization")
    if auth_header and auth_header.startswith("Bearer "):
        token = auth_header.split(" ", 1)[1].strip()
        payload = decode_access_token(token)
        if payload and "sub" in payload:
            try:
                current_user = await user_repository.get_by_id(payload["sub"])
            except Exception:
                current_user = None

    return GraphQLContext(
        request=request,
        current_user=current_user,
        dashboard_usecase=get_dashboard_usecase()
    )
