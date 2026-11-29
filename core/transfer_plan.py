"""Reviewed playlist transfer plans, applied safely and idempotently."""

import csv
import hashlib
import io
import json
import uuid
from typing import Any, Dict, List, Optional

from core.playlist import create_playlist, get_playlist_by_id, get_playlist_by_transfer_plan
from core.sources import is_local_track, platform_for_url
from core.transfer_store import delete_plan, find_plan_by_receipt, save_plan
from core.track_matching import rank_matches

TRANSFER_VERSION = 1
MAX_ENTRIES = 5000
MAX_PLANS_PER_ACCOUNT = 50
DESTINATIONS = ("Local", "Spotify", "YouTube", "Apple Music", "Deezer", "SoundCloud", "Tidal", "Amazon Music")


def destination_candidates(destination: str, library) -> list:
    """Tracks that can receive transferred entries for the chosen destination."""
    if destination in (None, "", "Local", "local"):
        return [track for track in library if is_local_track(track)]
    return [
        track for track in library
        if not is_local_track(track) and platform_for_url(str(track.get("external_url") or "")) == destination
    ]


def build_receipt(plan_body: Dict[str, Any]) -> str:
    payload = json.dumps(
        {key: plan_body.get(key) for key in ("version", "destination", "entries")},
        sort_keys=True, ensure_ascii=False,
    )
    return hashlib.sha256(payload.encode("utf-8")).hexdigest()


def build_plan(name: str, destination: str, sources, library, limit: int = MAX_ENTRIES) -> Dict[str, Any]:
    """Plan a transfer from ordered source tracks into the chosen destination."""
    plan = {
        "id": str(uuid.uuid4())[:8],
        "version": TRANSFER_VERSION,
        "name": str(name or "Transferência")[:100],
        "destination": destination or "Local",
        "entries": [],
        "created_at": "",
    }
    candidates = destination_candidates(destination, library)
    for position, source in enumerate(sources, 1):
        if len(plan["entries"]) >= limit:
            break
        results = rank_matches(source, candidates)
        best = results["results"][0] if results["results"] else None
        plan["entries"].append({
            "position": position,
            "source_track_id": str(source.get("id") or ""),
            "source_title": str(source.get("title") or ""),
            "source_artist": str(source.get("artist") or ""),
            "candidate_id": str(best["track"]["id"]) if best else None,
            "candidate_title": str((best.get("track") or {}).get("title") or "") if best else "",
            "candidate_artist": str((best.get("track") or {}).get("artist") or "") if best else "",
            "state": best["state"] if best else "missing",
            "reason": str(best.get("conflict") or "") if best else "",
            "decision": None,
        })
    plan["receipt"] = build_receipt(plan)
    return save_plan(plan)


def playlist_for_plan(plan: Dict[str, Any]) -> Optional[Dict[str, Any]]:
    """Playlist já criada por este plano, inclusive após queda entre gravações."""
    return get_playlist_by_transfer_plan(str(plan.get("id") or ""))


def apply_plan(plan: Dict[str, Any], library) -> Dict[str, Any]:
    """Create a reviewed transfer playlist; reapplying the same receipt returns the old playlist."""
    existing = find_plan_by_receipt(str(plan.get("receipt") or ""))
    if existing and existing.get("playlist_id"):
        return {"playlist_id": str(existing["playlist_id"]), "applied": [], "skipped": [], "idempotent": True, "plan": existing}
    playlist_id = str(plan.get("playlist_id") or "")
    if playlist_id and get_playlist_by_id(playlist_id):
        return {"playlist_id": playlist_id, "applied": [], "skipped": [], "idempotent": True, "plan": plan}
    recovered = playlist_for_plan(plan)
    if recovered:
        save_plan({**plan, "playlist_id": str(recovered["id"]), "applied": len(recovered.get("track_ids") or [])})
        return {"playlist_id": str(recovered["id"]), "applied": list(recovered.get("track_ids") or []), "skipped": [], "idempotent": True, "plan": plan}

    lookup = {str(track.get("id")): track for track in library}
    applied_ids: List[str] = []
    skipped: List[Dict[str, Any]] = []
    for entry in plan.get("entries") or []:
        if entry.get("decision") != "confirmed":
            skipped.append({**entry, "reason": "not_confirmed"})
            continue
        candidate_id = str(entry.get("candidate_id") or "")
        candidate = lookup.get(candidate_id) if candidate_id else None
        if candidate is None:
            skipped.append({**entry, "reason": "candidate_missing"})
            continue
        if candidate_id not in applied_ids:
            applied_ids.append(candidate_id)

    if not applied_ids:
        return {"playlist_id": None, "applied": [], "skipped": skipped, "idempotent": False, "plan": plan}

    playlist = create_playlist(
        str(plan.get("name") or "Transferência"),
        track_ids=applied_ids,
        transfer_plan_id=str(plan.get("id") or ""),
    )
    save_plan({**plan, "playlist_id": str(playlist["id"]), "applied": len(applied_ids)})
    return {"playlist_id": str(playlist["id"]), "applied": applied_ids, "skipped": skipped, "idempotent": False, "plan": plan}


def delete_transfer(plan_id: str) -> bool:
    return delete_plan(str(plan_id))


def export_plan_json(plan: Dict[str, Any]) -> str:
    return json.dumps(
        {key: plan.get(key) for key in ("id", "version", "name", "destination", "entries", "receipt")},
        ensure_ascii=False, indent=2,
    )


def _cell(value: Any) -> str:
    text = str(value if value is not None else "")
    if text and text[0] in "=+@-\t\r\n":
        text = "'" + text
    return text


def export_plan_csv(plan: Dict[str, Any]) -> str:
    buffer = io.StringIO()
    writer = csv.writer(buffer, lineterminator="\r\n")
    writer.writerow(["Posição", "Faixa de origem", "Artista", "Candidato", "Estado", "Motivo"])
    for entry in plan.get("entries") or []:
        writer.writerow([
            _cell(entry.get("position")),
            _cell(entry.get("source_title") or entry.get("source_track_id")),
            _cell(entry.get("source_artist") or entry.get("candidate_artist") or ""),
            _cell(entry.get("candidate_id")),
            _cell(entry.get("state")),
            _cell(entry.get("reason")),
        ])
    return buffer.getvalue()
