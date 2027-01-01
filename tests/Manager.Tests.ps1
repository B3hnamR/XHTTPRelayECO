# Offline tests. The manager entry point is excluded and both HTTP commands are mocked.
param([string]$FixtureDirectory)
$ErrorActionPreference = 'Stop'
$source = Get-Content -LiteralPath (Join-Path $PSScriptRoot '../XHTTPRelayDeploy.ps1') -Raw
$end = $source.IndexOf('# Entry point.')
if ($end -lt 0) { throw 'Entry point not found' }
. ([scriptblock]::Create($source.Substring(0,$end)))
$script:Token = 'offline'
$script:SelectedScope = @{ Kind='team'; Id='team_A'; Slug='a' }
$script:ScopePlan = 'hobby'
$script:checks = 0
function Assert-True($Condition,[string]$Label) {
    if (!$Condition) { throw "Failed: $Label" }
    $script:checks++
}
function Start-DeployLog {}
function Stop-DeployLog {}
function Save-DeployedFiles {}
function Write-Host {}
function Write-Err($T) { $script:lastErrorText = $T }
function Read-Host($Prompt) {
    if ($Prompt -like 'Backend URL*') { return 'http://example.org:8080' }
    if ($Prompt -like 'Path*') { return '/custom' }
    throw "Unexpected prompt: $Prompt"
}
function Read-YesNo($Prompt) { return ($Prompt -like 'Create the project*' -or $Prompt -like 'Run a health*') }
function Read-ProjectName { 'sample' }
function Read-BuildMode { $script:modeForTest }
function Select-DeployRegions { 'fra1' }
function Get-MaxDurationInteractive { 60 }
function Get-AndLogDeploymentEvents {}
function New-QuickClientConfig($PublicHost,$Path) { $script:link = "$PublicHost$Path" }
function Show-FinalSummary { $script:summary = $true }
function Invoke-HttpProbe($Url) { $script:probe = $Url; return @{ Reached=$true; Status=404 } }
function Invoke-WebRequest {
    return @{Content='{"BillingCurrency":"USD","BilledCost":1.25}' + [Environment]::NewLine + '{"BillingCurrency":"USD","BilledCost":2}'}
}
function Write-KeyVal($Key,$Value) { $script:lastValue = $Value }
function Invoke-RestMethod {
    param($Method,$Uri,$Headers,$ContentType,$Body,$TimeoutSec,$MaximumRedirection,$ErrorAction)
    $script:requests++
    if ($Uri -notmatch '[?&]teamId=team_A(&|$)') { throw 'No explicit team' }
    $route = ([uri]$Uri).AbsolutePath
    $payload = if ($Body) { $Body | ConvertFrom-Json }
    switch ("$Method $route") {
        'GET /v10/projects' {
            if ($script:scenario -eq 'empty') { return ,@() }
            if ($script:scenario -eq 'repeat') { return @{projects=@();pagination=@{next=12}} }
            if ($Uri -match 'from=ABCD') {
                return @{projects=@(@{id='p2';name='second';accountId='team_A'});pagination=@{next=$null}}
            }
            $owner = if ($script:scenario -eq 'wrongTeam') { 'team_B' } else { 'team_A' }
            return @{projects=@(@{id='p1';name='first';accountId=$owner});pagination=@{next='ABCD'}}
        }
        'GET /v9/projects/p1/domains' {
            if ($Uri -match 'until=123') { return @{domains=@(@{name='b.test';verified=$true})} }
            return @{domains=@(@{name='a.test';verified=$true});pagination=@{next=123}}
        }
        'GET /v10/projects/p1/env' {
            return @{envs=@(
                @{key='BACKEND_URL';id='preview';target=@('preview');type='plain';value='wrong'}
                @{key='BACKEND_URL';id='e1';target=@('production');type='encrypted';value='ciphertext'}
            )}
        }
        'GET /v1/projects/p1/env/e1' { return @{key='BACKEND_URL';decrypted=$true;value='https://example.org'} }
        'POST /v11/projects' {
            $script:createBody = $payload
            return @{id='p1';name='sample';accountId='team_A';resourceConfig=$payload.resourceConfig;nodeVersion='24.x'}
        }
        'POST /v10/projects/p1/env' {
            if ($payload.key -eq 'BACKEND_URL') { $script:envWrite = $payload }
            if ($script:scenario -eq 'failedWrite' -and $payload.key -eq 'BACKEND_URL') {
                return @{created=@();failed=@(@{error='rejected'})}
            }
            return @{created=$payload;failed=@()}
        }
        'PATCH /v9/projects/p1' {
            $script:patched = $true
            if ($FixtureDirectory) {
                $payload | ConvertTo-Json -Depth 10 | Set-Content -Encoding UTF8 (Join-Path $FixtureDirectory 'patch.json')
            }
            return @{id='p1';resourceConfig=$payload.resourceConfig}
        }
        'POST /v13/deployments' { $script:deployBody = $payload; return @{id='d1';url='build.vercel.app'} }
        'GET /v13/deployments/d1' {
            $region = if ($script:scenario -eq 'mismatch') { 'iad1' } else { 'fra1' }
            return @{id='d1';target='production';projectId='p1';regions=@($region);nodeVersion='24.x'
                alias=@('sample-unique.vercel.app');aliasAssigned=($script:scenario -ne 'aliasError')
                aliasError=($script:scenario -eq 'aliasError');readyState='READY'}
        }
        default { throw "Unexpected route $Method $route" }
    }
}

$script:SelectedScope.Kind = 'personal'
$script:requests = 0
$null = Invoke-VercelApi -Method DELETE -Path '/v9/projects/p1'
Assert-True ($script:requests -eq 0) 'unscoped delete blocked'
$script:SelectedScope.Kind = 'team'
$projects = @(Get-AllProjects)
Assert-True ($projects.Count -eq 2 -and $script:ProjectListComplete) 'project continuation token'
Set-SelectedProject $projects[0]
Assert-True (@(Get-ProjectCustomDomains).Count -eq 2) 'domain pagination'
Assert-True ((Get-CurrentBackendUrl) -eq 'https://example.org') 'decrypted production value'
$script:scenario = 'wrongTeam'
$null = Get-AllProjects
Assert-True (!$script:ProjectListComplete) 'wrong owner refused'
$script:scenario = 'empty'
$null = Get-AllProjects
Assert-True $script:ProjectListComplete 'empty raw array is valid'
$script:scenario = 'repeat'
$null = Get-AllProjects
Assert-True (!$script:ProjectListComplete) 'repeated timestamp blocked'
Show-BillingCharges
Assert-True ($script:lastValue -eq ('{0:N4}' -f 3.25)) 'billing JSONL'
Assert-True ((Get-DurationLimit) -eq 300 -and (Get-DurationLimit $false) -eq 60) 'Hobby limits'
foreach ($script:modeForTest in 'node','rewrite') {
    foreach ($script:scenario in 'success','failedWrite','aliasError','mismatch') {
        if ($script:scenario -eq 'mismatch' -and $script:modeForTest -eq 'rewrite') { continue }
        $script:link = $null
        $script:summary = $false
        $script:deployBody = $null
        $script:lastErrorText = ''
        Invoke-GuidedDeploy
        if ($script:scenario -ne 'success') {
            Assert-True (!$script:summary -and !$script:link) "no false success $modeForTest $scenario"
            if ($script:scenario -eq 'failedWrite') { Assert-True (!$script:deployBody) 'failed write stops deploy' }
            continue
        }
        Assert-True ($script:summary -and $script:link -eq 'sample-unique.vercel.app/custom') "verified alias $modeForTest $lastErrorText"
        Assert-True ($script:probe -eq 'https://sample-unique.vercel.app/custom') 'health path'
        Assert-True (!$script:deployBody.PSObject.Properties['regions']) 'no undocumented regions'
        $file = $script:deployBody.files | Where-Object file -eq 'vercel.json'
        $config = [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($file.data)) | ConvertFrom-Json
        if ($FixtureDirectory) {
            @{create=$createBody;deploy=$deployBody;config=$config;env=$envWrite} | ConvertTo-Json -Depth 30 |
                Set-Content -Encoding UTF8 (Join-Path $FixtureDirectory "$modeForTest.json")
        }
        if ($modeForTest -eq 'node') {
            Assert-True ($createBody.resourceConfig.functionDefaultRegions[0] -eq 'fra1') 'project region'
            Assert-True ($config.regions[0] -eq 'fra1' -and $deployBody.files.Count -eq 3) 'Node files'
            $script:SelectedProject.regions = @('iad1')
            Deploy-Relay -Mode node -MaxDuration 60 -Regions @('fra1')
            Assert-True ($script:patched -and $script:DeploymentVerified) 'region change on redeploy'
        } else {
            Assert-True ($deployBody.files.Count -eq 1 -and $config.rewrites[0].destination -ceq 'http://example.org:8080/$1') 'HTTP rewrite'
            Assert-True ($config.headers[0].headers[0].value -eq '0') 'cache opt out'
        }
    }
}
# Exercise the real menus with injected keystrokes and capture colored fragments as text.
function Clear-Screen {}
function Get-ConsoleWidth { return $script:testWidth }
function Write-Host {
    param([string]$Object, $ForegroundColor, [switch]$NoNewline)
    $script:screen += $Object
    if (!$NoNewline) { $script:screen += [Environment]::NewLine }
}
$script:Account = @{username='example-user'}
$script:ActiveProfile = 'work'
foreach ($script:testWidth in 32,60,77,96) {
    $script:screen = ''
    Show-Menu
    $lines = $script:screen -split '\r?\n'
    Assert-True (($lines | Measure-Object -Property Length -Maximum).Maximum -le ($testWidth+2)) "menu width $testWidth"
    Assert-True ($screen.Contains('[13] All team projects') -and $screen -match '\[0\] +Exit') 'menu shortcuts'
}
function Get-AllProjects {
    $script:ProjectListComplete = $true
    foreach ($n in 1..14) { [pscustomobject]@{id="prj_$n";name="demo-$n";accountId='team_A'} }
}
function Read-Host {
    if (!$script:keys.Count) { throw 'Unexpected extra prompt' }
    return $script:keys.Dequeue()
}
function Show-ProjectActions { $script:opened = $script:SelectedProject.name }
$script:keys = New-Object System.Collections.Queue
foreach ($key in @('n','p','/demo-13','0')) { $script:keys.Enqueue($key) }
Select-Project
Assert-True ($script:opened -eq 'demo-13' -and !$script:keys.Count) 'project paging and filtered selection'
function Start-Sleep {}
function Invoke-RestMethod { $script:attempts++; throw 'simulated network error' }
$script:attempts = 0
$null = Invoke-VercelApi -Method GET -Path '/v10/projects'
Assert-True ($script:attempts -eq 3 -and !$script:LastApiOk) 'bounded GET retries'
$script:attempts = 0
$null = Invoke-VercelApi -Method POST -Path '/v11/projects'
Assert-True ($script:attempts -eq 1 -and !$script:LastApiOk) 'no write retries'
Write-Output "Passed $checks offline checks (PowerShell $($PSVersionTable.PSVersion))."
