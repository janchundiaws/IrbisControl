import asyncio
import json
from app.adapters.inbound.graphql.schema import schema
from app.adapters.inbound.graphql.context import GraphQLContext
from app.adapters.inbound.dependencies import get_dashboard_usecase
from app.main import app

def test_routes():
    route_paths = [route.path for route in app.routes]
    assert "/api/graphql" in route_paths or any("/api/graphql" in p for p in route_paths), "Ruta /api/graphql no encontrada en app"
    print("✓ Rutas en FastAPI OK - /api/graphql registrado exitosamente")

async def test_dashboard_ventas_graphql_query():
    query = """
    query {
      dashboardVentas(
        desde: "2026-01-01"
        hasta: "2026-09-05"
      ) {
        kpis {
          ventas
          clientes
          ticketPromedio
        }

        ventasPorMes {
          mes
          total
        }

        ventasPorCategoria {
          categoria
          total
        }
      }
    }
    """
    context = GraphQLContext(
        request=None,
        current_user=None,
        dashboard_usecase=get_dashboard_usecase()
    )
    result = await schema.execute(query, context_value=context)
    assert not result.errors, f"Errores en GraphQL: {result.errors}"
    assert result.data is not None
    data = result.data.get("dashboardVentas", {})

    # Verificar kpis
    assert "kpis" in data, "Falta kpis en dashboardVentas"
    kpis = data["kpis"]
    assert "ventas" in kpis and isinstance(kpis["ventas"], (int, float))
    assert "clientes" in kpis and isinstance(kpis["clientes"], int)
    assert "ticketPromedio" in kpis and isinstance(kpis["ticketPromedio"], (int, float))

    # Verificar ventasPorMes
    assert "ventasPorMes" in data and isinstance(data["ventasPorMes"], list)
    assert len(data["ventasPorMes"]) > 0
    primer_mes = data["ventasPorMes"][0]
    assert "mes" in primer_mes and "total" in primer_mes

    # Verificar ventasPorCategoria
    assert "ventasPorCategoria" in data and isinstance(data["ventasPorCategoria"], list)
    assert len(data["ventasPorCategoria"]) > 0
    primera_cat = data["ventasPorCategoria"][0]
    assert "categoria" in primera_cat and "total" in primera_cat

    print("✓ GraphQL Schema OK - Query dashboardVentas ejecutada con éxito:")
    print(json.dumps(result.data, indent=2))

async def test_dashboard_operativo_graphql_query():
    query = """
    query {
      dashboardOperativo(
        desde: "2026-01-01"
        hasta: "2026-09-05"
      ) {
        horasOperacion
        eficienciaGeneral
        consumoEnergeticoKwh
        alertasTotales
        dispositivosActivos
      }
    }
    """
    context = GraphQLContext(
        request=None,
        current_user=None,
        dashboard_usecase=get_dashboard_usecase()
    )
    result = await schema.execute(query, context_value=context)
    assert not result.errors, f"Errores en GraphQL: {result.errors}"
    assert result.data is not None
    assert "dashboardOperativo" in result.data
    print("✓ GraphQL Schema OK - Query dashboardOperativo ejecutada con éxito")

async def test_dashboard_control_graphql_query():
    query = """
    query {
      dashboardControl(desde: "2026-01-01", hasta: "2026-09-05", tipo: "barco") {
        kpis {
          horasOperacion
          plcsActivos
          totalRegistros
        }
        distribucionPorTipo {
          tipo
          totalPlcs
          porcentaje
        }
        plcs {
          nombre
          ubicacion
          tipo
          totalRegistros
          fechaRegistro
          ultimaSenal
          fecha_registro
          ultima_senal
        }
      }
    }
    """
    context = GraphQLContext(
        request=None,
        current_user=None,
        dashboard_usecase=get_dashboard_usecase()
    )
    result = await schema.execute(query, context_value=context)
    assert not result.errors, f"Errores en GraphQL: {result.errors}"
    assert result.data is not None
    assert "dashboardControl" in result.data
    data = result.data["dashboardControl"]
    assert "plcs" in data
    assert len(data["plcs"]) > 0
    first_plc = data["plcs"][0]
    assert "nombre" in first_plc
    assert "tipo" in first_plc
    assert "ubicacion" in first_plc
    assert "fechaRegistro" in first_plc
    assert first_plc["fechaRegistro"] is not None
    print("✓ GraphQL Schema OK - Query dashboardControl ejecutada con éxito:")
    print(json.dumps(result.data, indent=2))

async def main():
    print("Iniciando pruebas de verificación GraphQL...")
    test_routes()
    await test_dashboard_ventas_graphql_query()
    await test_dashboard_operativo_graphql_query()
    await test_dashboard_control_graphql_query()
    print("\n¡Todas las pruebas pasaron satisfactoriamente!")

if __name__ == "__main__":
    asyncio.run(main())
