from functools import lru_cache

from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(extra="ignore")
    app_name: str = "Portfolio Intelligence"
    app_env: str = "development"
    database_url: str
    neo4j_uri: str = "bolt://neo4j:7687"
    neo4j_user: str = "neo4j"
    neo4j_password: str
    neo4j_database: str = "neo4j"
    redis_url: str
    celery_broker_url: str
    celery_result_backend: str
    dev_tenant_id: str = "00000000-0000-4000-8000-000000000001"
    cors_origins: list[str] = ["http://localhost:3000"]
    document_storage_path: str = "/code/data/documents"
    ai_provider: str = "cloudflare"
    cloudflare_account_id: str = ""
    cloudflare_api_token: str = ""
    cloudflare_llm_model: str = "@cf/meta/llama-3.3-70b-instruct-fp8-fast"
    cloudflare_embedding_model: str = "@cf/baai/bge-m3"
    otel_enabled: bool = True
    otel_service_name: str = "portfolio-api"
    otel_exporter_otlp_endpoint: str = "http://langfuse-web:3000/api/public/otel"
    langfuse_public_key: str = ""
    langfuse_secret_key: str = ""
    langfuse_base_url: str = "http://langfuse-web:3000"


@lru_cache
def get_settings() -> Settings:
    return Settings()
