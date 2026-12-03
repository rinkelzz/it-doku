"""Prüft beim Bauen, ob eine Agent-Signatur zum öffentlichen Schlüssel im Python-Agent passt."""
import importlib.util
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("agent", str(HERE.parent / "app" / "agent" / "itdoku-agent.py"))
agent = importlib.util.module_from_spec(spec)
spec.loader.exec_module(agent)

data = Path(sys.argv[1]).read_bytes()
sig = Path(sys.argv[2]).read_text().strip()
if not agent.verify_update(data, sig):
    sys.exit(f"FEHLER: Signatur von {Path(sys.argv[1]).name} passt nicht zum öffentlichen Schlüssel im Agent")
print(f"    {Path(sys.argv[1]).name}: Signatur ok")
