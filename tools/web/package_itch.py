"""Package the Godot Web release with index.html at the ZIP root."""
import argparse
import json
from pathlib import Path
import re
from tempfile import NamedTemporaryFile
from zipfile import ZIP_DEFLATED, ZipFile


def package(directory: Path, output: Path) -> None:
    if output.suffix.lower() != ".zip":
        raise ValueError("The destination must be a .zip file")
    html = (directory / "index.html").read_text(encoding="utf-8")
    match = re.search(r"^const GODOT_CONFIG = (.+);$", html, re.MULTILINE)
    if not match:
        raise ValueError("Expected the exported Godot index.html")
    config = json.loads(match[1])
    files = {"index.html", "index.js", *config["fileSizes"], *config["gdextensionLibs"]}
    if config["gdextensionLibs"]:
        files.add("index.side.wasm")
    for name in ("index.png", "index.icon.png", "index.apple-touch-icon.png"):
        if (directory / name).is_file():
            files.add(name)
    files.update(["index.audio.worklet.js", "index.audio.position.worklet.js"])
    for name in files:
        if Path(name).name != name or not (directory / name).is_file():
            raise ValueError(f"Missing or unexpected release file: {name}")
    output.parent.mkdir(parents=True, exist_ok=True)
    with NamedTemporaryFile(dir=output.parent, delete=False) as temp:
        staging = Path(temp.name)
    try:
        with ZipFile(staging, "w", compression=ZIP_DEFLATED, compresslevel=6) as archive:
            for name in sorted(files):
                archive.write(directory / name, arcname=name)
        with ZipFile(staging) as archive:
            corrupt = archive.testzip()
            if corrupt:
                raise ValueError(f"ZIP integrity check failed: {corrupt}")
        staging.replace(output)
    finally:
        staging.unlink(missing_ok=True)
    print(f"{output}: {len(files)} files, {output.stat().st_size:,} bytes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="directory containing the exported index.html")
    parser.add_argument("output", type=Path, help="destination .zip")
    args = parser.parse_args()
    package(args.directory, args.output)
