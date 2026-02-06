class ApplicationError(Exception):
    """Base exception for application errors"""
    pass

class ValidationError(ApplicationError):
    """Exception raised for validation errors"""
    pass

class LLMError(ApplicationError):
    """Exception raised for LLM-related errors"""
    pass

class ConfigurationError(ApplicationError):
    """Exception raised for configuration errors"""
    pass

class ExternalServiceError(ApplicationError):
    """Exception raised for external service errors"""
    pass
