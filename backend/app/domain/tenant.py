"""Contexto organizacional. La identidad se inyecta desde el backend."""

from dataclasses import dataclass


@dataclass(frozen=True, slots=True)
class TenantContext:
    organization_id: str

    def __post_init__(self) -> None:
        if not self.organization_id.strip():
            raise ValueError("organization_id es obligatorio")
