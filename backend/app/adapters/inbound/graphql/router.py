from strawberry.fastapi import GraphQLRouter
from app.adapters.inbound.graphql.schema import schema
from app.adapters.inbound.graphql.context import get_graphql_context

router = GraphQLRouter(
    schema=schema,
    context_getter=get_graphql_context,
    graphql_ide="graphiql"
)
