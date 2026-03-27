from pydantic_settings import BaseSettings, SettingsConfigDict

class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")
    NVIDIA_API_KEY: str = "dummy"
    OPENAI_API_KEY: str = "DUMMY"
    OPENAI_BASE_URL: str = "https://integrate.api.nvidia.com/v1"
    OPENAI_MODEL: str = "microsoft/phi-4-mini-flash-reasoning"
    GEMINI_API_KEY: str = "dummy"
    GEMINI_MODEL: str = "gemini-2.0-flash-lite"
    DEFAULT_OUTPUT_FORMAT: str = "json"
    PINECONE_API_KEY: str = "dummy"
    PINECONE_INDEX_NAME: str = "career-indexes"
    PINECONE_NAMESPACE: str = "career-data"
    # Add additional configuration options here
