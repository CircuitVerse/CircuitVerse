# Set environment variables
$env:NON_ROOT_USERNAME = "root";
$env:NON_ROOT_GROUPNAME = "root";
$env:OPERATING_SYSTEM = "windows";
$env:PWD = (Get-Location).Path;
$env:CURRENT_UID = "0";
$env:CURRENT_GID = "0";

# Check if docker is available
if (Get-Command -Name "docker" -ErrorAction SilentlyContinue) {
    # Remove stale setup markers from an earlier run
    Remove-Item -Force -ErrorAction SilentlyContinue "tmp/setup_complete", "tmp/setup_failed"

    # Run docker-compose up
    docker compose up -d --build
    if ($LASTEXITCODE -ne 0) {
        $upExitCode = $LASTEXITCODE
        Write-Output "docker compose up failed with exit code $upExitCode."
        docker compose down
        exit $upExitCode
    }

    # Run docker-compose exec to boot the image
    docker compose exec web bin/docker/boot
    $bootExitCode = $LASTEXITCODE

    # Run docker-compose down
    docker compose down
    $downExitCode = $LASTEXITCODE
    if ($downExitCode -ne 0) {
        Write-Output "docker compose down failed with exit code $downExitCode."
        if ($bootExitCode -eq 0) { $bootExitCode = $downExitCode }
    }

    if ($bootExitCode -ne 0) {
        Write-Output "Setup or server start failed with exit code $bootExitCode."
        exit $bootExitCode
    }
}
else {
    Write-Output "Docker is not available. Follow this documentation to install docker: https://docs.docker.com/desktop/install/windows-install/"
}
