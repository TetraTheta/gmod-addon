import os
import shutil
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path


def main():
    # Change the working directory to the script's directory.
    script_dir = Path(__file__).resolve().parent
    os.chdir(script_dir)

    # Define target paths.
    target_dir = Path(".luals/addons/garrysmod")
    globals_file = target_dir / "library" / "_globals.lua"

    repo_dir = "glua-api-snippets-lua-language-server-addon"
    repo_url = "https://github.com/luttje/glua-api-snippets/archive/refs/heads/lua-language-server-addon.zip"

    # Create the parent directory if it does not exist.
    target_dir.parent.mkdir(parents=True, exist_ok=True)

    # Create a temporary directory next to the target directory.
    temp_dir = Path(tempfile.mkdtemp(prefix=".glua-def-update.", dir=target_dir.parent))

    try:
        zip_file = temp_dir / "addon.zip"

        # Download the repository archive.
        print("Downloading branch (lua-language-server-addon) from GitHub...")

        urllib.request.urlretrieve(repo_url, zip_file)

        # Extract the downloaded archive.
        print("Extracting archive and preparing files...")

        with zipfile.ZipFile(zip_file, "r") as archive:
            archive.extractall(temp_dir)

        # Validate the downloaded definitions before replacing existing files.
        downloaded_dir = temp_dir / repo_dir
        downloaded_globals = downloaded_dir / "library" / "_globals.lua"

        if not downloaded_globals.is_file():
            print("Error: Downloaded definitions do not contain library/_globals.lua. Operation failed.", file=sys.stderr)
            return 1

        # Replace the existing directory with the downloaded definitions.
        if target_dir.exists():
            if target_dir.is_dir():
                shutil.rmtree(target_dir)
            else:
                target_dir.unlink()

        shutil.move(str(downloaded_dir), str(target_dir))

        # Verify the final destination.
        if not globals_file.is_file():
            print(f"Error: {globals_file} does not exist. Operation failed.", file=sys.stderr)
            return 1

        print("Operation completed successfully!")

        # Wait for a key press when running interactively in a terminal.
        if sys.stdin.isatty():
            try:
                input("Press Enter to continue...")
            except EOFError:
                pass

        return 0

    finally:
        # Always remove the temporary directory.
        shutil.rmtree(temp_dir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
