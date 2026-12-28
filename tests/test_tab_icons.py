"""Validate transparent TGA files used by the native world-map tab."""
from pathlib import Path

def tga(path):
    raw = Path(path).read_bytes()
    assert len(raw) >= 18
    assert raw[2] == 2, f"{path}: expected uncompressed true-color TGA"
    width = int.from_bytes(raw[12:14], "little")
    height = int.from_bytes(raw[14:16], "little")
    assert (width, height) == (32, 32), f"{path}: size changed"
    assert raw[16] == 32, f"{path}: missing alpha channel"
    assert raw[17] & 15 == 8, f"{path}: alpha channel not declared"
    pixel_data = raw[18:18 + width * height * 4]
    assert len(pixel_data) == width * height * 4
    alpha = pixel_data[3::4]
    assert sum(a == 0 for a in alpha) > 400, f"{path}: black background not transparent"
    assert sum(a > 0 for a in alpha) > 300, f"{path}: portal icon was lost"
    return pixel_data

colored = tga("Art/WaygateIcon.tga")
gold = tga("Art/WaygateIconInactive.tga")
assert colored[3::4] == gold[3::4], "both icon variants must share the same silhouette"
assert any((colored[i], colored[i+1], colored[i+2]) !=
           (gold[i], gold[i+1], gold[i+2])
           for i in range(0, len(colored), 4) if colored[i+3] != 0), "icon colors must differ"
print("Transparent tab icons validated")
