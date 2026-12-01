param(
    [Parameter(Mandatory)][string] $MySqlClient,
    [Parameter(Mandatory)][ValidatePattern('^[A-Za-z][A-Za-z0-9_]{0,62}$')][string] $Database,
    [string] $Server = '127.0.0.1',
    [ValidateRange(1, 65535)][int] $Port = 3306,
    [string] $User = 'root',
    [switch] $PromptPassword
)

$ErrorActionPreference = 'Stop'
$MySqlClient = (Get-Command $MySqlClient -CommandType Application).Source
$connection = @('--no-defaults', "--host=$Server", "--port=$Port", "--user=$User", '--default-character-set=utf8mb4')
if ($PromptPassword) { $connection += '-p' }

Push-Location $PSScriptRoot
try {
    & $MySqlClient @connection --execute="CREATE DATABASE $Database CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci"
    if ($LASTEXITCODE -ne 0) { throw 'Could not create the new database. Existing databases are never initialized by this script.' }

    foreach ($script in 'schema.sql', 'fix_columns.sql', 'new-ledger-seed.sql', '26-audit-fixes.sql') {
        & $MySqlClient @connection "--database=$Database" --execute="source $script"
        if ($LASTEXITCODE -ne 0) { throw "Initialization stopped at $script in new database $Database." }
    }
}
finally {
    Pop-Location
}
