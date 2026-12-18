from neo4j import Driver, GraphDatabase

from app.config import get_settings

_settings = get_settings()
driver: Driver = GraphDatabase.driver(
    _settings.neo4j_uri,
    auth=(_settings.neo4j_user, _settings.neo4j_password),
)


def close_driver() -> None:
    driver.close()
