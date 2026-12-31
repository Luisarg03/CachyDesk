import argparse
import json
import os
from pathlib import Path
import shutil
import stat
import subprocess
import tempfile


ROOT = Path(__file__).resolve().parent
PRESET = Path("/etc/skel/.config")
BASE_FILES = (
    "hypr/hyprland.lua",
    "hypr/xdph.conf",
    "hypr/config/animations.lua",
    "hypr/config/autostart.lua",
    "hypr/config/binds.lua",
    "hypr/config/colors.lua",
    "hypr/config/decorations.lua",
    "hypr/config/environment.lua",
    "hypr/config/inputs.lua",
    "hypr/config/misc.lua",
    "hypr/config/monitors.lua",
    "hypr/config/variables.lua",
    "hypr/config/windowrules.lua",
    "hypr/config/workspaces.lua",
    "noctalia/config.toml",
)
WALLPAPER_SCRIPT = "cachydesk/wallpaper/wallhaven-noctalia.sh"


def pictures_directory():
    if shutil.which("xdg-user-dir"):
        result = subprocess.run(["xdg-user-dir", "PICTURES"], text=True, capture_output=True)
        directory = Path(result.stdout.strip())
        if result.returncode == 0 and directory.is_absolute() and directory != Path.home():
            return directory
    return Path.home() / "Pictures"


def render(profile):
    with tempfile.TemporaryDirectory(prefix="cachydesk-render-") as temporary:
        stage = Path(temporary)
        for name in BASE_FILES:
            source = PRESET / name
            if not source.is_file():
                raise ValueError(f"Missing preset file: {source}. Install the CachyOS Hyprland/Noctalia preset first.")
            destination = stage / name
            destination.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(source, destination)

        result = subprocess.run(
            ["git", "apply", str(ROOT / "desktop.patch")], cwd=stage, text=True, capture_output=True,
        )
        if result.returncode:
            raise ValueError(f"The installed preset does not match desktop.patch:\n{result.stderr.strip()}")

        files = {name: (stage / name).read_bytes() for name in BASE_FILES}

    files["hypr/config/hardware.lua"] = (profile / "monitor.lua").read_bytes()
    noctalia = files["noctalia/config.toml"].decode()
    captures = json.dumps(str(pictures_directory() / "Capturas"), ensure_ascii=False)
    if noctalia.count('"@CAPTURES_DIR@"') != 1:
        raise ValueError("Noctalia's screenshot directory placeholder is missing or ambiguous.")
    noctalia = noctalia.replace('"@CAPTURES_DIR@"', captures)
    brightness = profile / "brightness.toml"
    if brightness.is_file():
        noctalia = f"{noctalia.rstrip()}\n\n{brightness.read_text()}"
    files["noctalia/config.toml"] = noctalia.encode()
    files[WALLPAPER_SCRIPT] = (ROOT / "wallpaper/wallhaven-noctalia.sh").read_bytes()
    files["cachydesk/wallpaper/env.example"] = (ROOT / "wallpaper/env.example").read_bytes()
    return files


def planned_changes(target, files):
    changes = []
    for name, content in files.items():
        destination = target / name
        if destination.resolve() != destination:
            raise ValueError(f"Refusing to follow a symlink: {destination}")
        for parent in destination.parents:
            if parent == target:
                break
            if parent.exists() and not parent.is_dir():
                raise ValueError(f"Expected a directory: {parent}")
        exists = destination.exists()
        if exists and not destination.is_file():
            raise ValueError(f"Expected a regular file: {destination}")
        if exists:
            mode = stat.S_IMODE(destination.stat().st_mode) & 0o777
        else:
            mode = 0o644
        needs_execute = name == WALLPAPER_SCRIPT and not mode & stat.S_IXUSR
        if not exists or destination.read_bytes() != content or needs_execute:
            changes.append((name, content, mode | stat.S_IXUSR if needs_execute else mode, exists))
    return changes


def replace(destination, content, mode):
    destination.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(dir=destination.parent, delete=False) as temporary:
        path = Path(temporary.name)
        try:
            temporary.write(content)
            temporary.close()
            path.chmod(mode)
            path.replace(destination)
        finally:
            path.unlink(missing_ok=True)


def apply_changes(target, changes):
    backup_root = target / ".cachydesk-backups"
    if backup_root.resolve() != backup_root:
        raise ValueError(f"Refusing to follow a symlink: {backup_root}")
    backup_root.mkdir(mode=0o700, parents=True, exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix="restore-", dir=backup_root))
    new_names = []
    for name, _, _, exists in changes:
        if exists:
            backup_path = backup / "previous" / name
            backup_path.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(target / name, backup_path)
        else:
            new_names.append(name)
    (backup / "new-files.txt").write_text("".join(f"{name}\n" for name in new_names))
    print(f"Backup: {backup}", flush=True)
    for name, content, mode, _ in changes:
        replace(target / name, content, mode)


def main():
    parser = argparse.ArgumentParser(description="Preview or restore the CachyDesk desktop overlay.")
    parser.add_argument("--profile", choices=("portable", "benq-ex2710q"), default="portable")
    parser.add_argument("--config-dir", type=Path, default=os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
    parser.add_argument("--keep-binds", action="store_true", help="leave existing Hyprland binds and variables untouched, or use the preset if missing")
    parser.add_argument("--apply", action="store_true", help="write files after backing up existing versions")
    args = parser.parse_args()
    target = args.config_dir.expanduser().resolve()

    try:
        if args.apply and os.geteuid() == 0:
            raise ValueError("Run the restore as your desktop user, never as root.")
        if not args.config_dir.expanduser().is_absolute() or target in {Path("/"), Path.home(), ROOT}:
            raise ValueError("The target must be an absolute configuration directory.")
        if target.exists() and not target.is_dir():
            raise ValueError(f"Expected a configuration directory: {target}")
        files = render(ROOT / "profiles" / args.profile)
        if args.keep_binds:
            for name in ("hypr/config/binds.lua", "hypr/config/variables.lua"):
                if (target / name).exists():
                    del files[name]
                else:
                    files[name] = (PRESET / name).read_bytes()
        changes = planned_changes(target, files)
        print(f"Target: {target} | Profile: {args.profile}")
        for name, _, _, exists in changes:
            print(f"{'replace' if exists else 'create ':7} {name}")
        if not changes:
            print("Nothing to change.")
        elif args.apply:
            apply_changes(target, changes)
        else:
            print("Preview only. Use --apply to write these changes.")
    except (OSError, ValueError) as error:
        parser.exit(1, f"Error: {error}\n")


if __name__ == "__main__":
    main()
