from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    OPENAI_API_KEY: str = "DUMMY"
    OPENAI_MODEL: str = "gpt-4o-mini"
    DEFAULT_OUTPUT_FORMAT: str = "json"
    GEMINI_API_KEY : str ="dummy"
    GEMINI_MODEL: str = "flash 2.5"
    # Add additional configuration options here
