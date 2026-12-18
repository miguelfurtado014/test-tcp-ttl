<#
.SYNOPSIS
    Testa uma conexão TCP com um TTL definido e identifica o IP que respondeu via ICMP, quando disponível.
.DESCRIPTION
    Cada chamada envia uma sonda ao IP e à porta de destino. Repita com valores
    crescentes de TTL para observar os saltos que respondem ao longo do caminho.
.NOTES
    Versão: 1.0
    Autoria: Emanuel Souza e Miguel Neto
#>

function Test-TcpTtl {
    param([string]$Ip, [int]$Porta, [int]$Ttl, [int]$TimeoutMs = 2000)
    $dst = [Net.IPAddress]::Parse($Ip)
    $u = [Net.Sockets.UdpClient]::new(); $u.Connect($dst, $Porta); $local = $u.Client.LocalEndPoint.Address; $u.Close()
    try { $icmp = [Net.Sockets.Socket]::new('InterNetwork', 'Raw', 'Icmp'); $icmp.Bind([Net.IPEndPoint]::new($local, 0)) }
    catch { $icmp = $null; Write-Warning "Sem Administrador: nao da para ver qual roteador respondeu." }
    $tcp = [Net.Sockets.Socket]::new('InterNetwork', 'Stream', 'Tcp')
    $tcp.Ttl = $Ttl
    $tcp.Bind([Net.IPEndPoint]::new($local, 0))
    $lp = $tcp.LocalEndPoint.Port
    $buf = New-Object byte[] 4096
    $r = "TTL $Ttl -> sem resposta em $TimeoutMs ms"
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $ar = $tcp.BeginConnect($dst, $Porta, $null, $null)
    while ($sw.ElapsedMilliseconds -lt $TimeoutMs) {
        if ($ar.IsCompleted) {
            try { $tcp.EndConnect($ar); $r = "TTL $Ttl -> chegou em $Ip, porta $Porta ABERTA" }
            catch { $r = "TTL $Ttl -> chegou em $Ip, porta $Porta FECHADA (recusou)" }
            break
        }
        if ($icmp -and $icmp.Available) {
            $n = $icmp.Receive($buf); $h = ($buf[0] -band 15) * 4; $o = $h + 8; $t = $o + ($buf[$o] -band 15) * 4
            if ($n -ge $t + 4 -and ($buf[$t] * 256 + $buf[$t + 1]) -eq $lp) {
                $de = [Net.IPAddress]::new([byte[]]$buf[12..15])
                if ($buf[$h] -eq 11) { $r = "TTL $Ttl -> TTL expirou no roteador $de (pacote passou ate aqui)" }
                elseif ($buf[$h] -eq 3) { $r = "TTL $Ttl -> $de respondeu inalcancavel (codigo $($buf[$h + 1]), provavel bloqueio)" }
                if ($buf[$h] -eq 11 -or $buf[$h] -eq 3) { break }
            }
            continue
        }
        Start-Sleep -Milliseconds 10
    }
    "$r ($($sw.ElapsedMilliseconds) ms)"
    $tcp.Close(); if ($icmp) { $icmp.Close() }
}
