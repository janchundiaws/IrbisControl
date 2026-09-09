import asyncio
try:
    import pytest
except ImportError:
    class _MockPytest:
        class mark:
            @staticmethod
            def asyncio(f):
                return f
    pytest = _MockPytest()

from unittest.mock import AsyncMock, MagicMock
from app.domain.models import Usuario, UserRole, Tipo, TipoEnum, PLC, Registro
from app.domain.exceptions import UserNotFoundError, RegistryNotFoundError
from app.ports.inbound.registry_usecase import RegistryUseCase

@pytest.mark.asyncio
async def test_user_not_found():
    mock_reg_repo = AsyncMock()
    mock_plc_repo = AsyncMock()
    mock_user_repo = AsyncMock()
    mock_type_repo = AsyncMock()

    mock_user_repo.get_by_id.return_value = None

    usecase = RegistryUseCase(
        registry_repository=mock_reg_repo,
        plc_repository=mock_plc_repo,
        user_repository=mock_user_repo,
        type_repository=mock_type_repo
    )

    try:
        await usecase.get_registry_by_user_id("non_existent_id")
        assert False, "Debería haber lanzado UserNotFoundError"
    except UserNotFoundError as e:
        assert "no existe" in str(e)
    print("✓ Test 1: UserNotFoundError lanzado cuando el usuario no existe - OK")

@pytest.mark.asyncio
async def test_user_without_types():
    mock_reg_repo = AsyncMock()
    mock_plc_repo = AsyncMock()
    mock_user_repo = AsyncMock()
    mock_type_repo = AsyncMock()

    mock_user_repo.get_by_id.return_value = Usuario(
        id="user_1",
        nombre="Test",
        apellido="User",
        cedula="0999999999",
        password_hash="fakehash"
    )
    mock_type_repo.get_by_user_id.return_value = []

    usecase = RegistryUseCase(
        registry_repository=mock_reg_repo,
        plc_repository=mock_plc_repo,
        user_repository=mock_user_repo,
        type_repository=mock_type_repo
    )

    try:
        await usecase.get_registry_by_user_id("user_1")
        assert False, "Debería haber lanzado RegistryNotFoundError"
    except RegistryNotFoundError as e:
        assert "No se encontró ningún registro" in str(e)
    print("✓ Test 2: RegistryNotFoundError cuando el usuario no tiene tipos - OK")

@pytest.mark.asyncio
async def test_user_without_plcs():
    mock_reg_repo = AsyncMock()
    mock_plc_repo = AsyncMock()
    mock_user_repo = AsyncMock()
    mock_type_repo = AsyncMock()

    mock_user_repo.get_by_id.return_value = Usuario(
        id="user_1",
        nombre="Test",
        apellido="User",
        cedula="0999999999",
        password_hash="fakehash"
    )
    mock_type_repo.get_by_user_id.return_value = [
        Tipo(id="tipo_1", usuario_id="user_1", tipo=TipoEnum.INDUSTRIA, nombre="Industria 1")
    ]
    mock_plc_repo.get_by_tipo_ids.return_value = []

    usecase = RegistryUseCase(
        registry_repository=mock_reg_repo,
        plc_repository=mock_plc_repo,
        user_repository=mock_user_repo,
        type_repository=mock_type_repo
    )

    try:
        await usecase.get_registry_by_user_id("user_1")
        assert False, "Debería haber lanzado RegistryNotFoundError"
    except RegistryNotFoundError as e:
        assert "No se encontró ningún registro" in str(e)
    print("✓ Test 3: RegistryNotFoundError cuando el tipo no tiene PLCs - OK")

@pytest.mark.asyncio
async def test_full_chain_success():
    mock_reg_repo = AsyncMock()
    mock_plc_repo = AsyncMock()
    mock_user_repo = AsyncMock()
    mock_type_repo = AsyncMock()

    # 1. Usuario
    user = Usuario(
        id="user_1",
        nombre="William",
        apellido="Anchundia",
        cedula="1234567890",
        password_hash="hash123"
    )
    mock_user_repo.get_by_id.return_value = user

    # 2. Tipos del Usuario
    tipos = [
        Tipo(id="tipo_1", usuario_id="user_1", tipo=TipoEnum.BARCO, nombre="Barco Alfa"),
        Tipo(id="tipo_2", usuario_id="user_1", tipo=TipoEnum.INDUSTRIA, nombre="Planta Norte")
    ]
    mock_type_repo.get_by_user_id.return_value = tipos

    # 3. PLCs asociados a los tipos
    plcs = [
        PLC(id="plc_1", tipo_id="tipo_1", nombre="PLC Alfa 1", ubicacion="Muelle 1"),
        PLC(id="plc_2", tipo_id="tipo_2", nombre="PLC Motor 2", ubicacion="Nave 3")
    ]
    mock_plc_repo.get_by_tipo_ids.return_value = plcs

    # 4. Registros asociados a los PLCs
    reg1 = Registro(id="reg_1", plc_id="plc_1", temperatura=24.5, presion=101.3)
    reg2 = Registro(id="reg_2", plc_id="plc_2", voltaje=220.0, amperaje=15.2)
    mock_reg_repo.get_by_plc_ids.return_value = [reg1, reg2]

    usecase = RegistryUseCase(
        registry_repository=mock_reg_repo,
        plc_repository=mock_plc_repo,
        user_repository=mock_user_repo,
        type_repository=mock_type_repo
    )

    registries = await usecase.get_registry_by_user_id("user_1")

    # Aserciones
    assert len(registries) == 2
    assert registries[0].id == "reg_1"
    assert registries[0].plc_id == "plc_1"
    assert registries[1].id == "reg_2"
    assert registries[1].plc_id == "plc_2"

    # Verificar enriquecimiento con tipo y plc
    assert registries[0].plc == {"nombre": "PLC Alfa 1"}
    assert registries[0].tipo == {"tipo": "barco", "nombre": "Barco Alfa"}
    assert registries[1].plc == {"nombre": "PLC Motor 2"}
    assert registries[1].tipo == {"tipo": "industria", "nombre": "Planta Norte"}

    # Verificar llamadas con parámetros exactos
    mock_user_repo.get_by_id.assert_awaited_once_with("user_1")
    mock_type_repo.get_by_user_id.assert_awaited_once_with("user_1")
    mock_plc_repo.get_by_tipo_ids.assert_awaited_once_with(["tipo_1", "tipo_2"])
    mock_reg_repo.get_by_plc_ids.assert_awaited_once_with(["plc_1", "plc_2"])

    print("✓ Test 4: Cadena completa Usuario -> Tipo -> PLC -> Registro con enriquecimiento (tipo, plc) - OK")

@pytest.mark.asyncio
async def test_get_registries_by_plc_enrichment():
    mock_reg_repo = AsyncMock()
    mock_plc_repo = AsyncMock()
    mock_type_repo = AsyncMock()

    # PLC y Tipo
    plc = PLC(id="plc_100", tipo_id="tipo_200", nombre="PLC Termico", ubicacion="Sala 1")
    tipo = Tipo(id="tipo_200", usuario_id="user_50", tipo=TipoEnum.CAMARONERA, nombre="Camaronera Sur")
    reg = Registro(id="reg_100", plc_id="plc_100", oxigeno=6.8, ph=7.4)

    mock_reg_repo.get_by_plc_id.return_value = [reg]
    mock_plc_repo.get_by_id.return_value = plc
    mock_type_repo.get_by_id.return_value = tipo

    usecase = RegistryUseCase(
        registry_repository=mock_reg_repo,
        plc_repository=mock_plc_repo,
        type_repository=mock_type_repo
    )

    registries = await usecase.get_registries_by_plc_id("plc_100")

    assert len(registries) == 1
    assert registries[0].id == "reg_100"
    assert registries[0].plc_id == "plc_100"
    assert registries[0].plc == {"nombre": "PLC Termico"}
    assert registries[0].tipo == {"tipo": "camaronera", "nombre": "Camaronera Sur"}

    print("✓ Test 5: Enriquecimiento en get_registries_by_plc_id (tipo, plc) - OK")

async def main():
    print("--- Iniciando Pruebas de Cadena Relacional y Enriquecimiento ---")
    await test_user_not_found()
    await test_user_without_types()
    await test_user_without_plcs()
    await test_full_chain_success()
    await test_get_registries_by_plc_enrichment()
    print("--- ¡Todos los tests pasaron exitosamente! ---")

if __name__ == "__main__":
    asyncio.run(main())
