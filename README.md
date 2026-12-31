# ImportDotEnv PowerShell Module

![CI/CD](https://github.com/CosmicDNA/ImportDotEnv/actions/workflows/pester.yml/badge.svg)
[![Coverage](https://img.shields.io/endpoint?url=https://cosmicdna.github.io/ImportDotEnv/coverage.json)](https://cosmicdna.github.io/ImportDotEnv/)
[![PowerShell Gallery](https://img.shields.io/powershellgallery/v/ImportDotEnv?label=PowerShell%20Gallery)](https://www.powershellgallery.com/packages/ImportDotEnv)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

`ImportDotEnv` is a PowerShell module designed to simplify environment variable management using `.env` files. It supports hierarchical loading of `.env` files, automatic unloading/restoration of variables when changing directories (with `cd` integration), variable expansion, and provides helpful console output with VS Code integration.

---

## Features

*   **Hierarchical `.env` Loading**: Loads `.env` files from the current directory up to the root. Variables in child `.env` files override those from parent directories.
*   **Automatic Restoration**: When you navigate away from a directory (or load a new `.env` configuration), variables set by the previous `.env` files are automatically restored to their original values or unset if they were newly created.
*   **`cd` Integration**: Optionally integrates with `Set-Location` (and its aliases `cd`, `sl`) to automatically process `.env` files upon directory changes.
*   **Variable Expansion (1.1.0+)**: Values can reference previously defined `.env` variables or existing environment variables using `%NAME%`, `${NAME}`, or `${env:NAME}` syntax.
*   **Recursive Expansion with Cycle Detection**: Variables can reference other variables that themselves reference variables, with automatic protection against circular references.
*   **Safe `PATH` Handling**: `%PATH%` expands to the value captured **before** ImportDotEnv managed `PATH`, preventing repeated imports from continually appending the same directories.
*   **VS Code Hyperlinks**: Console output for loaded variables includes hyperlinks that can take you directly to the variable definition in your `.env` file within VS Code. Restored variables link to a VS Code search for the variable name.
*   **Manual Invocation**: You can manually trigger `.env` processing for any directory.
*   **`-List` and `-Unload`**: Inspect currently managed variables or explicitly restore all managed variables.
*   **`.env` File Format**:
    *   Supports `VAR=value` assignments.
    *   Lines starting with `#` are treated as comments.
    *   Empty lines are ignored.
    *   Whitespace around variable names and values is trimmed.
    *   Supports variable expansion via `%NAME%`, `${NAME}`, and `${env:NAME}` (1.1.0+).

## Preview

<p align="center">
  <img src="https://github.com/user-attachments/assets/6dbc49e9-3561-4e3a-87b9-9d4df208fcac" alt="ImportDotEnv Usage" />
</p>

---

## Installation

### From the PowerShell Gallery

You can install the module directly from the [PowerShell Gallery](https://www.powershellgallery.com/packages/ImportDotEnv):

```powershell
Install-Module -Name ImportDotEnv -Scope CurrentUser -AllowClobber
```

Once installed, open your `$PROFILE` with the command `code $PROFILE` and add:

```powershell
Import-Module ImportDotEnv

# Set the initial environment variables
Import-DotEnv

# Enable cd Integration (Optional: enable if you want variables loaded and unloaded automatically)
Enable-ImportDotEnvCdIntegration
```

> [!IMPORTANT]
> If you already have an older version installed manually (outside `Install-Module`), `Update-Module` will not update it. Remove the old module folder first, then install from the Gallery.
>
> For **Windows PowerShell 5.1**, variable expansion requires **version 1.1.0 or later**. Check with:
> ```powershell
> Get-Module -Name ImportDotEnv -ListAvailable | Select-Object Name, Version
> ```

### Manual Installation

1. Clone this repository:
```powershell
git clone https://github.com/CosmicDNA/ImportDotEnv.git
```

2. Navigate to the module directory:
```powershell
cd ImportDotEnv
```

3. Import the module:
```powershell
Import-Module .\ImportDotEnv.psm1
```

---

## Quick Start Example

A typical `.env` using variable expansion (1.1.0+):

```dotenv
# Windows-native expansion using %NAME%
JAVA_HOME=%LOCALAPPDATA%\Programs\Eclipse Adoptium\jdk-17
ANDROID_HOME=%LOCALAPPDATA%\Android\Sdk
ANDROID_NDK=%ANDROID_HOME%\ndk\29.0.14206865
ADB_DIR=%ANDROID_HOME%\platform-tools
CLANG_FORMAT_DIR=%WINDIR%\System32

# Append tools to the existing PATH without losing system directories
PATH=%PATH%;%ADB_DIR%;%CLANG_FORMAT_DIR%
```

PowerShell-style expansion is also supported:

```dotenv
SDK_ROOT=${env:LOCALAPPDATA}\Android\Sdk
TOOLS_DIR=${SDK_ROOT}\platform-tools
PATH=${env:PATH};${TOOLS_DIR}
```

> [!WARNING]
> Always reference `%PATH%` or `${env:PATH}` when modifying `PATH`. Writing `PATH=C:\my\tools` replaces the entire process `PATH`, removing `System32`, `WindowsApps`, and other directories.

---

## Usage

### Manually Importing Environment Variables

To load environment variables from a `.env` file in the current directory or any parent directory, use the `Import-DotEnv` function:

```powershell
Import-DotEnv
```

This will:

1. Search for `.env` files in the current directory and its parent directories.
2. Load the environment variables from the found `.env` files.
3. Display a colorized output of the loaded variables.

### Variable Expansion Rules (1.1.0+)

| Syntax | Expansion Source |
|---|---|
| `%NAME%` | Windows-style. Checks variables already defined during this import, then the process environment. `%PATH%` refers to the pre-ImportDotEnv `PATH`. |
| `${NAME}` | PowerShell-style. References variables defined in the `.env` hierarchy or the process environment. |
| `${env:NAME}` | Explicit process environment lookup. |

- References are resolved **recursively** (a variable referenced by another variable is expanded too).
- **Cycle detection** prevents infinite loops (e.g. `A=${B}` and `B=${A}`).
- Variables defined earlier in the same `.env` (or in a parent `.env`) are visible to later references.
- **Important ordering note**: The module processes variables in internal hashtable order, not strictly file order. If a variable depends on another variable defined later in the same `.env` file, reference the underlying environment variable directly or keep definitions independent. For `PATH` specifically, `%PATH%` is always safe because it resolves to the snapshot captured before ImportDotEnv modified `PATH`.

### Unloading Variables

To remove/unload the environment variables managed by ImportDotEnv and restore their original values:

```powershell
Import-DotEnv -Unload
```

### Enabling/Disabling `cd` Integration

For automatic `.env` processing when you change directories, you can enable or disable the `cd` integration.

**Enable Integration:**
```powershell
Enable-ImportDotEnvCdIntegration
```
This makes `Set-Location` (and its aliases `cd`, `sl`) automatically manage `.env` files. This is the recommended way to use the module for an interactive shell experience.

**Disable Integration:**
```powershell
Disable-ImportDotEnvCdIntegration
```
This restores `Set-Location`, `cd`, and `sl` to their default PowerShell behavior.

> [!NOTE]
> Disabling the `cd` hook does **not** unload currently managed variables. Use `Import-DotEnv -Unload` separately if you want to clear them.

### Automatic `.env` Processing on Directory Change (with `cd` Integration)

When `cd` integration is enabled (using `Enable-ImportDotEnvCdIntegration`), the module overrides the `Set-Location` cmdlet to automatically load/unload `.env` files when you change directories:

```powershell
cd MyProject
```

This will:

1. Change the directory.
2. Load any `.env` files in the new directory or its parent directories.
3. Unload environment variables from `.env` files in the previous directory.
4. Restore pre-existing variables that were overwritten.

### Listing Active Environment Variables

You can easily see which environment variables are currently managed by `ImportDotEnv`, what their effective values are, and which `.env` files contributed to their settings using the `-List` parameter.

> [!TIP]
> This feature provides a clear, VS Code-friendly table of all variables managed by ImportDotEnv, including clickable hyperlinks for quick navigation and search.

**Usage:**

```powershell
Import-DotEnv -List
```

**Example Output:**

| Environment Variable | Defined In  |
|----------------------|-------------|
| GALLERY_USER         | .env        |
| GALLERY_API_KEY      | .env        |
| ZK_LAYER_PATH        | ..\\.env    |

- **Name**: The environment variable name. In supported terminals (like VS Code or Windows Terminal), this will be a clickable hyperlink that opens a search for the variable in your workspace.
- **Defined In**: Lists the `.env` files that define this variable, shown relative to your current directory. If a variable is defined in multiple `.env` files, each file is listed on a new line.

> [!NOTE]
> The value shown for each variable is the one that took precedence according to the loading hierarchy. If no `.env` configuration is currently active (e.g., after `Import-DotEnv -Unload` or if no `.env` files were found on the last load), a message will be displayed instead of the table.

---

## Command Reference

### `Import-DotEnv`
Loads `.env` files from the current directory and its parents, or manages the active configuration.

| Parameter | Description |
|---|---|
| `-List` | Displays a table of currently managed variables and which `.env` files define them. |
| `-Unload` | Unloads all variables managed by ImportDotEnv and restores original values. |
| `-Help` | Prints concise in-console help with parameters, usage, and examples. |
| `-Path` | *(Optional)* Target a specific directory path to load `.env` files from. |

### `Enable-ImportDotEnvCdIntegration`
Overrides `Set-Location` / `cd` / `sl` to automatically load and unload `.env` files on directory change.

| Parameter | Description |
|---|---|
| `-Silent` | Suppresses the enable confirmation message (useful in `$PROFILE`). |

### `Disable-ImportDotEnvCdIntegration`
Restores `Set-Location`, `cd`, and `sl` to default PowerShell behavior.

---

## Getting Help

> [!TIP]
> You can always get detailed help and usage examples for the main `Import-DotEnv` command directly in your terminal.

### Using the `-Help` Parameter

The `-Help` switch is supported only by the main `Import-DotEnv` command. Use it for quick, in-console help with a summary of parameters, usage, and examples.

**Example:**

```powershell
Import-DotEnv -Help
```

This will print concise help and usage information for the `Import-DotEnv` command.

> [!TIP]
> You can also use PowerShell's `Get-Help` command for more detailed help, including full parameter descriptions and examples:
>
> ```powershell
> Get-Help Import-DotEnv -Full
> ```

> [!NOTE]
> If you see minimal help output, run `Update-Help` to download the latest help content for all modules.

---

## Additional Features

* **Efficient Variable Management:** Only variables that are new, removed, or have changed values are set/unset when changing directories. Unchanged variables are not redundantly reloaded or printed.
* **Smart Output:** The module only prints a ".env file" header if there are actual variable actions for that file. Restoration/unload output is grouped by file, and headers are only shown if there are actions for that file.
* **Pre-existing Variable Restoration:** If a variable existed before any `.env` file was loaded (e.g., a global or user environment variable), it will be restored to its original value when unloading or changing directories, even if it was overwritten by a `.env` file.
* **No Redundant Actions:** The module prevents duplicate or unnecessary file headers and does not print a file header if there are no actions for that file.
* **Accurate Hierarchical Restoration:** When loading multiple `.env` files hierarchically, the original value for each variable is captured before any are set, ensuring correct restoration even in complex scenarios.
* **Hierarchical Precedence:** Child `.env` files override parent `.env` files; when multiple files define the same variable, the closest (most specific) file wins.
* **Windows Path Handling:** Path comparison and normalization fixes for Windows environments (1.1.0+).

---

## Profile Integration Example

A robust `$PROFILE` ordering for Windows PowerShell 5.1 and PowerShell 7:

```powershell
# 1. Initialize prompt / terminal tools first so PATH is fully populated
Import-Module posh-git
oh-my-posh init powershell --config ~\OneDrive\PowerShell\pwsh10k.omp.json | Invoke-Expression

# 2. Initialize PSReadLine (use -Force on 5.1 to replace preloaded 2.0.0)
Import-Module PSReadLine -MinimumVersion 2.2.0 -Force -ErrorAction SilentlyContinue

# 3. ImportDotEnv AFTER prompt tools so $OriginalEnvironment captures the full PATH
if (Get-Module -ListAvailable ImportDotEnv) {
    Import-Module ImportDotEnv
    Import-DotEnv
    Enable-ImportDotEnvCdIntegration -Silent
}
```

---

## Troubleshooting

### `${env:PATH}` appears literally in `$env:PATH`
You are running a version older than 1.1.0 (which did not have variable expansion). Check:
```powershell
Get-Module -Name ImportDotEnv -ListAvailable | Select-Object Name, Version
```
Upgrade via the PowerShell Gallery (remove any manually copied module folder first if `Update-Module` reports that the module was not installed with `Install-Module`).

### Prompt or terminal tools disappear after `cd`
A `.env` line likely replaced `PATH` without referencing the existing value. Use `PATH=%PATH%;...` or `PATH=${env:PATH};...` instead of `PATH=C:\...`. If a parent `.env` exists, check it as well because hierarchical loading processes parent files first.

### Variables reference other variables but are empty
In 1.1.0+, variables are processed in internal order rather than strict file order. If `B=${A}` ends up empty when `A` is defined later in the same file, reference the underlying environment variable directly or avoid intra-file forward references.

---

## Contributing

Contributions are welcome! If you'd like to contribute to this project, please follow these steps:

1. Fork the repository.
2. Create a new branch for your feature or bugfix.
3. Make your changes and commit them.
4. Submit a pull request.

## License

This project is licensed under the MIT License. See the LICENSE file for details.

## Links

- GitHub Repository: https://github.com/CosmicDNA/ImportDotEnv
- PowerShell Gallery: https://www.powershellgallery.com/packages/ImportDotEnv
- Code Coverage: https://cosmicdna.github.io/ImportDotEnv

## Author

- Cosmic DNA
- GitHub: https://github.com/CosmicDNA