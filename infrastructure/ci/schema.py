"""Export API metadata without network access, production settings or a running server."""
import json
import os
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "services/api"))
from main import create_app

os.environ.update(HC_API_TOKEN="a"*40, HC_MEDIA_TOKEN="b"*40, HC_WEB_ORIGIN="")
print(json.dumps(create_app().openapi(), sort_keys=True, ensure_ascii=True))
