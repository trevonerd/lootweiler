"""Build the installable Forever archive from an explicit file list."""
import hashlib
from pathlib import Path
from zipfile import ZipFile, ZipInfo, ZIP_STORED

root = Path("Lootweiler")
files = ["Lootweiler.toc", "Profiles.lua", "Compare.lua", "Items.lua", "Interface.lua"]
files += [f"Media/{name}.tga" for name in ("Dog", "Upgrade", "Best", "Vendor", "Unknown")]
toc = (root / files[0]).read_text()
assert [line for line in toc.splitlines() if line and not line.startswith("#")] == files[1:5]
assert "## Interface: 16001\n" in toc and "## X-Curse-Project-ID: 1909596\n" in toc
version = next(s.split(": ")[1] for s in toc.splitlines() if s.startswith("## Version: "))
assert version == "0.1.0-alpha.1"
out = Path(f"Lootweiler-{version}.zip")
assert sorted(str(f.relative_to(root)) for f in root.rglob("*") if f.is_file()) == sorted(files)
with ZipFile(out, "w", ZIP_STORED) as z:
    for name in files:
        p = root / name
        assert p.is_file() and not p.is_symlink()
        data = p.read_bytes()
        if p.suffix == ".tga":
            assert len(data) == 18 + 64 * 64 * 4 and data[2] == 2 and data[12:17] == bytes([64,0,64,0,32])
        else:
            assert "\0" not in data.decode("utf8")
        info = ZipInfo(p.as_posix(), (2026, 12, 27, 0, 0, 0))
        info.create_system = 3
        info.external_attr = 0o100644 << 16
        z.writestr(info, data)
with ZipFile(out) as z:
    assert z.testzip() is None
    assert all(z.read(path) == Path(path).read_bytes() for path in z.namelist())
print(out, hashlib.sha256(out.read_bytes()).hexdigest())
