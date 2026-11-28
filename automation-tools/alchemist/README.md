# Alchemist User Guide

The Alchemist is a tool for building component artifacts from JSON recipes. It downloads sources, extracts them, gathers assets and libraries, and packages everything into a compressed artifact.

## Overview

Alchemist recipes are JSON files that define how to build a component. Each recipe contains sources (downloads), assets (files to gather), and libraries (dependencies).

## Asset Handlers

Asset handlers process different types of assets in recipes. Each handler supports specific types and performs operations like copying files, creating archives, or running scripts.

### Available Asset Handlers

#### 1. `local` Handler
**Supported Types:** `dir`, `file`, `merge`, `file-rename`

Handles local file operations - copying directories, files, merging directories, and renaming files.

**Examples:**

```json
{
  "assets": [
    {
      "type": "dir",
      "source": "usr/bin",
      "dest": "bin"
    },
    {
      "type": "file",
      "source": "config/app.ini",
      "dest": "config.ini"
    },
    {
      "type": "merge",
      "source": "share/icons",
      "dest": "icons"
    },
    {
      "type": "file-rename",
      "source": "oldname.txt",
      "dest": "newname.txt"
    }
  ]
}
```

- `dir`: Copies entire directory from source to dest
- `file`: Copies single file from source to dest (basename added automatically)
- `merge`: Merges source directory contents into dest directory (non-recursive)
- `file-rename`: Moves/renames a file from source path to dest path

#### 2. `create` Handler
**Supported Types:** `create`

Creates new files, optionally with content.

**Examples:**

```json
{
  "assets": [
    {
      "type": "create",
      "dest": "version.txt",
      "contents": "Version 1.0.0"
    },
    {
      "type": "create",
      "dest": "empty_config.ini"
    }
  ]
}
```

- Creates a file at dest path
- If `contents` is provided, writes that string to the file
- If `contents` is omitted, creates an empty file

## Recipe Structure

A complete recipe looks like this:

```json
{
  "component_name": [
    {
      "source_url": "https://example.com/download/v{VERSION}/app.tar.gz",
      "source_type": "http",
      "version": "1.0.0",
      "extraction_type": "archive",
      "assets": [
        {
          "type": "dir",
          "source": "bin",
          "dest": "bin"
        },
        {
          "type": "create",
          "dest": "version.txt",
          "contents": "{VERSION}"
        }
      ],
      "libs": [
        {
          "library": "libQt6Core.so.6",
          "runtime_name": "org.kde.Platform",
          "runtime_version": "6.9",
          "dest": "lib"
        }
      ]
    }
  ]
}
```

## Architectures

Alchemist builds for the architecture in `RD_ARCH` (`x86_64` or `aarch64`). When `RD_ARCH` is unset it
defaults to the host's `uname -m`. `RD_ARCH` is exported, so recipes can use `$RD_ARCH` anywhere they use
other variables.

Two optional recipe fields handle architecture differences:

- `"arches": ["x86_64"]` on a source entry builds that entry only for the listed architectures. When the
  first entry of a recipe has `arches` without the current `RD_ARCH`, the whole component is skipped.
- `"<key>_<arch>"` on a source entry replaces `<key>` when building for `<arch>`, for example
  `source_url_aarch64`, `version_aarch64`, `extraction_type_aarch64` or `assets_aarch64`. Entries without
  such keys are used unchanged.

```json
{
  "source_url": "https://github.com/example/app/releases/download/{VERSION}/app-x86_64.AppImage",
  "source_url_aarch64": "https://github.com/example/app/releases/download/{VERSION}/app-aarch64.AppImage",
  "source_type": "github_release",
  "version": "$APP_DESIRED_VERSION",
  "extraction_type": "appimage"
}
```

`x86_64` artifacts are named `<component>.tar.gz`; other architectures are named `<component>-<arch>.tar.gz`.

## Usage

Run the alchemist from the components directory:

```bash
./automation-tools/alchemist/alchemist.sh component_recipe.json
```

The tool will:
1. Parse the recipe
2. Download sources
3. Extract archives
4. Gather assets using appropriate handlers
5. Collect libraries
6. Create the final artifact archive

## Tips

- Use absolute paths for destinations when possible
- Test recipes with small examples first
- Check the `desired_versions.sh` file for version placeholders
- Use the `hunt_libraries.sh` script to find required libraries
- Archives are created in the working directory