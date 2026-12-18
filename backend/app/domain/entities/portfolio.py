"""Entidades puras del dominio inicial; no dependen de frameworks ni SDKs."""

from dataclasses import dataclass, field
from datetime import datetime
from enum import StrEnum


class EpistemicStatus(StrEnum):
    DECLARED = "DECLARED"
    INFERRED = "INFERRED"
    PROPOSED = "PROPOSED"
    CONFIRMED = "CONFIRMED"


@dataclass(slots=True)
class Organization:
    id: str
    name: str


@dataclass(slots=True)
class ClientCompany:
    id: str
    name: str
    tax_id: str | None = None  # CNPJ cuando corresponda; no asumir unicidad global.


@dataclass(slots=True)
class Insurer:
    id: str
    name: str


@dataclass(slots=True)
class Policy:
    id: str
    policy_number: str
    insurer_id: str
    valid_from: datetime | None = None
    valid_to: datetime | None = None


@dataclass(slots=True)
class Coverage:
    id: str
    name: str
    limit_amount: float | None = None
    currency: str = "BRL"


@dataclass(slots=True)
class Asset:
    id: str
    name: str
    asset_type: str


@dataclass(slots=True)
class Risk:
    id: str
    name: str


@dataclass(slots=True)
class Evidence:
    id: str
    source_type: str
    source_reference: str
    epistemic_status: EpistemicStatus = EpistemicStatus.DECLARED
    confidence: float | None = None
    valid_from: datetime | None = None
    valid_to: datetime | None = None
    recorded_at: datetime = field(default_factory=datetime.utcnow)
