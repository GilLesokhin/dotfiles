# =============================================================================
# Microsoft.PowerShell_profile.ps1 — PowerShell 7 configuration (Windows)
# Loaded from $PROFILE with:
#   . "$HOME\Documents\Work\dotfiles\powershell\Microsoft.PowerShell_profile.ps1"
# =============================================================================

# --- Fix Zed PATH bug (force PowerShell to read Windows registry paths) -----
$machinePath = [System.Environment]::GetEnvironmentVariable("Path", "Machine")
$userPath = [System.Environment]::GetEnvironmentVariable("Path", "User")
$env:Path = [System.Environment]::ExpandEnvironmentVariables("$machinePath;$userPath")

# --- Prompt (Starship) ------------------------------------------------------
# Same starship.toml as zsh/bash in WSL.
$env:STARSHIP_CONFIG = "$HOME\Documents\Work\dotfiles\starship\.config\starship.toml"
Invoke-Expression (&starship init powershell)

# --- Zoxide (smart cd) ------------------------------------------------------
Invoke-Expression (& { (zoxide init powershell | Out-String) })

# --- History and suggestions (zsh options) ----------------------------------
Set-PSReadLineOption -PredictionSource History        # zsh-autosuggestions
Set-PSReadLineOption -HistoryNoDuplicates             # histignorealldups / histfindnodups
Set-PSReadLineOption -MaximumHistoryCount 50000       # HISTSIZE
Set-PSReadLineOption -AddToHistoryHandler {
    param([string]$line)
    if ($line.StartsWith(' ')) { return $false }      # histignorespace
    # zshaddhistory: skip lines whose first word is a command that doesn't exist
    $tokens = $null; $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseInput($line, [ref]$tokens, [ref]$errors)
    $first = $tokens[0]
    if (($first.TokenFlags -band [System.Management.Automation.Language.TokenFlags]::CommandName) -and
        -not (Get-Command $first.Text -ErrorAction Ignore)) { return $false }
    [Microsoft.PowerShell.PSConsoleReadLine]::GetDefaultAddToHistoryOption($line)
}

# --- fzf key bindings and Tab completion (fzf --zsh + fzf-tab) --------------
Import-Module PSFzf
Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r' `
                -PSReadlineChordProvider 'Ctrl+t' `
                -PSReadlineChordSetLocation 'Alt+c'
Set-PSReadLineKeyHandler -Key Tab -ScriptBlock { Invoke-FzfTabCompletion }

# =============================================================================
# Aliases & functions
# =============================================================================

# Remove conflicting PowerShell aliases
$customCommands = @("ls", "la", "lsa", "lt", "lta", "g", "gcm", "gcam", "gcad", "ff")
foreach ($cmd in $customCommands) {
    if (Test-Path "Alias:$cmd") {
        Remove-Item "Alias:$cmd" -Force
    }
}

# --- File system ------------------------------------------------------------
function ls  { eza -lh --group-directories-first --icons=auto @args }
function la  { eza -a --group-directories-first --icons=auto @args }
function lsa { eza -lha --group-directories-first --icons=auto @args }
function lt  { eza --tree --level=2 --long --icons --git @args }
function lta { eza --tree --level=2 --long --icons --git -a @args }

# --- Directory shortcuts ----------------------------------------------------
function .. { Set-Location .. }
function ... { Set-Location ../.. }
function .... { Set-Location ../../.. }

# --- Git --------------------------------------------------------------------
function g    { git @args }
function gcm  { git commit -m @args }
function gcam { git commit -a -m @args }
function gcad { git commit -a --amend @args }

# --- Tools ------------------------------------------------------------------
function c  { opencode @args }
function cx { Clear-Host; claude --permission-mode auto }

# --- cd override with zoxide ------------------------------------------------
function zd {
    param([Parameter(ValueFromRemainingArguments)][string[]]$Path)
    if (-not $Path) { Set-Location ~; return }
    if (Test-Path -LiteralPath $Path[0] -PathType Container) {
        Set-Location -LiteralPath $Path[0]; return
    }
    $global:LASTEXITCODE = 0
    z @Path
    if ($LASTEXITCODE -ne 0) { Write-Host "Error: Directory not found"; return }
    Write-Host "$([char]::ConvertFromUtf32(0xF17A9)) $(Get-Location)"
}
Set-Alias -Name cd -Value zd -Option AllScope -Force

# compdef zd=cd: complete folders only
Register-ArgumentCompleter -CommandName zd, cd -ParameterName Path -ScriptBlock {
    param($commandName, $parameterName, $wordToComplete)
    Get-ChildItem -Path "$wordToComplete*" -Directory -ErrorAction Ignore | ForEach-Object {
        $rel = Resolve-Path -Relative $_.FullName
        $text = if ($rel -match '\s') { "'$rel'" } else { $rel }
        [System.Management.Automation.CompletionResult]::new($text, $_.Name, 'ProviderContainer', $_.FullName)
    }
}

# --- FZF --------------------------------------------------------------------
function ff { fzf --preview 'bat --style=numbers --color=always {}' }
