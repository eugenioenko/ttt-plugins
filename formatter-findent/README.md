# formatter-findent

Auto-configures [findent](https://ratrabbit.nl/ratrabbit/findent/index.html) as the formatter for Fortran files, both fixed and free form.

## Requirements

Requires TTT 2.0.0 or later (for `settings.set_default`).

Install findent via your package manager:
```sh
# Debian/Ubuntu
sudo apt install findent

# macOS
brew install findent

# With pip
pip install findent
```

## Usage

Install this plugin and `findent` will be automatically configured for `.f`, `.F`, `.f77`, `.F77`, `.for`, `.FOR`, `.f90`, `.F90`, `.f95`, `.F95`, `.f03`, `.F03`, `.f08`, `.F08`, `.f18`, `.F18`, `.fpp`, `.FPP`, `.pf`, `.PF` files.

Format files with `Ctrl+L F` at any time. To format on save with `editor.formatOnSave`, also install `lang-fortran` plugin, which registers these extensions as Fortran. Without it, format on save skips these files.

## Settings

This plugin sets:
```json
{
  "formatters": {
    "F": "findent",
    "F03": "findent",
    "F08": "findent",
    "F18": "findent",
    "F77": "findent",
    "F90": "findent",
    "F95": "findent",
    "FOR": "findent",
    "FPP": "findent",
    "PF": "findent",
    "f": "findent",
    "f03": "findent",
    "f08": "findent",
    "f18": "findent",
    "f77": "findent",
    "f90": "findent",
    "f95": "findent",
    "for": "findent",
    "fpp": "findent",
    "pf": "findent"
  }
}
```
