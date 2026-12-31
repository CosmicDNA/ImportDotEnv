# Pester 5 tests for ImportDotEnv variable expansion.
# Run after applying the ImportDotEnv expansion implementation patch.
BeforeAll {
    $moduleFile = Join-Path (Split-Path $PSScriptRoot -Parent) 'ImportDotEnv.psm1'
    Import-Module $moduleFile -Force -ErrorAction Stop
    $testRoot = Join-Path ([IO.Path]::GetTempPath()) ("ImportDotEnvExpansion-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $testRoot -Force | Out-Null
}

AfterAll {
    Import-DotEnv -Unload
    Remove-Item -LiteralPath $testRoot -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Module ImportDotEnv -Force -ErrorAction SilentlyContinue
}

Describe 'ImportDotEnv variable expansion' {
    BeforeEach {
        Import-DotEnv -Unload
        $caseDir = Join-Path $testRoot ([guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $caseDir -Force | Out-Null
        $env:DOTENV_TEST_EXTERNAL = 'external-value'
    }

    AfterEach {
        Import-DotEnv -Unload
        [Environment]::SetEnvironmentVariable('DOTENV_TEST_EXTERNAL', $null, 'Process')
    }

    It 'expands Windows percent syntax' {
        Set-Content (Join-Path $caseDir '.env') 'DOTENV_TEST_RESULT=%DOTENV_TEST_EXTERNAL%/suffix'
        Import-DotEnv -Path $caseDir
        $env:DOTENV_TEST_RESULT | Should -Be 'external-value/suffix'
    }

    It 'expands both brace syntaxes' {
        Set-Content (Join-Path $caseDir '.env') @(
            'DOTENV_TEST_A=${DOTENV_TEST_EXTERNAL}/a'
            'DOTENV_TEST_B=${env:DOTENV_TEST_EXTERNAL}/b'
        )
        Import-DotEnv -Path $caseDir
        $env:DOTENV_TEST_A | Should -Be 'external-value/a'
        $env:DOTENV_TEST_B | Should -Be 'external-value/b'
    }

    It 'resolves references between variables recursively' {
        Set-Content (Join-Path $caseDir '.env') @(
            'DOTENV_TEST_A=${DOTENV_TEST_B}/a'
            'DOTENV_TEST_B=${DOTENV_TEST_C}/b'
            'DOTENV_TEST_C=base'
        )
        Import-DotEnv -Path $caseDir
        $env:DOTENV_TEST_A | Should -Be 'base/b/a'
    }

    It 'uses child values over parent values' {
        $child = Join-Path $caseDir 'child'
        New-Item -ItemType Directory -Path $child | Out-Null
        Set-Content (Join-Path $caseDir '.env') 'DOTENV_TEST_BASE=parent'
        Set-Content (Join-Path $child '.env') @(
            'DOTENV_TEST_BASE=child'
            'DOTENV_TEST_RESULT=${DOTENV_TEST_BASE}/suffix'
        )
        Import-DotEnv -Path $child
        $env:DOTENV_TEST_RESULT | Should -Be 'child/suffix'
    }

    It 'rejects circular references without partially applying variables' {
        Set-Content (Join-Path $caseDir '.env') @(
            'DOTENV_TEST_A=${DOTENV_TEST_B}'
            'DOTENV_TEST_B=${DOTENV_TEST_A}'
            'DOTENV_TEST_RESULT=should-not-load'
        )
        { Import-DotEnv -Path $caseDir -ErrorAction Stop } | Should -Throw
        [Environment]::GetEnvironmentVariable('DOTENV_TEST_RESULT', 'Process') | Should -BeNullOrEmpty
    }

    It 'restores a pre-existing value after unload' {
        $env:DOTENV_TEST_RESULT = 'original'
        Set-Content (Join-Path $caseDir '.env') 'DOTENV_TEST_RESULT=changed'
        Import-DotEnv -Path $caseDir
        $env:DOTENV_TEST_RESULT | Should -Be 'changed'
        Import-DotEnv -Unload
        $env:DOTENV_TEST_RESULT | Should -Be 'original'
        [Environment]::SetEnvironmentVariable('DOTENV_TEST_RESULT', $null, 'Process')
    }

    It 're-resolves modified files while preserving the original value' {
        $env:DOTENV_TEST_RESULT = 'original'
        $file = Join-Path $caseDir '.env'
        Set-Content $file 'DOTENV_TEST_RESULT=first'
        Import-DotEnv -Path $caseDir
        Set-Content $file 'DOTENV_TEST_RESULT=second'
        Import-DotEnv -Path $caseDir
        $env:DOTENV_TEST_RESULT | Should -Be 'second'
        Import-DotEnv -Unload
        $env:DOTENV_TEST_RESULT | Should -Be 'original'
        [Environment]::SetEnvironmentVariable('DOTENV_TEST_RESULT', $null, 'Process')
    }

    It 'expands a self-reference against the original process value' {
        $env:DOTENV_TEST_RESULT = 'before'
        Set-Content (Join-Path $caseDir '.env') 'DOTENV_TEST_RESULT=after;%DOTENV_TEST_RESULT%'
        Import-DotEnv -Path $caseDir
        $env:DOTENV_TEST_RESULT | Should -Be 'after;before'
        Import-DotEnv -Unload
        $env:DOTENV_TEST_RESULT | Should -Be 'before'
        [Environment]::SetEnvironmentVariable('DOTENV_TEST_RESULT', $null, 'Process')
    }
}
