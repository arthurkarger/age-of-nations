"""Check the GLB, the Roblox pivots and the artwork budget without Blender."""
import json
from pathlib import Path
import re
import struct

root = Path(__file__).resolve().parents[1]
data = (root / "assets/AON_Nature.glb").read_bytes()
magic, version, total, size, chunk = struct.unpack_from("<4sIII4s", data)
assert (magic, version, total, chunk) == (b"glTF", 2, len(data), b"JSON")
doc = json.loads(data[20:20 + size])
assert len(doc["images"]) == len(doc["materials"]) == len(doc["textures"]) == 1
assert doc["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"] == 0
assert doc["textures"][0]["source"] == 0
view = doc["bufferViews"][doc["images"][0]["bufferView"]]
png = 28 + size + view.get("byteOffset", 0)
assert data[png:png + 8] == b"\x89PNG\r\n\x1a\n"
assert struct.unpack_from(">II", data, png + 16) == (1024, 1024)

manifest = (root / "src/shared/Woodland.luau").read_text()
dimensions = {
    key: list(map(float, values.split(",")))
    for key, values in re.findall(r"(\w+) = \{ ([^}]+) \}", manifest)
}
names = set("oak elm poplar pine granite slate fern reeds meadow heather bloom horse horsefore horsehind stag stagfore staghind hare carriage bronze wheel".split())
assert len(doc["meshes"]) == len(names) and set(dimensions) == names
assert {node["name"] for node in doc["nodes"] if "mesh" in node} == names
for mesh in doc["meshes"]:
    name = mesh["name"]
    names.remove(name)
    part, = mesh["primitives"]
    assert part["material"] == 0 and part.get("mode", 4) == 4
    assert doc["accessors"][part["indices"]]["count"] <= 3 * 2400
    attrs = part["attributes"]
    pos = doc["accessors"][attrs["POSITION"]]
    assert doc["accessors"][attrs["TEXCOORD_0"]]["count"] == pos["count"]
    assert doc["accessors"][attrs["NORMAL"]]["count"] == pos["count"]
    bounds = list(zip(pos["min"], pos["max"]))
    if name not in {"horse","stag","bronze"}:
        assert bounds[1][0] < 0 < bounds[1][1]
    expected = [hi-lo for lo, hi in bounds] + [(lo+hi)/2 for lo, hi in bounds]
    assert all(abs(a-b) < 0.0001 for a,b in zip(expected, dimensions[name], strict=True)), name
print("PASS 21 GLB meshes, shared 1024 atlas, normals, UVs, triangle limits and ground pivots")
