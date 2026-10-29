#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$tokens = $null; $errors = $null
$ast = [Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot 'startAgent.ps1'), [ref]$tokens, [ref]$errors)
if ($errors) { throw ($errors | Out-String) }
$menu = $ast.Find({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Select-Items' }, $true)
. ([scriptblock]::Create($menu.Extent.Text))
function Read-Host { param($Prompt) if (-not $script:answers.Count) { throw 'Unexpected prompt' }; return $script:answers.Dequeue() }
function Set-Answers([string[]]$Values) { $script:answers = [Collections.Generic.Queue[string]]::new(); foreach ($v in $Values) { $script:answers.Enqueue($v) } }
$items = @(@{id='one';label='One'}, @{id='two';label='Two'})
Set-Answers @('2,1,2')
$chosen = @(Select-Items 'Multi' $items 'all')
if ($chosen.Count -ne 2 -or $chosen[0].id -ne 'one') { throw 'Multi-select failed' }
Set-Answers @('')
if (@(Select-Items 'Empty' $items 'all').Count -ne 0) { throw 'Empty selection failed' }
Set-Answers @('9','no','2')
if (@(Select-Items 'Invalid then valid' $items 'none')[0].id -ne 'two') { throw 'Validation failed' }
Set-Answers @('1,2','1')
if (@(Select-Items 'Single' $items 'cancel' -Single).Count -ne 1) { throw 'Single-select failed' }
Set-Answers @('q')
$cancelled = $false
try { Select-Items 'Cancel' $items 'none' } catch [OperationCanceledException] { $cancelled = $true }
if (-not $cancelled) { throw 'Cancellation failed' }
Write-Output '5 menu scenarios passed'
