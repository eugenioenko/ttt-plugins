# formatter-findent

Auto-configures [findent](https://ratrabbit.nl/ratrabbit/findent/index.html) as the formatter for Fortran files, both fixed and free form.

## Requirements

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

Install this plugin and `findent` will be automatically configured for `.f`, `.f77`, `.for`, `.f90`, `.f95`, `.f03`, `.f08`, `.f18`, `.fpp`, `.pf` files. Format files with `Ctrl+L F` or enable `editor.formatOnSave` in settings.

## Settings

This plugin sets:
```json
{
  "formatters": {
    "f": "findent",
    "f77": "findent",
    "for": "findent",
    "f90": "findent",
    "f95": "findent",
    "f03": "findent",
    "f08": "findent",
    "f18": "findent",
    "fpp": "findent",
    "pf": "findent"
  }
}
```
