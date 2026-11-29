"""Per-account transfer plans with receipts and safe cleanup."""

import json
from pathlib import Path
from typing import Any, Dict, Optional

from core.user_storage import atomic_json, scoped_path, serialized

LEGACY_TRANSFERS = "storage/transfers"
TRANSFER_VERSION = 1
MAX_PLANS = 50


def transfers_path(plan_id: str) -> Path:
    return Path(scoped_path(LEGACY_TRANSFERS, "transfers")) / f"{plan_id}.json"


def transfers_directory() -> Path:
    return Path(scoped_path(LEGACY_TRANSFERS, "transfers"))


@serialized
def save_plan(plan: Dict[str, Any]) -> Dict[str, Any]:
    plan = dict(plan)
    plan["version"] = TRANSFER_VERSION
    plan_id = str(plan.get("id"))
    known = load_plans()
    if plan_id not in known and len(known) >= MAX_PLANS:
        raise ValueError("Limite de planos por conta atingido. Remova um plano antigo antes de criar outro.")
    atomic_json(transfers_path(plan_id), plan)
    return plan


@serialized
def load_plans() -> Dict[str, Dict[str, Any]]:
    directory = transfers_directory()
    plans: Dict[str, Dict[str, Any]] = {}
    if not directory.is_dir():
        return plans
    for path in sorted(directory.glob("*.json")):
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            continue
        if isinstance(data, dict) and data.get("id"):
            plans[str(data["id"])] = data
    return plans


@serialized
def load_plan(plan_id: str) -> Optional[Dict[str, Any]]:
    return load_plans().get(str(plan_id)) or None


@serialized
def find_plan_by_receipt(receipt: str) -> Optional[Dict[str, Any]]:
    for plan in load_plans().values():
        if plan.get("receipt") == receipt:
            return plan
    return None


@serialized
def delete_plan(plan_id: str) -> bool:
    plan = load_plan(str(plan_id))
    if plan is None:
        return False
    path = transfers_path(str(plan_id))
    if path.exists():
        path.unlink()
    return True


def count_plans() -> int:
    return len(load_plans())
