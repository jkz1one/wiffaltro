#!/usr/bin/env python3
"""Build one reviewed rating into a separate, disposable exhibition app.

This is a deliberately narrow preview product, never an installed Career or
a Studio authoring profile. The source review is independently recompiled by
the existing staging authority before any candidate project is exported.
"""
import argparse
import json
from pathlib import Path
import re
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "studio"))
from stage_source_candidate import (ROOT, RATING_TARGET, SCHEMA, clean_revision,
                                    read_review, sha, stage)
from build_successor_engineering_linux import EDITOR_SHA, EXTRA_SUPPORT, VERSION, digest, run
from build_successor_engineering_macos import bundle_contents, extract_template, select_editor
from test_successor_schedule_wiring import environment

ENTRY = "res://review_preview/entry.tscn"


def manifest(review_bytes, revision):
    review = json.loads(review_bytes)
    if review.get("schema") != SCHEMA or review.get("target") != RATING_TARGET:
        raise ValueError("First preview accepts a single rating-source review.")
    changes = review.get("changes")
    if not isinstance(changes, list) or len(changes) != 1:
        raise ValueError("Choose exactly one changed rating for this preview.")
    change = changes[0]
    if (not isinstance(change, dict) or change.get("domain") != "Roster"
            or change.get("field") not in ("contact", "power", "fielding", "pitching")
            or not isinstance(change.get("id"), str)
            or not re.fullmatch(r"player\.[a-z0-9_]+", change["id"])
            or any(type(change.get(k)) is not int or not 1 <= change[k] <= 10 for k in ("before", "after"))
            or change["before"] == change["after"]):
        raise ValueError("Choose one valid, changed authored roster rating.")
    after = review.get("after_sha256")
    if not isinstance(after, str) or not re.fullmatch(r"[0-9a-f]{64}", after):
        raise ValueError("Reviewed content hash missing.")
    return dict(schema="wiffaltro-rating-preview-v1", review_sha256=sha(review_bytes),
                after_sha256=after, source_revision=revision, player=change["id"],
                field=change["field"], before=change["before"], after=change["after"])


def prepare_project(project, receipt):
    studio = project / "studio"
    for path in studio.iterdir():
        if path.name not in ("roster_document.gd", "roster_document.gd.uid"):
            if not path.is_file() or path.is_symlink():
                raise ValueError("Unexpected Studio entry in candidate assembly.")
            path.unlink()
    # Keep the exact direct and transitive historical support named by the
    # game; do not include free-standing QA scenes or authoring probes.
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
    preview = project / "review_preview"
    preview.mkdir()
    shutil.copyfile(HERE / "preview_entry.gd.txt", preview / "entry.gd")
    shutil.copyfile(HERE / "preview_entry.tscn.txt", preview / "entry.tscn")
    (preview / "receipt.json").write_text(json.dumps(receipt, sort_keys=True) + "\n")
    short = receipt["review_sha256"][:12]
    title, user_dir = f"Wiffaltro Review {short}", f"WiffaltroReview-{short}"
    config = project / "project.godot"
    text = config.read_text()
    replaces = {
        'config/name="Wiffaltro Studio"': f'config/name="{title}"',
        'config/custom_user_dir_name="WiffaltroStudio-v1"': f'config/custom_user_dir_name="{user_dir}"',
        'run/main_scene="res://studio/roster_editor.tscn"': f'run/main_scene="{ENTRY}"',
    }
    for old, new in replaces.items():
        if text.count(old) != 1:
            raise ValueError("Unexpected candidate project identity.")
        text = text.replace(old, new)
    config.write_text(text.replace("[rendering]\n", "[rendering]\ntextures/vram_compression/import_etc2_astc=true\n")
                      + '\n[editor]\nexport/convert_text_resources_to_binary=false\n')
    return title, user_dir, f"com.example.wiffaltro-review-{short}"


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--review", type=Path, required=True)
    p.add_argument("--output", type=Path, required=True)
    p.add_argument("--godot", type=Path)
    p.add_argument("--mac-editor-archive", type=Path)
    p.add_argument("--templates", type=Path)
    args = p.parse_args()
    if sys.flags.optimize:
        p.error("Validation may not be disabled.")
    revision, tree = clean_revision()
    raw = read_review(args.review.absolute())
    # This initial parse is only a scope refusal, never authority to export.
    manifest(raw, revision)
    root = args.output.resolve()
    if root == ROOT or ROOT in root.parents:
        p.error("Choose new output outside the source checkout.")
    root.mkdir(mode=0o700)
    mac = sys.platform == "darwin"
    if mac:
        if args.godot or not args.mac_editor_archive or not args.templates:
            p.error("Use pinned Mac editor and templates.")
        editor = select_editor(root, sys.platform, None, args.mac_editor_archive.resolve(), True)
    else:
        if not sys.platform.startswith("linux") or not args.godot or args.mac_editor_archive or args.templates:
            p.error("Use the pinned Linux editor.")
        editor = args.godot.resolve()
        if digest(editor) != EDITOR_SHA:
            raise ValueError("Wrong pinned editor.")
    staged = root / "stage"
    staged.mkdir()
    stage(staged, editor, raw, revision, tree)
    verified = (staged / "recompiled-review.json").read_bytes()
    if verified != raw:
        raise ValueError("Review changed during staging.")
    receipt = manifest(verified, revision)
    project = staged / "project"
    if digest(project / RATING_TARGET) != receipt["after_sha256"]:
        raise ValueError("Reviewed rating source not staged.")
    title, user_dir, bundle = prepare_project(project, receipt)
    # Export anew from the verified modified source, never from the user's
    # installed app, original profile, or previously exported bytes.
    preset = "macOS" if mac else "Linux"
    options = ('export/distribution_type=0\nbinary_format/architecture="universal"\n'
               f'application/bundle_identifier="{bundle}"\ncodesign/codesign=0\nnotarization/notarization=0\n'
               if mac else 'binary_format/architecture="x86_64"\n')
    (project / "export_presets.cfg").write_text(
        f'[preset.0]\nname="{title}"\nplatform="{preset}"\nrunnable=true\n'
        'export_filter="all_resources"\ninclude_filter="src/*,studio/*,review_preview/*"\n'
        'exclude_filter=""\nexport_path=""\nscript_export_mode=0\n'
        f'[preset.0.options]\n{options}')
    env = {k: v for k, v in environment(root / "build-home").items() if not k.startswith("WIFFALTRO_")}
    env["WIFFALTRO_ISOLATED_TEST"] = "1"
    if mac:
        template = Path(env["HOME"]) / "Library/Application Support/Godot/export_templates/4.6.3.stable/macos.zip"
        template.parent.mkdir(parents=True)
        extract_template(args.templates.resolve(), template)
    engine = [str(editor), "--headless", "--audio-driver", "Dummy"]
    if subprocess.check_output([*engine, "--version"], env=env, text=True).strip() != VERSION:
        raise ValueError("Wrong pinned engine.")
    empty = root / "empty"
    empty.mkdir()
    command = [*engine, "--path", str(project)]
    run([*command, "--editor", "--import"], empty, env, root / "import.log")
    inventory = {}
    for parent in (project / "src", project / "studio", project / "review_preview"):
        for path in sorted(parent.rglob("*")):
            if path.is_file():
                if path.is_symlink():
                    raise ValueError("Unsafe packed source.")
                inventory["res://" + path.relative_to(project).as_posix()] = digest(path)
    expected = root / "expected.json"
    expected.write_text(json.dumps(inventory, sort_keys=True))
    if mac:
        app = root / f"{title}.app"
        run([*command, "--export-release", title, str(app)], empty, env, root / "export.log")
        exe, pack = bundle_contents(app, bundle)
        print("REVIEW_PREVIEW_MAC_UNIVERSAL", digest(exe), flush=True)
    else:
        pack = root / "preview.pck"
        run([*command, "--export-pack", title, str(pack)], empty, env, root / "export.log")
    audit = root / "audit.gd"
    shutil.copyfile(HERE / "pack_audit.gd.txt", audit)
    result = run([*engine, "--path", str(empty), "--main-pack", str(pack),
                  "--script", str(audit), "--", str(expected)], empty, env,
                 root / "audit.log", "REVIEW_PREVIEW_PACK_PASS")
    print(next(line for line in result.splitlines() if line.startswith("REVIEW_PREVIEW_PACK_PASS")), flush=True)
    if clean_revision() != (revision, tree):
        raise ValueError("Original source changed.")
    (root / "preview-qualification.json").write_text(json.dumps(
        dict(receipt, user_dir=user_dir, bundle=bundle, pack_sha256=digest(pack),
             scope="reviewed_exhibition_not_production_or_career", source_tree=tree,
             installed_career_write=False), sort_keys=True) + "\n")
    print("REVIEW_PREVIEW_EXACT_BUILD_PASS", digest(pack), flush=True)


if __name__ == "__main__":
    main()
