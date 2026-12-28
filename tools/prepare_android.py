"""Set explicit launcher artwork in an unsigned Godot APK before zipalign/signing."""
import argparse
from copy import copy
import struct
from pathlib import Path
import zipfile

def launcher_manifest(raw: bytes) -> bytes:
    """Reuse the application icon on the existing Godot launcher alias.

    Godot 4.8 non-Gradle templates use UTF-16 binary XML. Copy the full
    resource reference, including its namespace. Do not change the component
    name (existing pinned shortcuts), package, or adaptive icon resource ID.
    """
    def u32(offset):
        return struct.unpack_from("<I", raw, offset)[0]

    if u32(0) != 0x80003 or u32(4) != len(raw):
        raise ValueError("Expected compiled AndroidManifest.xml")
    pool = 8
    if u32(pool) != 0x1c0001 or u32(pool + 16) & 0x100:
        raise ValueError("Unexpected string pool, check the Android template")

    def string(index):
        offset = pool + u32(pool + 20) + u32(pool + 28 + index * 4)
        size = struct.unpack_from("<H", raw, offset)[0]
        return raw[offset + 2:offset + 2 + 2 * size].decode("utf-16-le")

    pos = pool + u32(pool + 4)
    resources = None
    icon = None
    aliases = []
    while pos < len(raw):
        kind, header, size = struct.unpack_from("<HHI", raw, pos)
        if not 8 <= header <= size <= len(raw) - pos:
            raise ValueError("Invalid manifest chunk")
        if kind == 0x180:
            resources = pos + header
        if kind == 0x102 and string(u32(pos + header + 4)) in ("application", "activity-alias"):
            start, stride, count, *special = struct.unpack_from("<6H", raw, pos + header + 8)
            if not resources or stride != 20 or header + start + stride * count > size:
                raise ValueError("Unexpected Android attribute layout")
            offset = pos + header + start
            attrs = [raw[i:i + stride] for i in range(offset, offset + stride * count, stride)]
            ids = [u32(resources + struct.unpack_from("<I", a, 4)[0] * 4) for a in attrs]
            if string(u32(pos + header + 4)) == "application":
                icon = attrs[ids.index(0x01010002)]  # android.R.attr.icon
            else:
                aliases.append((pos, size, header, offset, ids, attrs, special))
        pos += size
    if not icon or len(aliases) != 1:
        raise ValueError("Expected one Godot launcher alias")
    pos, size, header, offset, ids, attrs, special = aliases[0]
    name = attrs[ids.index(0x01010003)]
    if not string(struct.unpack_from("<I", name, 16)[0]).endswith(".GodotAppLauncher") or any(special):
        raise ValueError("Unknown activity alias, review launcher setup")
    if 0x01010002 in ids:
        if attrs[ids.index(0x01010002)] != icon:
            raise ValueError("Conflicting launcher icon")
        return raw
    if min(ids) < 0x01010002:
        raise ValueError("Expected icon to precede alias attributes")
    data = bytearray(raw[:offset] + icon + raw[offset:])
    struct.pack_into("<I", data, 4, len(data))
    struct.pack_into("<I", data, pos + 4, size + len(icon))
    struct.pack_into("<H", data, pos + header + 12, len(attrs) + 1)
    return bytes(data)


def prepare(source: Path, output: Path):
    if output.resolve() == source.resolve():
        raise ValueError("Choose a separate unsigned output")
    base = "res/mipmap-anydpi-v26/"
    icon = base + "icon.xml"
    alias = base + "themed_icon.xml"
    with zipfile.ZipFile(source) as z:
        names = z.namelist()
        if any(n.startswith("META-INF/") and n.upper().endswith((".RSA", ".DSA", ".EC", ".SF")) for n in names):
            raise ValueError("Export an unsigned package first")
        if icon not in names or "AndroidManifest.xml" not in names:
            raise ValueError("Unexpected Android template layout")
        manifest = launcher_manifest(z.read("AndroidManifest.xml"))
        with zipfile.ZipFile(output, "w") as out:
            for entry in z.infolist():
                key = entry.filename
                if key == alias:
                    continue
                payload = manifest if key == "AndroidManifest.xml" else z.read(entry)
                # Keep stored entries directly accessible to the engine and zipalign.
                level = 9 if entry.compress_type == zipfile.ZIP_DEFLATED else None
                out.writestr(copy(entry), payload, compresslevel=level)
            out.writestr(alias, z.read(icon))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("unsigned", type=Path)
    args = parser.parse_args()
    prepare(args.apk, args.unsigned)
