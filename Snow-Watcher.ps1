param(
    [switch]$Test
)

$headers = @{ "User-Agent" = "SnowshoeLearningScript/1.0" }
$webhookUrl = $env:DISCORD_WEBHOOK_URL

$resorts = @{
    "Snowshoe Mountain, WV" = @(38.4119, -79.9963)
    "Sugar Mountain, NC"    = @(36.1315, -81.8687)
    "Beech Mountain, NC"    = @(36.1954, -81.8781)
}

foreach ($resortName in $resorts.Keys) {
    $lat = $resorts[$resortName][0]
    $lon = $resorts[$resortName][1]

    $point = Invoke-RestMethod -Uri "https://api.weather.gov/points/$lat,$lon" -Headers $headers
    $gridUrl = $point.properties.forecastGridData

    $forecast = Invoke-RestMethod -Uri $gridUrl -Headers $headers
    $props = $forecast.properties

    $totalInches = 0.0
    foreach ($block in $props.snowfallAmount.values) {
        if ($null -ne $block.value) {
            $totalInches += ($block.value / 25.4)
        }
    }

    $tempsF = @()
    foreach ($block in $props.temperature.values) {
        if ($null -ne $block.value) {
            $tempsF += ($block.value * 9 / 5) + 32
        }
    }

    $highF = [math]::Round(($tempsF | Measure-Object -Maximum).Maximum, 1)
    $lowF  = [math]::Round(($tempsF | Measure-Object -Minimum).Minimum, 1)

    if ($Test -and $resortName -like "*Snowshoe*") {
        $totalInches = 8.5
        $highF = 24.0
        $lowF = 12.0
    }

    $totalInches = [math]::Round($totalInches, 2)
    $staysFreezing = $highF -le 32.0

    Write-Host "--- $resortName ---"
    Write-Host "7-day snow total: $totalInches inches"
    Write-Host "7-day temp range: $lowF F to $highF F (Stays <= 32 F: $staysFreezing)"

    if ($totalInches -ge 6.0 -and $staysFreezing) {
        $alertMsg = "POWDER ALERT: ${totalInches}`" of cold, dry snow incoming at $resortName! (Temps $lowF F to $highF F)"
        Write-Host $alertMsg -ForegroundColor Cyan

        if ($webhookUrl) {
            $payload = @{ content = $alertMsg } | ConvertTo-Json
            Invoke-RestMethod -Uri $webhookUrl -Method Post -Body $payload -ContentType "application/json; charset=utf-8" | Out-Null
            Write-Host "Sent alert to Discord!" -ForegroundColor Green
        }
        else {
            Write-Host "Tip: Set `$env:DISCORD_WEBHOOK_URL to send this to Discord."
        }
    }
    elseif ($totalInches -ge 6.0) {
        Write-Host "Heads up: ${totalInches}`" forecasted, but highs reach $highF F (wet/slushy risk)."
    }
    else {
        Write-Host "Status: Below 6.0 inches."
    }
    Write-Host ""
}
