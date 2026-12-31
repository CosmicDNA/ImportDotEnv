# ImportDotEnv

**Automatic `.env` loading for PowerShell, with directory-aware restoration and clickable VS Code links.**

ImportDotEnv finds `.env` files in your current directory and its parents, applies the effective environment variables, and restores previous values when you leave a project. Starting with the upcoming **1.1.0** release, values can also reference other environment variables, including Windows-style `%NAME%` syntax.

## Features

- **Hierarchical configuration:** Parent `.env` files load first; the nearest child definition wins.
- **Variable expansion:** Supports `%NAME%`, `${NAME}`, and `${env:NAME}`.
- **Recursive references:** Variables defined in `.env` can reference other `.env` variables.
- **Circular-reference detection:** Rejects cycles instead of applying a partially expanded configuration.
- **Reliable restoration:** Remembers previously applied values and restores pre-existing process variables when they are no longer managed.
- **Optional `cd` integration:** Automatically refreshes the environment when changing directories.
- **VS Code hyperlinks:** Terminal output links to the source `.env` line.
- **Fast parsing:** Parses multiple `.env` files concurrently before merging them in directory order.

## Requirements

- Windows PowerShell 5.1 or PowerShell 7+
- A terminal supporting ANSI hyperlinks for clickable links (optional)
- VS Code for opening `vscode://` links (optional)

## Install

From [PowerShell Gallery](https://www.powershellgallery.com/packages/ImportDotEnv):

```powershell
Install-Module ImportDotEnv -Scope CurrentUser -AllowClobber
Import-Module ImportDotEnv
```

> **Version note:** Variable expansion requires the new release containing this feature. Until 1.1.0 is published, install the development version from the repository to try it.

To load a local checkout:

```powershell
git clone https://github.com/CosmicDNA/ImportDotEnv.git
Import-Module ./ImportDotEnv/ImportDotEnv.psm1 -Force
```

## Quick start

Create `.env` in your project:

```dotenv
PROJECT_NAME=Compass
ANDROID_SDK=%LOCALAPPDATA%\Android\Sdk
ANDROID_NDK=${ANDROID_SDK}\ndk\29.0.14206865
CLANGFORMAT=${ANDROID_NDK}\toolchains\llvm\prebuilt\windows-x86_64\bin\clang-format.exe
```

From the project directory:

```powershell
Import-DotEnv
$env:ANDROID_SDK
& $env:CLANGFORMAT --version
```

You can also load a particular directory without changing your current location:

```powershell
Import-DotEnv -Path C:\Workspaces\MyProject
```

## Automatic loading when changing directories

Add these lines to your PowerShell profile (`notepad $PROFILE` or `code $PROFILE`):

```powershell
Import-Module ImportDotEnv
Enable-ImportDotEnvCdIntegration
```

Now navigating with `cd`, `sl`, or `Set-Location` refreshes the active `.env` configuration:

```powershell
cd C:\Workspaces\MyProject
cd ..
```

To disable the directory hook:

```powershell
Disable-ImportDotEnvCdIntegration
```

To explicitly restore all variables managed by the module:

```powershell
Import-DotEnv -Unload
```

Disabling the hook does **not** unload currently managed variables; use `-Unload` separately.

## `.env` syntax

Use one assignment per line. Empty lines and lines beginning with `#` are ignored. Whitespace around keys and values is trimmed.

```dotenv
# Literal value
MODE=development

# Existing process environment variable (Windows syntax)
SDK=%LOCALAPPDATA%\Android\Sdk

# Existing process variable (brace syntax)
HOME_COPY=${env:USERPROFILE}

# Reference a variable from the merged .env configuration
NDK=${SDK}\ndk\29.0.14206865

# Multiple levels of references
FORMATTER=${NDK}\toolchains\llvm\prebuilt\windows-x86_64\bin\clang-format.exe
```

| Reference | Meaning |
| --- | --- |
| `%NAME%` | Resolve `NAME` from the merged `.env` configuration or the process environment. |
| `${NAME}` | Same resolution, using brace syntax. |
| `${env:NAME}` | Supported brace form; references are resolved by the module's variable resolver. |

References to variables defined in `.env` use the **effective merged value**. If the same name appears in a parent and child file, the child's value wins.

A direct self-reference can append to a pre-existing value:

```dotenv
PATH=C:\Tools;%PATH%
```

Here `%PATH%` refers to the value captured before ImportDotEnv managed `PATH`, preventing repeated imports from continually appending the same directory. Use care when overriding important variables such as `PATH`.

Undefined references are left as written. Circular references between different `.env` variables cause the import to fail before applying the new configuration. Expansion is text substitution, **not PowerShell expression evaluation**: expressions such as `$(Join-Path ...)` are not executed.

## Parent and child configuration

For example:

```text
Workspaces/
  .env                 # API_HOST=staging.example.test
  MyProject/
    .env               # API_HOST=localhost
    src/
```

Running `Import-DotEnv` from `MyProject/src` loads both files and uses `API_HOST=localhost`.

When you leave the project or explicitly unload, ImportDotEnv restores values that existed before the module managed them, or removes newly introduced variables.

## Commands

| Command | Purpose |
| --- | --- |
| `Import-DotEnv` | Load `.env` files from the current directory and its ancestors. |
| `Import-DotEnv -Path <directory>` | Load for a specific directory. |
| `Import-DotEnv -List` | List active variable names and their defining files. |
| `Import-DotEnv -Unload` | Restore/unset currently managed variables. |
| `Import-DotEnv -Help` | Show command help. |
| `Enable-ImportDotEnvCdIntegration` | Enable automatic loading on directory changes. |
| `Disable-ImportDotEnvCdIntegration` | Remove directory-change integration. |

## VS Code hyperlinks

When ImportDotEnv reports a loaded variable, its name is linked to the defining line of its `.env` file using a `vscode://file/` URL. This is a convenience feature; VS Code is not required to load variables.

## Security notes

`.env` files may contain credentials. Do not commit secrets to a public repository. Add appropriate `.env` files to `.gitignore`, or commit only a sanitized `.env.example`.

ImportDotEnv sets **process environment variables**. Processes started from that shell can inherit them. It does not create permanent Windows user or system environment variables.

## Testing

The project uses [Pester](https://pester.dev/). Run the repository's test script:

```powershell
./scripts/RunTests.ps1
```

The current development implementation passed **36 tests** locally, including eight tests covering variable expansion and restoration.

## Contributing and releases

Development happens in the [`development` branch](https://github.com/CosmicDNA/ImportDotEnv/tree/development). Release changes are merged into `main`; pushing a version tag such as `v1.1.0` triggers the repository's GitHub Actions release workflow.

- [Source and issues](https://github.com/CosmicDNA/ImportDotEnv)
- [PowerShell Gallery](https://www.powershellgallery.com/packages/ImportDotEnv)

## License

See the repository for licensing information.
