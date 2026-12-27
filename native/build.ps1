# Builds game\native\army.windows.x86_64.dll. Needs the Visual Studio C++ tools (cl.exe or clang-cl.exe on the path).
param([string]$Compiler='cl')
$ErrorActionPreference='Stop'
$out=Join-Path $PSScriptRoot '..\game\native'
New-Item -ItemType Directory -Force -Path $out,(Join-Path $PSScriptRoot 'obj') | Out-Null
Push-Location (Join-Path $PSScriptRoot 'obj')
try {
    # /fp:precise keeps every rounding step the engine's own. /Brepro leaves no build time in the file.
    & $Compiler /nologo /std:c++17 /O2 /fp:precise /MT /W3 /EHsc /utf-8 /LD /Brepro ..\ArmyKernel.cpp ..\Cores.cpp /Fe:army.windows.x86_64.dll /link /Brepro /OPT:REF /OPT:ICF
    if($LASTEXITCODE -ne 0){throw 'The build failed.'}
    Copy-Item army.windows.x86_64.dll $out -Force
} finally {Pop-Location}
