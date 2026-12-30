#!/usr/bin/env python3
"""Build an isolated Studio pack and, on macOS, a universal unsigned app."""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
from assemble_studio import ROOT, STUDIO_FILES, build
from build_successor_engineering_linux import EDITOR_SHA, EXTRA_SUPPORT, VERSION, digest, run
from build_successor_engineering_macos import bundle_contents, extract_template, select_editor
from test_successor_schedule_wiring import environment

TITLE = "Wiffaltro Studio"
BUNDLE = "com.example.wiffaltro-studio"
ENTRY = "res://studio/roster_editor.tscn"


def stage(root, editor, templates=None):
    project = root / "project"
    build(project)
    # The assembled source has historical tests. Retain only support directly
    # named by actual source, plus its transitive dependencies. No Studio test
    # entry is reachable in the distributed workbench.
    studio = project / "studio"
    for name in STUDIO_FILES:
        if "_probe." in name:
            (studio / name).unlink()
    src = project / "src"
    tests = src / "tests"
    pattern = re.compile(r"res://(src/tests/[a-zA-Z0-9_/.-]+\.(?:gd|tscn))")
    keep = set(EXTRA_SUPPORT)
    def references(path):
        if path.suffix in {".gd", ".tscn", ".tres"}:
            keep.update(p for p in pattern.findall(path.read_text()) if (project / p).is_file())
    for path in src.rglob("*"):
        if path.is_file() and tests not in path.parents:
            references(path)
    scanned = set()
    while keep - scanned:
        name = sorted(keep - scanned)[0]
        references(project / name)
        scanned.add(name)
    keep |= {p + ".uid" for p in keep}
    for path in tests.rglob("*"):
        if path.is_file() and path.relative_to(project).as_posix() not in keep:
            path.unlink()
    # The assembler's local provenance receipt is not an app resource.
    (project / "ASSEMBLY.json").unlink()
    config = project / "project.godot"
    text = config.read_text()
    assert TITLE in text and ENTRY in text and "WiffaltroStudio-v1" in text
    config.write_text(text.replace("[rendering]\n", "[rendering]\ntextures/vram_compression/import_etc2_astc=true\n")
                      + '\n[editor]\nexport/convert_text_resources_to_binary=false\n')
    mac = sys.platform == "darwin"
    preset = "macOS" if mac else "Linux"
    options = ('export/distribution_type=0\nbinary_format/architecture="universal"\n'
               f'application/bundle_identifier="{BUNDLE}"\ncodesign/codesign=0\nnotarization/notarization=0\n'
               if mac else 'binary_format/architecture="x86_64"\n')
    (project / "export_presets.cfg").write_text(
        f'[preset.0]\nname="{TITLE}"\nplatform="{preset}"\nrunnable=true\n'
        'export_filter="all_resources"\ninclude_filter="src/*,studio/*"\n'
        'exclude_filter="studio/*_probe.*"\nexport_path=""\nscript_export_mode=0\n'
        f'[preset.0.options]\n{options}')
    env = environment(root / "build-home")
    # No installed Career writer features or special admissions.
    env = {k: v for k, v in env.items() if not k.startswith("WIFFALTRO_")}
    env["WIFFALTRO_ISOLATED_TEST"] = "1"
    if mac:
        template = Path(env["HOME"]) / "Library/Application Support/Godot/export_templates/4.6.3.stable/macos.zip"
        template.parent.mkdir(parents=True)
        extract_template(templates, template)
    assert subprocess.check_output([str(editor), "--headless", "--version"], env=env, text=True).strip() == VERSION
    empty = root / "empty"
    empty.mkdir()
    engine = [str(editor), "--headless", "--audio-driver", "Dummy"]
    command = [*engine, "--path", str(project)]
    run([*command, "--editor", "--import"], empty, env, root / "import.log")
    inventory = {}
    for parent in (src, studio):
        for path in sorted(parent.rglob("*")):
            if path.is_file():
                assert not path.is_symlink()
                inventory["res://" + path.relative_to(project).as_posix()] = digest(path)
    expected = root / "expected.json"
    expected.write_text(json.dumps(inventory, sort_keys=True))
    app = root / "WiffaltroStudio.app" if mac else None
    if mac:
        run([*command, "--export-release", TITLE, str(app)], empty, env, root / "export.log")
        exe, pack = bundle_contents(app, BUNDLE)
        print("STUDIO_MAC_UNIVERSAL", digest(exe), flush=True)
    else:
        pack = root / "studio.pck"
        run([*command, "--export-pack", TITLE, str(pack)], empty, env, root / "export.log")
    probe = root / "audit.gd"
    shutil.copyfile(ROOT / "tools/studio/pack_audit.gd.txt", probe)
    result = run([*engine, "--path", str(empty), "--main-pack", str(pack), "--script", str(probe),
                  "--", str(expected)], empty, env, root / "audit.log", "STUDIO_PACK_PASS")
    print(next(line for line in result.splitlines() if line.startswith("STUDIO_PACK_CREATOR_PASS ")), flush=True)
    print(next(line for line in result.splitlines() if line.startswith("STUDIO_PACK_PASS ")), flush=True)
    print("STUDIO_PACK_SHA256", digest(pack), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--godot", type=Path)
    parser.add_argument("--mac-editor-archive", type=Path)
    parser.add_argument("--templates", type=Path)
    args = parser.parse_args()
    assert not sys.flags.optimize
    root = args.output.resolve()
    root.mkdir()
    if sys.platform == "darwin":
        assert args.godot is None and args.mac_editor_archive and args.templates
        editor = select_editor(root, sys.platform, None, args.mac_editor_archive.resolve(), True)
    else:
        assert sys.platform.startswith("linux") and args.godot and not args.mac_editor_archive and not args.templates
        editor = args.godot.resolve()
        assert digest(editor) == EDITOR_SHA
    stage(root, editor, args.templates.resolve() if args.templates else None)
