"""Validate mock request payloads against Vercel's current public schemas."""
import json
import pathlib
import subprocess
import tempfile
import urllib.request

import jsonschema


def download(url):
    with urllib.request.urlopen(url, timeout=30) as response:
        return json.load(response)


def request_schema(path, method="post"):
    operation = spec["paths"][path][method]
    return operation["requestBody"]["content"]["application/json"]["schema"]


spec = download("https://openapi.vercel.sh/")
config = download("https://openapi.vercel.sh/vercel.json")
create = request_schema("/v11/projects")
deploy = request_schema("/v13/deployments")
# OpenAPI 3.0 uses nullable alongside enum. Draft 7 needs an explicit null type.
framework = deploy["properties"]["projectSettings"]["properties"]["framework"]
if framework.get("nullable") and framework.get("type") == "string":
    framework["type"] = ["string", "null"]

with tempfile.TemporaryDirectory() as work:
    tests = pathlib.Path(__file__).with_name("Manager.Tests.ps1")
    subprocess.run(["pwsh", "-NoProfile", "-File", str(tests), "-FixtureDirectory", work], check=True)
    patch = json.loads((pathlib.Path(work) / "patch.json").read_text(encoding="utf-8-sig"))
    jsonschema.Draft7Validator(request_schema("/v9/projects/{idOrName}", "patch")).validate(patch)
    print("region patch OK")
    env = request_schema("/v10/projects/{idOrName}/env")
    for mode in ("node", "rewrite"):
        fixture = json.loads((pathlib.Path(work) / (mode + ".json")).read_text(encoding="utf-8-sig"))
        for key, schema in (("create", create), ("deploy", deploy), ("config", config), ("env", env)):
            jsonschema.Draft7Validator(schema).validate(fixture[key])
            print(mode, key, "OK")
