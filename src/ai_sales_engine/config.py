"""Loads settings from .env. Import `settings` anywhere you need a key."""

import os
from dataclasses import dataclass

from dotenv import load_dotenv

load_dotenv()


def _get(name: str) -> str:
    value = os.getenv(name, "").strip()
    if not value:
        raise RuntimeError(f"{name} is not set — add it to your .env file")
    return value


@dataclass(frozen=True)
class Settings:
    @property
    def companies_house_api_key(self) -> str:
        return _get("COMPANIES_HOUSE_API_KEY")

    @property
    def database_url(self) -> str:
        return _get("DATABASE_URL")

    @property
    def anthropic_api_key(self) -> str:
        return _get("ANTHROPIC_API_KEY")

    @property
    def google_places_api_key(self) -> str:
        return _get("GOOGLE_PLACES_API_KEY")


settings = Settings()
