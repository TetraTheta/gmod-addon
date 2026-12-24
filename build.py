#!/usr/bin/env python3

from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
from collections.abc import Sequence
from dataclasses import dataclass
from pathlib import Path
from typing import Literal

# ============================================================
# Configuration
# ============================================================

SCRIPT_DIR: Path = Path(__file__).resolve().parent
os.chdir(SCRIPT_DIR)

ROOT_WIN: str = "E:/Program Files/Steam/steamapps/common/GarrysMod"
BUILD_DIR: Path = SCRIPT_DIR / ".build"

# ANSI colors
COLOR_RED: str = "\033[31m"
COLOR_GREEN: str = "\033[32m"
COLOR_RESET: str = "\033[0m"

# ============================================================
# Build target definitions
# ============================================================


@dataclass(frozen=True)
class BuildTarget:
    name: str
    display_name: str
    aliases: tuple[str, ...] = ()
    copy_mode: Literal["file", "directory"] = "file"
    source_dir: Path | None = None
    default_destination: Literal["test", "private", "custom"] = "test"


TARGETS: tuple[BuildTarget, ...] = (
    BuildTarget(
        name="cheat-map",
        display_name="Cheat Map",
        aliases=("1", "cheat_map"),
    ),
    BuildTarget(
        name="dark-mode",
        display_name="Dark Mode",
        aliases=("2", "dark_mode"),
        copy_mode="directory",
        source_dir=Path("dark-mode"),
        default_destination="private",
    ),
    BuildTarget(
        name="destructible-doors",
        display_name="Destructible Doors",
        aliases=("3", "destructible_doors"),
    ),
    BuildTarget(
        name="particle-loader",
        display_name="Particle Loader",
        aliases=("4", "particle_loader"),
    ),
    BuildTarget(
        name="private-reserve",
        display_name="Private Reserve",
        aliases=("5", "private_reserve"),
    ),
    BuildTarget(
        name="sc-killfeed",
        display_name="SC Killfeed",
        aliases=("6", "sc_killfeed"),
    ),
    BuildTarget(
        name="sc-tools",
        display_name="SC Tools",
        aliases=("7", "sc_tools"),
    ),
    BuildTarget(
        name="sc-turrets",
        display_name="SC Turrets",
        aliases=("8", "sc_turrets"),
    ),
    BuildTarget(
        name="sc-weapons",
        display_name="SC Weapons",
        aliases=("9", "sc_weapons"),
    ),
    BuildTarget(
        name="subtitle-framework",
        display_name="Subtitle Framework",
        aliases=("10", "subtitle_framework"),
    ),
)

# ============================================================
# Types
# ============================================================

type CopyMode = Literal["file", "directory"]


@dataclass(frozen=True)
class Environment:
    root: Path
    addons: Path
    addons_test: Path
    addons_private: Path
    gmad: Path


@dataclass
class BuildResult:
    target: BuildTarget
    artifact_path: Path | None = None
    source_copy_dir: Path | None = None
    default_copy_dst: Path | None = None
    copy_mode: CopyMode = "file"


# ============================================================
# Logging
# ============================================================


def log(header: str = "INFO", message: str = "") -> None:
    color = ""
    if sys.stdout.isatty():
        if header == "ERROR":
            color = COLOR_RED
        elif header == "INFO":
            color = COLOR_GREEN
    reset = COLOR_RESET if color else ""
    print(f"{color}{header}{reset} {message}")


def error(message: str) -> None:
    log("ERROR", message)


def info(message: str) -> None:
    log("INFO", message)


# ============================================================
# Utilities
# ============================================================


def to_unix_path(path: str) -> Path:
    """
    Convert Windows paths to Unix-style paths when cygpath exists.
    On Windows without cygpath, the original path is preserved.
    """
    cygpath = shutil.which("cygpath")
    if cygpath is not None:
        result = subprocess.run([cygpath, "-u", path], capture_output=True, text=True, check=True)
        path = result.stdout.strip()
    return Path(path)


def sanitize_name(name: str) -> str:
    """Convert a name into a lowercase, filesystem-friendly identifier."""
    result = name.lower()
    result = re.sub(r"[\s-]+", "_", result)
    result = re.sub(r"[^a-z0-9_]", "", result)
    return result


def resolve_target(argument: str) -> BuildTarget | None:
    """Resolve a target from its name or alias."""
    normalized = argument.lower()
    for target in TARGETS:
        if normalized == target.name or normalized in target.aliases:
            return target
    return None


def show_target_prompt() -> tuple[BuildTarget | None, str]:
    print("What do you want to build?", file=sys.stderr)
    for index, target in enumerate(TARGETS, start=1):
        print(f"[{index}] {target.display_name}", file=sys.stderr)
    try:
        raw = input("Choice: ")
    except EOFError:
        return None, ""
    parts = raw.split(maxsplit=1)
    choice = parts[0] if parts else ""
    post_choice = parts[1] if len(parts) > 1 else ""
    return resolve_target(choice), post_choice


def show_post_build_prompt() -> str:
    info("Build finished. What do you want to do next?")
    print("[1] Copy to default destination")
    print("[2] Copy to custom destination")
    print("[3] Do not copy")
    try:
        return input("Choice: ").strip()
    except EOFError:
        return ""


# ============================================================
# Environment
# ============================================================


def initialize_environment() -> Environment:
    root = to_unix_path(ROOT_WIN)
    if not root.is_dir():
        raise RuntimeError(f"GMod is not installed. (missing: {root})")
    addons = root / "garrysmod" / "addons"
    gmad_64 = root / "bin" / "win64" / "gmad.exe"
    gmad_32 = root / "bin" / "gmad.exe"
    if gmad_64.is_file():
        gmad = gmad_64
        info("Using 64bit gmad.exe")
    elif gmad_32.is_file():
        gmad = gmad_32
        info("Using 32bit gmad.exe")
    else:
        raise RuntimeError("gmad.exe not found.")
    return Environment(root=root, addons=addons, addons_test=addons / "test", addons_private=addons / "private", gmad=gmad)


# ============================================================
# Build
# ============================================================


def build_gma(target: BuildTarget, environment: Environment) -> Path:
    """Build a GMA artifact using gmad.exe."""
    BUILD_DIR.mkdir(parents=True, exist_ok=True)
    output_path = BUILD_DIR / f"{sanitize_name(target.name)}.gma"
    subprocess.run([str(environment.gmad), "create", "-folder", str(target.name), "-out", str(output_path)], check=True)
    return output_path


def build_target(target: BuildTarget, environment: Environment) -> BuildResult:
    if target.copy_mode == "directory":
        assert target.source_dir is not None
        source_copy_dir = target.source_dir
        return BuildResult(target=target, source_copy_dir=source_copy_dir, default_copy_dst=environment.addons_private, copy_mode="directory")
    artifact_path = build_gma(target, environment)
    return BuildResult(target=target, artifact_path=artifact_path, default_copy_dst=environment.addons_test, copy_mode="file")


# ============================================================
# Copy
# ============================================================


def copy_recursive(src: Path, dst: Path) -> None:
    """
    Copy the contents of a directory recursively.
    Existing destination files are overwritten.
    """
    if not src.is_dir():
        raise RuntimeError(f"Source directory does not exist: {src}")
    dst.mkdir(parents=True, exist_ok=True)
    for item in src.iterdir():
        destination = dst / item.name
        if item.is_dir():
            shutil.copytree(item, destination, dirs_exist_ok=True)
        else:
            shutil.copy2(item, destination)
    info(f"Copied contents of '{src}' to '{dst}'")


def copy_artifact(src: Path, dst: Path) -> None:
    """Copy a GMA artifact into a destination directory."""
    if not src.is_file():
        raise RuntimeError(f"Artifact does not exist: {src}")
    dst.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src, dst)
    info(f"Copied '{src}' to '{dst}'")


def copy_build_result(result: BuildResult, destination: Path) -> None:
    if result.copy_mode == "directory":
        assert result.source_copy_dir is not None
        copy_recursive(result.source_copy_dir, destination)
    else:
        assert result.artifact_path is not None
        copy_artifact(result.artifact_path, destination)


# ============================================================
# Post-build
# ============================================================


def handle_post_build(result: BuildResult) -> None:
    post_choice = show_post_build_prompt()
    if post_choice == "1":
        assert result.default_copy_dst is not None
        copy_build_result(result, result.default_copy_dst)
    elif post_choice == "2":
        custom_dst = input("Enter custom destination path: ").strip()
        if not custom_dst:
            raise RuntimeError("Destination path is empty.")
        destination = to_unix_path(custom_dst)
        copy_build_result(result, destination)
    elif post_choice == "3":
        if result.copy_mode == "directory":
            assert result.source_copy_dir is not None
            info(f"Skipped copy for '{result.source_copy_dir}'.")
        else:
            assert result.artifact_path is not None
            info(f"Skipped copy. Built artifact remains at '{result.artifact_path}'.")
    else:
        raise RuntimeError("Invalid post-build choice.")


# ============================================================
# Main
# ============================================================


def main(arguments: Sequence[str]) -> int:
    try:
        environment = initialize_environment()
        arg1 = arguments[0] if len(arguments) > 0 else ""
        arg2 = arguments[1] if len(arguments) > 1 else ""
        if not arg1:
            target, auto_post_choice = show_target_prompt()
        else:
            target = resolve_target(arg1)
            auto_post_choice = arg2
        if target is None:
            raise RuntimeError("Invalid choice or argument.")
        info(f"target: {target.name}")
        result = build_target(target, environment)
        if auto_post_choice:
            # Preserve the original script's automatic choice.
            # The post-build handler can also accept this directly.
            handle_post_build_auto(result, auto_post_choice)
        else:
            handle_post_build(result)
        return 0
    except (RuntimeError, OSError, subprocess.SubprocessError) as exc:
        error(str(exc))
        return 1
    except KeyboardInterrupt:
        print()
        error("Interrupted.")
        return 130


def handle_post_build_auto(result: BuildResult, choice: str) -> None:
    if choice == "1":
        assert result.default_copy_dst is not None
        copy_build_result(result, result.default_copy_dst)
    elif choice == "2":
        custom_dst = input("Enter custom destination path: ").strip()
        if not custom_dst:
            raise RuntimeError("Destination path is empty.")
        copy_build_result(result, to_unix_path(custom_dst))
    elif choice == "3":
        if result.copy_mode == "directory":
            assert result.source_copy_dir is not None
            info(f"Skipped copy for '{result.source_copy_dir}'.")
        else:
            assert result.artifact_path is not None
            info(f"Skipped copy. Built artifact remains at '{result.artifact_path}'.")
    else:
        raise RuntimeError("Invalid post-build choice.")


if __name__ == "__main__":
    exit_code = main(sys.argv[1:])
    try:
        input("\nPress any key to continue...")
    except EOFError:
        pass
    sys.exit(exit_code)
