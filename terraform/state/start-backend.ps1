<#
Запуск хранилища удалённого state: MinIO в Docker вне кластера, бакет с версионированием.
Перед запуском задаются переменные окружения AWS_ACCESS_KEY_ID и AWS_SECRET_ACCESS_KEY
(ключи локального хранилища; в репозиторий не записываются).
#>
param(
    [string]$Name = "gitops06-tfstate-minio",
    [string]$Bucket = "tfstate-230237-v06",
    [string]$Network = "kind"
)
$ErrorActionPreference = "Stop"
if (-not $env:AWS_ACCESS_KEY_ID -or -not $env:AWS_SECRET_ACCESS_KEY) {
    throw "Не заданы AWS_ACCESS_KEY_ID и AWS_SECRET_ACCESS_KEY"
}

if (-not (docker ps -a --quiet --filter "name=^$Name$")) {
    $env:MINIO_ROOT_USER = $env:AWS_ACCESS_KEY_ID
    $env:MINIO_ROOT_PASSWORD = $env:AWS_SECRET_ACCESS_KEY
    docker run -d --name $Name --network $Network -p 127.0.0.1:9006:9000 `
        -v "$Name-data:/data" -e MINIO_ROOT_USER -e MINIO_ROOT_PASSWORD `
        cgr.dev/chainguard/minio:latest server /data | Out-Null
} else {
    docker start $Name | Out-Null
}

$env:MC_HOST_state = "http://$($env:AWS_ACCESS_KEY_ID):$($env:AWS_SECRET_ACCESS_KEY)@${Name}:9000"
$ready = $false
foreach ($attempt in 1..30) {
    docker run --rm --network $Network -e MC_HOST_state cgr.dev/chainguard/minio-client:latest ls state 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { $ready = $true; break }
    Start-Sleep -Seconds 1
}
if (-not $ready) { throw "MinIO не отвечает" }

docker run --rm --network $Network -e MC_HOST_state cgr.dev/chainguard/minio-client:latest mb --ignore-existing "state/$Bucket"
docker run --rm --network $Network -e MC_HOST_state cgr.dev/chainguard/minio-client:latest version enable "state/$Bucket"
