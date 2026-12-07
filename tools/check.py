#!/usr/bin/env python3
"""Static checks for this shader pack.

Run from anywhere:  python tools/check.py
Exit code is 1 when an error is found, 0 otherwise. Warnings never fail.

What it guards:
  * every #include "/..." points at a file that exists
  * #if / #ifdef / #ifndef / #endif balance per file
  * every pass wrapper declares a #version
  * block.properties ids, common/ids.glsl and the reflectivity table agree
  * no raw numeric block ids left in the shader sources
  * option names used by shaders.properties exist in shader.h, and every option
    with a value list is actually reachable from some screen
  * no tabs, no trailing whitespace, final newline present
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHADERS = ROOT / "shaders"
SOURCE_SUFFIXES = {".vsh", ".fsh", ".glsl", ".h"}

errors: list[str] = []
warnings: list[str] = []


def rel(path: Path) -> str:
    return path.relative_to(ROOT).as_posix()


def text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def sources() -> list[Path]:
    return sorted(p for p in SHADERS.rglob("*") if p.suffix in SOURCE_SUFFIXES)


INCLUDE_RE = re.compile(r'#include\s+"/([^"]+)"')
COND_OPEN_RE = re.compile(r"#\s*(?:if|ifdef|ifndef)\b")
COND_CLOSE_RE = re.compile(r"#\s*endif\b")


def check_includes() -> None:
    for path in sources():
        for number, line in enumerate(text(path).splitlines(), 1):
            match = INCLUDE_RE.search(line)
            if match and not (SHADERS / match.group(1)).exists():
                errors.append(f"{rel(path)}:{number}: missing include /{match.group(1)}")


def check_conditionals() -> None:
    # shaders.properties and block.properties are preprocessed by iris with the
    # same directives, so a stray #endif there breaks the pack just like one in
    # a shader; an unterminated #if silently drops every line after it
    preprocessed = [SHADERS / "shaders.properties", SHADERS / "block.properties"]
    for path in sources() + preprocessed:
        depth = 0
        for number, line in enumerate(text(path).splitlines(), 1):
            stripped = line.strip()
            if COND_OPEN_RE.match(stripped):
                depth += 1
            elif COND_CLOSE_RE.match(stripped):
                depth -= 1
                if depth < 0:
                    errors.append(f"{rel(path)}:{number}: #endif without #if")
                    depth = 0
        if depth:
            errors.append(f"{rel(path)}: {depth} unterminated #if")


# 330 compatibility, not 330 core: core forbids the compatibility names the
# bodies still use (chunkOffset, gl_FragData, texture2D), and iris rewrites both
# into 330 core internally anyway, so core would buy nothing and risk the
# patcher's less-tested path. See docs: how-to / compatibility_vs_core
EXPECTED_VERSION = "#version 330 compatibility"


def check_wrappers() -> None:
    for path in sorted(SHADERS.glob("world*/*.vsh")) + sorted(SHADERS.glob("world*/*.fsh")):
        first = text(path).lstrip().splitlines()
        if not first or not first[0].startswith("#version"):
            errors.append(f"{rel(path)}: missing #version")
        elif first[0].strip() != EXPECTED_VERSION:
            errors.append(
                f"{rel(path)}:1: expected '{EXPECTED_VERSION}', found '{first[0].strip()}'"
            )


DEFINE_RE = re.compile(r"^\s*#define\s+([A-Za-z_]\w*)\s*(.*)$")
CONST_RE = re.compile(r"^\s*const\s+\w+\s+([A-Za-z_]\w*)\s*=")


def shader_options() -> tuple[dict[str, bool], set[str]]:
    """name -> has_value_list, plus every declared name."""
    options: dict[str, bool] = {}
    declared: set[str] = set()
    for number, line in enumerate(text(SHADERS / "shader.h").splitlines(), 1):
        match = DEFINE_RE.match(line)
        if match:
            name, rest = match.group(1), match.group(2)
            declared.add(name)
            if "//[" in rest:
                options[name] = True
            continue
        match = CONST_RE.match(line)
        if match:
            name = match.group(1)
            declared.add(name)
            if "//[" in line:
                options[name] = True
    return options, declared


def property_names() -> set[str]:
    names: set[str] = set()
    for line in text(SHADERS / "shaders.properties").splitlines():
        line = line.strip()
        if line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        key = key.strip()
        if key == "screen":
            continue  # lists sub-screens only, checked by check_screens
        if key == "sliders":
            names.update(value.split())
        elif key.startswith("screen."):
            if key.endswith(".columns"):
                continue
            names.update(token for token in value.split() if token not in {"<empty>", "<profile>"})
        elif key.startswith("profile."):
            names.update(re.findall(r"([A-Za-z_]\w*)=", value))
    return names


def check_screens() -> None:
    listed: set[str] = set()
    defined: set[str] = set()
    for line in text(SHADERS / "shaders.properties").splitlines():
        line = line.strip()
        if line.startswith("#") or "=" not in line:
            continue
        key, _, value = line.partition("=")
        key = key.strip()
        if key == "screen":
            listed.update(re.findall(r"\[([A-Za-z_]\w*)\]", value))
        elif key.startswith("screen.") and not key.endswith(".columns"):
            defined.add(key[len("screen."):])
    for name in sorted(listed - defined):
        errors.append(f"shaders.properties: screen [{name}] is used but never defined")


def check_options() -> None:
    options, declared = shader_options()
    used = property_names()

    for name in sorted(used - declared):
        errors.append(f"shaders.properties: '{name}' is not declared in shader.h")

    for name in sorted(options):
        if name not in used:
            warnings.append(f"shader.h: option '{name}' has a value list but no screen shows it")


BLOCK_ID_RE = re.compile(r"^block\.(\d+)\s*=", re.MULTILINE)
ENTITY_ID_RE = re.compile(r"^entity\.(\d+)\s*=", re.MULTILINE)
DEFINE_ID_RE = re.compile(r"^#define\s+(BLOCK_\w+|ENTITY_\w+)\s+(\d+)\.0", re.MULTILINE)
REFLECTIVITY_COUNT_RE = re.compile(r"^#define\s+REFLECTIVITY_COUNT\s+(\d+)", re.MULTILINE)
REFLECTIVITY_BASE_RE = re.compile(r"^#define\s+REFLECTIVITY_INDEX_BASE\s+(\d+)", re.MULTILINE)


def check_ids() -> None:
    ids_source = text(SHADERS / "common" / "ids.glsl")

    count = int(REFLECTIVITY_COUNT_RE.search(ids_source).group(1))
    base = int(REFLECTIVITY_BASE_RE.search(ids_source).group(1))

    block_ids = {int(value) for value in BLOCK_ID_RE.findall(text(SHADERS / "block.properties"))}
    entity_ids = {int(value) for value in ENTITY_ID_RE.findall(text(SHADERS / "entity.properties"))}
    defines = {name: int(value) for name, value in DEFINE_ID_RE.findall(ids_source)}

    defined_block_ids = {value for name, value in defines.items() if name.startswith("BLOCK_")}
    defined_entity_ids = {value for name, value in defines.items() if name.startswith("ENTITY_")}

    # ids above the base index the reflectivity table, one entry each, so they
    # are checked as a group instead of needing a define of their own
    feature_ids = {value for value in block_ids if value <= base}
    reflectivity_ids = sorted(value for value in block_ids if value > base)

    for value in sorted(feature_ids - defined_block_ids):
        errors.append(f"block.properties: block.{value} has no define in common/ids.glsl")
    for value in sorted(defined_block_ids - block_ids):
        errors.append(f"ids.glsl: BLOCK_ id {value} is not defined in block.properties")
    for value in sorted(entity_ids - defined_entity_ids):
        errors.append(f"entity.properties: entity.{value} has no define in common/ids.glsl")
    for value in sorted(defined_entity_ids - entity_ids):
        errors.append(f"ids.glsl: ENTITY_ id {value} is not defined in entity.properties")
    if len(reflectivity_ids) != count - 1:
        errors.append(
            f"block.properties: {len(reflectivity_ids)} reflectivity ids, "
            f"REFLECTIVITY_COUNT is {count} (index 0 is the default entry)"
        )
    if reflectivity_ids and reflectivity_ids[-1] > base + count - 1:
        errors.append(
            f"block.properties: block.{reflectivity_ids[-1]} exceeds the table "
            f"(highest valid id is {base + count - 1})"
        )

    # count only the entries of the initialiser, so a standalone const vec3
    # elsewhere in the same file is not mistaken for a table row
    table = text(SHADERS / "common" / "blockReflectivity.glsl")
    body = table.split("const vec3 BLOCK_REFLECTIVITY[", 1)[-1].split(");", 1)[0]
    entries = len(re.findall(r"vec3\(", body))
    if entries != count:
        errors.append(f"blockReflectivity.glsl: {entries} entries, expected {count}")

    # numeric block ids must not leak into the shader sources: they belong in
    # block.properties and arrive as a name from common/ids.glsl. 20000 is in the
    # pattern because the reflectivity base is written out in ids.glsl, and the
    # lookbehind stops a match in the middle of a longer number
    id_pattern = re.compile(r"(?<![\w.])(1\d{4}|20000)\.0")
    for path in sources():
        if path.name in {"ids.glsl"}:
            continue
        for number, line in enumerate(text(path).splitlines(), 1):
            if line.strip().startswith("//"):
                continue
            if id_pattern.search(line):
                errors.append(f"{rel(path)}:{number}: raw block id, use a name from common/ids.glsl")


def varying_names(path: Path) -> set[str]:
    pattern = re.compile(r"^\s*(?:flat\s+)?varying\s+\w+\s+(\w+)\s*;")
    found = set()
    for line in text(path).splitlines():
        match = pattern.match(line)
        if match:
            found.add(match.group(1))
    return found


def check_varyings() -> None:
    # a varying has to be declared on both sides. the fragment stage reads it as
    # an input with no source of its own, so a name declared only in the vertex
    # shader still compiles there and then fails at load with "undefined variable"
    for vsh in sorted((SHADERS / "program").glob("*.vsh")):
        fsh = vsh.with_suffix(".fsh")
        if not fsh.exists():
            continue
        vertex = varying_names(vsh)
        fragment = varying_names(fsh)
        code = "\n".join(line for line in text(fsh).splitlines()
                         if not line.strip().startswith("//"))
        for name in sorted(vertex - fragment):
            if re.search(r"\b%s\b" % name, code):
                errors.append(f"{rel(fsh)}: varying '{name}' is used but not declared")
        for name in sorted(fragment - vertex):
            errors.append(f"{rel(vsh)}: varying '{name}' is declared in the fragment stage only")


def check_format() -> None:
    for path in sorted(p for p in SHADERS.rglob("*") if p.is_file()):
        content = text(path)
        for number, line in enumerate(content.splitlines(), 1):
            if "\t" in line:
                errors.append(f"{rel(path)}:{number}: tab character")
                break
        for number, line in enumerate(content.splitlines(), 1):
            if line != line.rstrip():
                errors.append(f"{rel(path)}:{number}: trailing whitespace")
                break
        if content and not content.endswith("\n"):
            errors.append(f"{rel(path)}: missing final newline")


def main() -> int:
    check_includes()
    check_conditionals()
    check_wrappers()
    check_options()
    check_screens()
    check_ids()
    check_varyings()
    check_format()

    for message in errors:
        print(f"error: {message}")
    for message in warnings:
        print(f"warn:  {message}")

    print(f"\n{len(errors)} error(s), {len(warnings)} warning(s)")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
