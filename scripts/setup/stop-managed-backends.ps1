# Stops only this app's own engine processes (llama-server, sd-*) listening on the
# managed ports. Other programs on those ports are left running.
param([int[]]$Ports = @(8080, 10086))

foreach ($port in $Ports) {
    $conns = Get-NetTCPConnection -State Listen -LocalPort $port -ErrorAction SilentlyContinue
    foreach ($conn in $conns) {
        $proc = Get-Process -Id $conn.OwningProcess -ErrorAction SilentlyContinue
        if (-not $proc) { continue }
        if ($proc.ProcessName -match '^(llama-server|sd-.*|sd)$') {
            Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
        } else {
            Write-Host "  [WARN] Port $port is used by another program ($($proc.ProcessName), pid $($proc.Id)); leaving it running." -ForegroundColor Yellow
        }
    }
}
exit 0
