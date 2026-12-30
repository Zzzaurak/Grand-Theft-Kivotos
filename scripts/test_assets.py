"""Offline checks for the public source edition. No models or Blender required."""

import ast
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import prepare
import vehicles


class ReleaseAssets(unittest.TestCase):
    def test_manifest_covers_game_and_extraction(self):
        root = prepare.ROOT
        prop_names = json.loads((root / "game/data/props.json").read_text(encoding="utf-8"))
        # Read the constants without importing bpy into the launcher.
        tree = ast.parse((root / "art/transport.py").read_text(encoding="utf-8"))
        fleet = next(
            ast.literal_eval(node.value)
            for node in tree.body
            if isinstance(node, ast.Assign) and getattr(node.targets[0], "id", "") == "FLEET"
        )
        self.assertEqual(set(fleet) | {"bike"}, set(vehicles.FLEET))
        cast = set(prepare.CAST) | {model[0] for model in fleet.values()}
        expected = {name + ".glb" for name in cast} | {f"furniture/{name}.glb" for name in prop_names}
        manifest = json.loads((root / "scripts/models.json").read_text(encoding="utf-8"))
        self.assertEqual(set(manifest["sha256"]), expected)
        self.assertEqual(len(expected), 283)

    def test_mismatched_missing_and_absent_blender_reported_together(self):
        with tempfile.TemporaryDirectory() as temp, patch.object(prepare, "MODELS", Path(temp)):
            (Path(temp) / "Momoi.glb").write_bytes(b"incorrect model version")
            with (
                patch.object(vehicles, "current", return_value=False),
                patch.object(vehicles, "blender", side_effect=SystemExit("Blender missing")),
                self.assertRaises(SystemExit) as fail,
            ):
                prepare.stage()
            report = str(fail.exception)
            for part in ("Momoi.glb", "Iroha.glb", "版本不符", "KIVOTOS_BLENDER", "material/models/"):
                self.assertIn(part, report)

    def test_cache_checks_input_and_output_changes(self):
        with tempfile.TemporaryDirectory() as temp:
            world = Path(temp)
            stamp = world / "vehicles.json"
            with patch.object(vehicles, "STAMP", stamp), patch.object(vehicles, "WORLD", world):
                self.assertFalse(vehicles.current())
                for name in vehicles.OUTPUTS:
                    (world / name).write_bytes(name.encode())
                hashes = {name: vehicles.digest(world / name) for name in vehicles.OUTPUTS}
                stamp.write_text(json.dumps({"sources": vehicles.source_key(), "files": hashes}))
                self.assertTrue(vehicles.current())
                with patch.object(vehicles, "source_key", return_value={}):
                    self.assertFalse(vehicles.current())
                (world / "bike.glb").write_bytes(b"damaged!")
                self.assertFalse(vehicles.current())
                (world / "bike.glb").unlink()
                self.assertFalse(vehicles.current())


if __name__ == "__main__":
    unittest.main()
