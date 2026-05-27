from pydantic import field_validator
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    firebase_project_id: str
    firebase_credentials_path: str
    firebase_web_api_key: str
    base_url: str

    model_config = SettingsConfigDict(env_file=".env", env_file_encoding="utf-8")

    @field_validator(
        "firebase_project_id",
        "firebase_credentials_path",
        "firebase_web_api_key",
        "base_url",
        mode="before",
    )
    @classmethod
    def strip_wrapping_quotes(cls, value: object) -> object:
        if isinstance(value, str):
            return value.strip().strip("'").strip('"')
        return value


settings = Settings()
