class DomainException(Exception):
    """Clase base para todas las excepciones del dominio."""
    def __init__(self, message: str):
        super().__init__(message)
        self.message = message

class UserNotFoundError(DomainException):
    def __init__(self, message: str = "Usuario no encontrado"):
        super().__init__(message)

class UserAlreadyExistsError(DomainException):
    def __init__(self, message: str = "La cédula ya está registrada"):
        super().__init__(message)

class InvalidCredentialsError(DomainException):
    def __init__(self, message: str = "Credenciales inválidas"):
        super().__init__(message)

class RegistryNotFoundError(DomainException):
    def __init__(self, message: str = "Registro no encontrado"):
        super().__init__(message)

class ConfigurationNotFoundError(DomainException):
    def __init__(self, message: str = "Configuración no encontrada"):
        super().__init__(message)

class ValidationError(DomainException):
    def __init__(self, message: str):
        super().__init__(message)

class TypeNotFoundError(DomainException):
    def __init__(self, message: str = "Tipo no encontrado"):
        super().__init__(message)

class PLCNotFoundError(DomainException):
    def __init__(self, message: str = "PLC no encontrado"):
        super().__init__(message)
