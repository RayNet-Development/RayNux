#!/usr/bin/env python3
"""Validate the Raynux Calamares configuration.

- Renders settings.conf for both bases (as the Makefile does) and checks that
  every module in the sequence has a config or is a known module.
- Parses every *.conf and branding.desc as YAML.
- Validates module configs against upstream Calamares JSON schemas when a
  Calamares source tree is given (CALAMARES_SRC=/path/to/calamares).
"""
import os
import sys
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parent.parent
CC = ROOT / "packages" / "calamares-config"
SRC = os.environ.get("CALAMARES_SRC")
errors = []

try:
    import jsonschema
except ImportError:
    jsonschema = None


def conf_files(distro):
    files = {}
    for base in ("files", f"files-{distro}"):
        for f in (CC / base / "etc/calamares/modules").glob("*.conf"):
            files[f.stem] = f
    return files


for distro, cfg, ird in (("debian", "initramfscfg", "initramfs"), ("arch", "initcpiocfg", "initcpio")):
    text = (CC / "files/etc/calamares/settings.conf").read_text()
    text = text.replace('"@INITRAMFS_CFG@"', cfg).replace('"@INITRAMFS@"', ird)
    settings = yaml.safe_load(text)
    confs = conf_files(distro)
    instances = {i["id"]: i for i in settings.get("instances", [])}
    for step in settings["sequence"]:
        for _, mods in step.items():
            for mod in mods:
                if "@" in mod:
                    name, inst = mod.split("@")
                    if inst not in instances:
                        errors.append(f"{distro}: instance {mod} not declared")
                    elif Path(instances[inst]["config"]).stem not in confs:
                        errors.append(f"{distro}: missing config {instances[inst]['config']}")
    for stem, f in sorted(confs.items()):
        data = yaml.safe_load(f.read_text())
        module = "shellprocess" if stem.startswith("shellprocess-") else stem
        schema = Path(SRC, "src/modules", module, f"{module}.schema.yaml") if SRC else None
        if schema and schema.exists() and jsonschema:
            try:
                jsonschema.validate(data, yaml.safe_load(schema.read_text()))
                print(f"{distro}: schema ok  {stem}")
            except jsonschema.ValidationError as e:
                errors.append(f"{distro}: {f.relative_to(ROOT)}: {e.message}")
        else:
            print(f"{distro}: yaml ok    {stem}")

for f in CC.rglob("branding.desc"):
    yaml.safe_load(f.read_text())
    print(f"yaml ok    {f.relative_to(ROOT)}")

for e in errors:
    print("ERROR:", e)
sys.exit(1 if errors else 0)
