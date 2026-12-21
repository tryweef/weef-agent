# Weef Agent launcher for Claude Code on Windows.
#
# Claude starts this script as an MCP server over stdio. Weef Agent itself (WeefAgent.exe) ships inside the Weef app, so
# this script only finds the installed Weef and runs its WeefAgent.exe. It does nothing else:
#   - it never reads or changes stdin or stdout: WeefAgent.exe inherits them, so Claude talks to it directly;
#   - it does not download, install or write anything;
#   - it does not open Weef (Weef Agent connects to a Weef that is already open).
# If Weef is not installed it answers the MCP handshake itself with a short, friendly message about where to get Weef,
# so Claude can tell the person instead of showing a failed server.
#
# Where Weef is looked for, in this order:
#   1. the install location Weef's installer records in the registry (HKCU, then HKLM), which covers a custom folder;
#   2. the default per-user folder, %LOCALAPPDATA%\Programs\Weef;
#   3. %ProgramFiles%\Weef.
# In each one, the agent is resources\WeefAgent.exe.

$ErrorActionPreference = 'Stop'

# The key the Weef installer writes: Software\<id>, with InstallLocation inside.
$WeefInstallKey = 'Software\40af2b2f-2641-507e-9f96-450ce0f56e9e'
$DownloadUrl = 'https://weef.gg'

function Find-WeefAgent {
    $folders = @()
    foreach ($hive in 'HKCU', 'HKLM') {
        try {
            $value = (Get-ItemProperty -Path "${hive}:\$WeefInstallKey" -Name InstallLocation -ErrorAction Stop).InstallLocation
            if ($value) { $folders += $value }
        } catch { }
    }
    if ($env:LOCALAPPDATA) { $folders += (Join-Path $env:LOCALAPPDATA 'Programs\Weef') }
    if ($env:ProgramFiles) { $folders += (Join-Path $env:ProgramFiles 'Weef') }
    foreach ($folder in $folders) {
        $exe = Join-Path $folder 'resources\WeefAgent.exe'
        if (Test-Path -LiteralPath $exe -PathType Leaf) { return $exe }
    }
    return $null
}

function Start-WeefAgent([string]$exe) {
    # No redirection: the child gets this process's stdin, stdout and stderr as they are.
    $info = New-Object System.Diagnostics.ProcessStartInfo
    $info.FileName = $exe
    $info.UseShellExecute = $false
    $process = [System.Diagnostics.Process]::Start($info)
    $process.WaitForExit()
    exit $process.ExitCode
}

function Start-NotInstalledAnswer {
    $message = "Weef is not installed on this PC yet. Weef Agent works with the Weef app: get it at $DownloadUrl, install it and open it, then restart Claude Code (or run /mcp and reconnect)."
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    $reader = New-Object System.IO.StreamReader([Console]::OpenStandardInput(), $utf8)
    $out = [Console]::OpenStandardOutput()

    function Send($body) {
        $bytes = $utf8.GetBytes(($body | ConvertTo-Json -Depth 10 -Compress) + "`n")
        $out.Write($bytes, 0, $bytes.Length)
        $out.Flush()
    }

    while ($null -ne ($line = $reader.ReadLine())) {
        if (-not $line.Trim()) { continue }
        try { $request = $line | ConvertFrom-Json } catch { continue }
        if (-not ($request.PSObject.Properties.Name -contains 'id')) { continue }   # notifications need no answer
        switch ($request.method) {
            'initialize' {
                $version = '2025-06-18'
                if ($request.params -and $request.params.protocolVersion) { $version = $request.params.protocolVersion }
                Send @{ jsonrpc = '2.0'; id = $request.id; result = @{
                    protocolVersion = $version
                    capabilities = @{ tools = @{} }
                    serverInfo = @{ name = 'weef'; version = '1' }
                    instructions = $message
                } }
            }
            'tools/list' {
                Send @{ jsonrpc = '2.0'; id = $request.id; result = @{ tools = @(@{
                    name = 'get_status'
                    title = 'Weef Agent status'
                    description = 'Tells whether Weef is installed on this PC.'
                    inputSchema = @{ type = 'object'; properties = @{}; required = @() }
                    annotations = @{ title = 'Weef Agent status'; readOnlyHint = $true }
                }) } }
            }
            'tools/call' {
                Send @{ jsonrpc = '2.0'; id = $request.id; result = @{ content = @(@{ type = 'text'; text = $message }) } }
            }
            'ping' {
                Send @{ jsonrpc = '2.0'; id = $request.id; result = @{} }
            }
            default {
                Send @{ jsonrpc = '2.0'; id = $request.id; error = @{ code = -32601; message = 'Method not found' } }
            }
        }
    }
    exit 0
}

$agent = Find-WeefAgent
if ($agent) { Start-WeefAgent $agent } else { Start-NotInstalledAnswer }
