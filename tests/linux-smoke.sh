#!/usr/bin/env bash
# Offline integration test. Requires Bash and PowerShell 7 on Linux.
set -euo pipefail
[[ $(uname -s) == Linux ]] || { echo "Run this check on Linux." >&2; exit 1; }
command -v pwsh >/dev/null || { echo "Install PowerShell 7 first." >&2; exit 1; }
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
export HOME="$work/home" XDG_DATA_HOME="$work/data" XDG_CONFIG_HOME="$work/config"
export POWERSHELL_TELEMETRY_OPTOUT=1 TERM=dumb
unset USERPROFILE
mkdir -p "$HOME" "$work/project with spaces"
cp "$repo/manager.sh" "$repo/XHTTPRelayDeploy.ps1" "$work/project with spaces/"
cd "$work/project with spaces"
chmod +x manager.sh
bash -n manager.sh
./manager.sh --help > "$work/help"
grep -q 'bash manager.sh' "$work/help"
ln -s "$PWD/manager.sh" "$work/launcher"
printf 'n\nq\n' | timeout 30 "$work/launcher" > "$work/menu"
grep -q 'XHTTP RELAY' "$work/menu"
grep -q 'Goodbye' "$work/menu"
pwsh -NoProfile -File "$repo/tests/Manager.Tests.ps1"

cat > "$work/check.ps1" <<'PS'
$ErrorActionPreference = 'Stop'
$src = Get-Content XHTTPRelayDeploy.ps1 -Raw
. ([scriptblock]::Create($src.Substring(0,$src.IndexOf('# Entry point.'))))
$script:Account = @{id='test';username='test'}
$script:SelectedScope = @{Id='team_test';Slug='example';Kind='team'}
$script:ScriptDir = (Get-Location).Path
$script:Token = 'offline-test'
Save-CurrentToken 'demo'
Save-CurrentToken '.hidden'
if (@(Get-SavedProfiles) -notcontains '.hidden') { throw 'Missing hidden profile' }
$script:Token = $null
if (!(Load-SavedToken 'demo') -or $script:Token -cne 'offline-test') { throw 'Token round trip failed' }
if ((Read-ProfileScopePreference -Name 'demo' -UserId 'test').Id -ne 'team_test') { throw 'Wrong team' }
Save-DeployedFiles -ProjectName demo -VercelJson (Get-VercelJsonRewrite 'http://example.org')
Save-DeployedFiles -ProjectName demo -VercelJson (Get-VercelJson 60 @('fra1')) -Pkg (Get-PackageJson) -RelayJs (Get-RelayJs)
if (!(Test-Path 'projects/demo/node/api/relay.js') -or !(Test-Path 'projects/demo/rewrite/vercel.json')) {
    throw 'Missing snapshots'
}
# The following files belong only to the temporary test home.
$key = Join-Path (Get-ProfilesDir) '.vaultkey'
if (!(Test-Path $key)) { throw 'Missing key' }
if ((stat -c %a $key) -ne '600') { throw 'Unexpected key permissions' }
Set-Content -LiteralPath $key -Value 'invalid' -Force
if (Load-SavedToken 'demo') { throw 'Accepted damaged key' }
Save-CurrentToken 'another'
if ((Get-Content -LiteralPath $key) -ne 'invalid') { throw 'Replaced damaged key' }
Remove-Item -LiteralPath $key -Force
if (Load-SavedToken 'demo') { throw 'Loaded profile without a key' }
Save-CurrentToken 'another'
if (Test-Path $key) { throw 'Replaced missing key' }
PS
pwsh -NoProfile -File "$work/check.ps1" > "$work/results" || { cat "$work/results"; exit 1; }
profiles="$HOME/.xhttp-relay/profiles"
[[ $(stat -c %a "$profiles") == 700 ]]
for path in demo.dat demo.scope.json .hidden.dat .hidden.scope.json; do
    [[ $(stat -c %a "$profiles/$path") == 600 ]]
done
if grep -q 'offline-test' "$profiles/demo.dat"; then exit 1; fi
printf 'n\nq\n' | timeout 30 bash manager.sh > "$work/returning"
grep -q 'saved token profiles' "$work/returning"
grep -q 'Goodbye' "$work/returning"
echo 'Linux launcher, profiles, permissions and snapshots passed.'
