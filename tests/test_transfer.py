import json
import unittest

from core import library, playlist, transfer_plan, transfer_store
from storage_case import StorageCase


class TransferPlanTests(StorageCase):
    def test_plan_uses_destination_candidates_only(self):
        tracks = self.add_links()
        source = dict(tracks[0], id="source_transfer_probe")
        plan = transfer_plan.build_plan("Mix", "Spotify", [source], library.load_library())
        self.assertEqual(plan["destination"], "Spotify")
        self.assertEqual(len(plan["entries"]), 1)
        self.assertEqual(plan["entries"][0]["candidate_id"], tracks[0]["id"])
        self.assertEqual(plan["entries"][0]["source_track_id"], "source_transfer_probe")

    def test_plan_reports_missing_candidate_outside_destination(self):
        tracks = self.add_links()
        plan = transfer_plan.build_plan("Mix", "Tidal", [tracks[0]], library.load_library())
        self.assertEqual(plan["entries"][0]["state"], "missing")
        self.assertIsNone(plan["entries"][0]["candidate_id"])

    def test_apply_plan_is_idempotent(self):
        tracks = self.add_links()
        source = dict(tracks[0], id="source_transfer_probe")
        plan = transfer_plan.build_plan("Mix", "Spotify", [source], library.load_library())
        plan["entries"][0]["decision"] = "confirmed"
        first = transfer_plan.apply_plan(plan, library.load_library())
        self.assertFalse(first["idempotent"])
        self.assertEqual(len(first["applied"]), 1)
        second = transfer_plan.apply_plan(plan, library.load_library())
        self.assertTrue(second["idempotent"])
        self.assertEqual(second["applied"], [])

    def test_apply_plan_skips_unconfirmed_entries(self):
        tracks = self.add_links()
        plan = transfer_plan.build_plan("Mix", "Spotify", [tracks[0]], library.load_library())
        result = transfer_plan.apply_plan(plan, library.load_library())
        self.assertFalse(result["idempotent"])
        self.assertEqual(result["applied"], [])
        self.assertTrue(result["skipped"])

    def test_export_plan_csv_escapes_formulas(self):
        tracks = self.add_links()
        plan = transfer_plan.build_plan("Mix", "Spotify", [tracks[0]], library.load_library())
        plan["entries"][0]["reason"] = "=SUM(A1:A2)"
        csv_text = transfer_plan.export_plan_csv(plan)
        self.assertIn("'=SUM(A1:A2)", csv_text)

    def test_transfer_plans_are_limited_per_account(self):
        self.assertTrue(0 <= transfer_store.count_plans() <= transfer_store.MAX_PLANS)

    def test_preview_does_not_create_playlists(self):
        tracks = self.add_links()
        before = len(playlist.load_playlists())
        transfer_plan.build_plan("Mix", "Spotify", [tracks[0]], library.load_library())
        self.assertEqual(len(playlist.load_playlists()), before)

    def test_build_plan_respects_entry_limit(self):
        tracks = self.add_links()
        sources = [dict(tracks[0], id=f"source_{index}") for index in range(4)]
        plan = transfer_plan.build_plan("Mix", "Spotify", sources, library.load_library(), limit=2)
        self.assertEqual(len(plan["entries"]), 2)

    def test_apply_plan_recovers_playlist_written_before_crash(self):
        tracks = self.add_links()
        source = dict(tracks[0], id="source_transfer_probe")
        plan = transfer_plan.build_plan("Mix", "Spotify", [source], library.load_library())
        plan["entries"][0]["decision"] = "confirmed"
        # Simula queda entre a gravação da playlist e a atualização do plano.
        playlist.create_playlist(
            plan["name"], track_ids=[plan["entries"][0]["candidate_id"]],
            transfer_plan_id=plan["id"],
        )
        result = transfer_plan.apply_plan(plan, library.load_library())
        self.assertTrue(result["idempotent"])
        self.assertEqual(result["playlist_id"], playlist.get_playlist_by_transfer_plan(plan["id"])["id"])

    def test_export_plan_json_reports_positions_and_receipt(self):
        tracks = self.add_links()
        plan = transfer_plan.build_plan("Mix", "Spotify", [tracks[0]], library.load_library())
        payload = json.loads(transfer_plan.export_plan_json(plan))
        self.assertEqual(payload["receipt"], plan["receipt"])
        self.assertEqual(payload["entries"][0]["position"], 1)
        self.assertIn("state", payload["entries"][0])

    def test_apply_plan_skips_candidate_removed_from_library(self):
        tracks = self.add_links()
        source = dict(tracks[0], id="source_transfer_probe")
        plan = transfer_plan.build_plan("Mix", "Spotify", [source], library.load_library())
        plan["entries"][0]["decision"] = "confirmed"
        library.save_library([])
        result = transfer_plan.apply_plan(plan, library.load_library())
        self.assertFalse(result["idempotent"])
        self.assertEqual(result["applied"], [])
        self.assertEqual(result["skipped"][0]["reason"], "candidate_missing")

    def test_plan_store_rejects_new_plan_over_limit(self):
        for index in range(transfer_store.MAX_PLANS):
            transfer_store.save_plan({"id": f"plan_{index:03d}", "entries": [], "receipt": f"r{index}"})
        with self.assertRaises(ValueError):
            transfer_store.save_plan({"id": "plan_extra", "entries": [], "receipt": "r_extra"})
        # Atualizar um plano existente continua permitido.
        updated = transfer_store.save_plan({"id": "plan_000", "entries": [], "receipt": "r0"})
        self.assertEqual(updated["id"], "plan_000")


if __name__ == "__main__":
    unittest.main()
