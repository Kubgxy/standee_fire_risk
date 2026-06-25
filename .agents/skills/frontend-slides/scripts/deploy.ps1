param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$InputPath
)

# Colors
function Write-Info ($msg) { Write-Host "ℹ $msg" -ForegroundColor Cyan }
function Write-Success ($msg) { Write-Host "✓ $msg" -ForegroundColor Green }
function Write-Warning ($msg) { Write-Host "⚠ $msg" -ForegroundColor Yellow }
function Write-ErrorMsg ($msg) { Write-Host "✗ $msg" -ForegroundColor Red }

# Validate input
if (!(Test-Path $InputPath)) {
    Write-ErrorMsg "File or directory not found: $InputPath"
    exit 1
}

$resolvedPath = Resolve-Path $InputPath
$resolvedPathStr = $resolvedPath.Path

Write-Host ""
Write-Host "========================================" -ForegroundColor Gray
Write-Host "       Deploy Slides to Vercel          " -ForegroundColor White
Write-Host "========================================" -ForegroundColor Gray
Write-Host ""

# Step 1: Check Vercel CLI
Write-Info "Checking Vercel CLI..."
$vercelCmd = "npx"
$vercelArgs = @("--yes", "vercel")

# Verify if npx is available
if (!(Get-Command npx -ErrorAction SilentlyContinue)) {
    Write-ErrorMsg "Node.js (npx) is required but not installed. Please download from https://nodejs.org"
    exit 1
}
Write-Success "Node.js found"

# Check login status
Write-Info "Checking Vercel login status..."
$loginCheck = & $vercelCmd $vercelArgs whoami 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Warning "You're not logged in to Vercel yet."
    Write-Host "Attempting interactive login now..." -ForegroundColor Yellow
    & $vercelCmd $vercelArgs login
    if ($LASTEXITCODE -ne 0) {
        Write-ErrorMsg "Login failed. Please run 'npx vercel login' manually and try again."
        exit 1
    }
    Write-Success "Logged in to Vercel!"
}

$user = & $vercelCmd $vercelArgs whoami
Write-Success "Logged in as: $user"

# Prepare deploy folder
$cleanupTemp = $false
$deployDir = ""

if (Test-Path -Path $resolvedPathStr -PathType Leaf) {
    # It's a file. Verify it's HTML
    if ($resolvedPathStr -notlike "*.html") {
        Write-ErrorMsg "Input file must be an HTML file."
        exit 1
    }
    
    $cleanupTemp = $true
    # Create temp dir
    $tempDirName = [System.IO.Path]::GetRandomFileName()
    $deployDir = Join-Path $env:TEMP $tempDirName
    New-Item -ItemType Directory -Path $deployDir | Out-Null
    
    # Copy html as index.html
    Copy-Item $resolvedPathStr (Join-Path $deployDir "index.html")
    
    $parentDir = Split-Path $resolvedPathStr
    
    # Parse HTML for local assets and copy them
    Write-Info "Parsing HTML for local assets..."
    $htmlContent = Get-Content $resolvedPathStr -Raw
    
    # Simple regex to find local assets
    # Search for src="...", href="...", url(...)
    $matches = [regex]::Matches($htmlContent, '(src|href|url\()["''"']?([^''"'>\)]+)')
    $referencedFiles = @()
    foreach ($match in $matches) {
        $ref = $match.Groups[2].Value
        if ($ref -notlike "http*" -and $ref -notlike "data:*" -and $ref -notlike "#*" -and $ref -notlike "/*" -and $ref -ne "") {
            $referencedFiles += $ref
        }
    }
    
    $referencedFiles = $referencedFiles | Select-Object -Unique
    
    foreach ($ref in $referencedFiles) {
        $sourceFile = Join-Path $parentDir $ref
        if (Test-Path $sourceFile) {
            $targetFile = Join-Path $deployDir $ref
            $targetDir = Split-Path $targetFile
            if (!(Test-Path $targetDir)) {
                New-Item -ItemType Directory -Path $targetDir | Out-Null
            }
            Copy-Item $sourceFile $targetFile -Recurse -Force
        }
    }
    
    # Also copy assets folder if it exists in parent
    $parentAssets = Join-Path $parentDir "assets"
    if (Test-Path $parentAssets) {
        Copy-Item $parentAssets (Join-Path $deployDir "assets") -Recurse -Force
    }
    
    Write-Info "Single HTML file prepared for deployment..."
} else {
    # It's a directory
    $deployDir = $resolvedPathStr
    if (!(Test-Path (Join-Path $deployDir "index.html"))) {
        Write-ErrorMsg "Folder does not contain an index.html file."
        exit 1
    }
}

# Deploy
Write-Info "Deploying slides..."
$deckName = Split-Path $resolvedPathStr -Leaf
if ($cleanupTemp) {
    $deckName = [System.IO.Path]::GetFileNameWithoutExtension($resolvedPathStr)
}

# Sanitize project name
$deckName = $deckName.ToLower() -replace '[^a-z0-9._-]', '-' -replace '-+', '-' -trim '-'
if ($deckName.Length -gt 100) { $deckName = $deckName.Substring(0, 100) }

# Move temp folder to deckname if temp to preserve deployment name on Vercel
if ($cleanupTemp) {
    $renamedDir = Join-Path $env:TEMP $deckName
    if (Test-Path $renamedDir) { Remove-Item $renamedDir -Recurse -Force }
    Rename-Item $deployDir $deckName
    $deployDir = $renamedDir
}

# Execute vercel deploy
$deployArgs = @("vercel", "deploy", $deployDir, "--yes", "--prod")
$deployProcess = Start-Process -FilePath $vercelCmd -ArgumentList $deployArgs -NoNewWindow -PassThru -RedirectStandardOutput $env:TEMP\vercel_out.txt -RedirectStandardError $env:TEMP\vercel_err.txt
$deployProcess.WaitForExit()

$deployOutput = Get-Content $env:TEMP\vercel_out.txt -Raw
$deployError = Get-Content $env:TEMP\vercel_err.txt -Raw

# Clean up vercel output files
Remove-Item $env:TEMP\vercel_out.txt -ErrorAction SilentlyContinue
Remove-Item $env:TEMP\vercel_err.txt -ErrorAction SilentlyContinue

if ($deployProcess.ExitCode -ne 0) {
    Write-ErrorMsg "Deployment failed:"
    Write-Host $deployOutput -ForegroundColor Red
    Write-Host $deployError -ForegroundColor Red
    if ($cleanupTemp) { Remove-Item $deployDir -Recurse -Force -ErrorAction SilentlyContinue }
    exit 1
}

# Extract URL
$deployUrl = ""
$lines = $deployOutput -split "`r?`n"
foreach ($line in $lines) {
    if ($line -match "https://[a-zA-Z0-9.-]+") {
        $deployUrl = $Matches[0]
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Gray
Write-Host "Slides deployed successfully!" -ForegroundColor Green
Write-Host ""
Write-Host "  Live URL:  $deployUrl" -ForegroundColor White
Write-Host ""
Write-Host "  This URL works on any device — phones, tablets, laptops."
Write-Host "  Share it via Slack, email, text, or anywhere."
Write-Host ""
Write-Host "  Tip: To take it down later, visit https://vercel.com/dashboard"
Write-Host "       and delete the project '$deckName'."
Write-Host "========================================" -ForegroundColor Gray
Write-Host ""

if ($cleanupTemp) {
    Remove-Item $deployDir -Recurse -Force -ErrorAction SilentlyContinue
}
