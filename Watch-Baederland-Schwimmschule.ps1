<#
.SYNOPSIS
    Watches the Bäderland "Schwimmschule" course overview for free seats and alerts when a
    chosen location reaches a minimum number of free seats.

.DESCRIPTION
    Periodically calls the AJAX endpoint used by baederland-shop.de to fetch the current
    course list (Kurskategorie 18). The response is JSON, where '#buchung'[0].a[0]
    contains an HTML fragment. That fragment is split into per-course blocks and parsed
    for the course name (div.teaser > h4), the weekday (li.datum > div, "Wochentag: ..."),
    the time span (li.termin), the location (li.standort) and the free seats
    (li.freie-plaetze), building a table with columns Kurs / Wochentag / Termin /
    Standort / FreiePlaetze.

    The result list can be paged: if the fragment contains a
    <a title="nächste Seite"> link, the next page (args[site]=2, 3, ...) is fetched as
    well and all pages are concatenated into a single table before being displayed.

    On every poll the table is printed. A course row triggers an alert only if the WHOLE
    combination matches: FreiePlaetze -ge -MinSeats AND (if given) -Kurs AND (if given)
    -Wochentag AND (if given) -Standort. -Kurs/-Wochentag/-Standort are arrays: an array
    matches a row if ANY of its entries is contained (case-insensitively, substring match)
    in the row's corresponding field - e.g. -Standort "Ohlsdorf" matches the row value
    "Familienbad Ohlsdorf", and -Wochentag "Samstag" matches the row value
    "Samstag, Sonntag". An omitted/empty/null array is treated as "matches everything"
    for that field. If none of -Kurs/-Wochentag/-Standort/-MinSeats are specified at all,
    no alerting is performed (table-only mode) to avoid alerting on every single row.

    When a match is found, the console window is flashed and a Windows system sound is
    played repeatedly until a key is pressed (or a repeat limit is reached), after which
    normal polling continues.

.PARAMETER Kurs
    Array of course-name substrings to watch for, e.g. "Bronze", "Silber". Case-insensitive
    contains-match against the row's Kurs field. Empty/omitted matches any course.

.PARAMETER Wochentag
    Array of weekday substrings to watch for, e.g. "Samstag", "Sonntag". Case-insensitive
    contains-match against the row's Wochentag field (which may list several days, e.g.
    "Samstag, Sonntag"). Empty/omitted matches any weekday.

.PARAMETER Standort
    Array of location substrings to watch for, e.g. "Ohlsdorf", "Parkbad". Case-insensitive
    contains-match against the row's Standort field (e.g. "Ohlsdorf" matches
    "Familienbad Ohlsdorf"). Empty/omitted matches any location.

.PARAMETER MinSeats
    Minimum number of free seats (FreiePlaetze) required for a row to match. Default: 0

.PARAMETER IntervalMinutes
    Polling interval in minutes. Default: 5

.EXAMPLE
    .\Watch-Baederland-Schwimmschule.ps1 -Kurs "Bronze","Silber" -Wochentag "Samstag","Sonntag" -Standort "Ohlsdorf" -MinSeats 1 -IntervalMinutes 5
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string[]]$Kurs = @(),

    [Parameter(Position = 1)]
    [string[]]$Wochentag = @(),

    [Parameter(Position = 2)]
    [string[]]$Standort = @(),

    [Parameter(Position = 3)]
    [int]$MinSeats = 0,

    [Parameter(Position = 4)]
    [int]$IntervalMinutes = 5
)

# ---------------------------------------------------------------------------
# Native interop for flashing the console window
# ---------------------------------------------------------------------------
if (-not ("Native.Window" -as [type])) {
    Add-Type -Namespace Native -Name Window -MemberDefinition @'
[DllImport("user32.dll")]
public static extern bool FlashWindow(IntPtr hwnd, bool bInvert);
'@
}

# ---------------------------------------------------------------------------
# Fetches the raw HTML fragment for one result page from the Bäderland AJAX
# endpoint. Page 1 uses the normal filter submission; pages > 1 additionally
# pass args[site]=<page> (and an empty args[kurstyp_id]) to page through the
# result set, mirroring what the site's own pagination links send.
# ---------------------------------------------------------------------------
function Get-KursHtml {
    param(
        [int]$Site = 1
    )

    $session = New-Object Microsoft.PowerShell.Commands.WebRequestSession

    $timestamp = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
    $today = Get-Date -Format "yyyy-MM-dd"

    if ($Site -le 1) {
        $body = "args%5Bkurskategorie_id%5D=18&args%5Bstandort_id%5D=&args%5Bdatum%5D=$today&phery%5Bmethod%5D=POST&phery%5Bsubmit_id%5D=kurse-filter&phery%5Bremote%5D=get_kurse"
    }
    else {
        $body = "args%5Bkurskategorie_id%5D=18&args%5Bkurstyp_id%5D=&args%5Bstandort_id%5D=&args%5Bdatum%5D=$today&args%5Bsite%5D=$Site&phery%5Bmethod%5D=POST&phery%5Bremote%5D=get_kurse"
    }

    $response = Invoke-WebRequest -UseBasicParsing -Uri "https://www.baederland-shop.de/schwimmschule?_=$timestamp" `
        -Method "POST" `
        -WebSession $session `
        -Headers @{
            "accept"             = "application/json"
            "accept-encoding"    = "gzip, deflate, br, zstd"
            "accept-language"    = "de-DE,de"
            "cache-control"      = "no-cache"
            "pragma"             = "no-cache"
            "x-phery"            = "1"
            "x-requested-with"   = "XMLHttpRequest"
        } `
        -ContentType "application/x-www-form-urlencoded" `
        -Body $body

    $json = $response.Content | ConvertFrom-Json
    return $json.'#buchung'[0].a[0]
}

# ---------------------------------------------------------------------------
# Parses the HTML fragment into a list of course rows: Kurs, Wochentag,
# Termin, Standort, FreiePlaetze. Splits the fragment into per-course
# blocks (one per <div class="col-sm-6 col-md-4 mb-3 px-2" id="kursblock_...">)
# so that fields are correctly associated even if a field is missing/reordered.
# ---------------------------------------------------------------------------
function Parse-Kurse {
    param([Parameter(Mandatory)][string]$Html)

    $blockStarts = [regex]::Matches($Html, '<div\s+class="col-sm-6 col-md-4 mb-3 px-2"\s+id="kursblock_\d+">')

    for ($i = 0; $i -lt $blockStarts.Count; $i++) {
        $start = $blockStarts[$i].Index
        $end = if ($i -lt $blockStarts.Count - 1) { $blockStarts[$i + 1].Index } else { $Html.Length }
        $block = $Html.Substring($start, $end - $start)

        $nameMatch = [regex]::Match($block, '<h4\s+class="mb-3">\s*(.*?)\s*</h4>', 'Singleline')
        $kurs = if ($nameMatch.Success) { [System.Net.WebUtility]::HtmlDecode($nameMatch.Groups[1].Value) } else { $null }

        $freieMatch = [regex]::Match($block, '<li\s+class="freie-plaetze">\s*(.*?)\s*</li>', 'Singleline')
        $numberMatch = if ($freieMatch.Success) { [regex]::Match($freieMatch.Groups[1].Value, '(\d+)') } else { $null }
        $seats = if ($numberMatch -and $numberMatch.Success) { [int]$numberMatch.Value } else { 0 }

        $wochentagMatch = [regex]::Match($block, 'Wochentag:\s*([^<]*)')
        $wochentag = if ($wochentagMatch.Success) { [System.Net.WebUtility]::HtmlDecode($wochentagMatch.Groups[1].Value.Trim()) } else { $null }

        $terminMatch = [regex]::Match($block, '<li\s+class="termin">\s*(.*?)\s*</li>', 'Singleline')
        $termin = if ($terminMatch.Success) { [System.Net.WebUtility]::HtmlDecode($terminMatch.Groups[1].Value.Trim()) } else { $null }

        $standortMatch = [regex]::Match($block, '<li\s+class="standort">\s*(.*?)\s*</li>', 'Singleline')
        $standort = if ($standortMatch.Success) { [System.Net.WebUtility]::HtmlDecode($standortMatch.Groups[1].Value.Trim()) } else { $null }

        [PSCustomObject]@{
            Kurs         = $kurs
            Wochentag    = $wochentag
            Termin       = $termin
            Standort     = $standort
            FreiePlaetze = $seats
        }
    }
}

# ---------------------------------------------------------------------------
# Fetches and parses every result page and concatenates the rows into a
# single array. Follows pagination as long as the fragment contains a
# <a title="nächste Seite"> link (a hard page cap avoids an endless loop
# if the site's markup ever changes).
# ---------------------------------------------------------------------------
function Get-AlleKurse {
    $alleKurse = @()
    $site = 1
    $maxSeiten = 25

    do {
        $html = Get-KursHtml -Site $site
        $alleKurse += @(Parse-Kurse -Html $html)

        $hatNaechsteSeite = $html -match '<a\b[^>]*\btitle\s*=\s*"nächste Seite"'
        $site++
    } while ($hatNaechsteSeite -and $site -le $maxSeiten)

    return $alleKurse
}

# ---------------------------------------------------------------------------
# Flashes the console window and plays a system sound repeatedly until a
# key is pressed or the repeat limit is reached.
# ---------------------------------------------------------------------------
function Start-Alert {
    param(
        [int]$RepeatCount = 60,
        [double]$DelaySeconds = 1.0
    )

    $hwnd = (Get-Process -Id $PID).MainWindowHandle

    Write-Host ""
    Write-Host "*** FREIE PLAETZE VERFÜGBAR! Beliebige Taste drücken, um den Alarm zu stoppen. ***" -ForegroundColor Yellow -BackgroundColor DarkRed

    try {
        Start-Process "https://www.baederland-shop.de/schwimmschule"
    }
    catch {
        Write-Warning "Konnte Browser nicht oeffnen: $($_.Exception.Message)"
    }

    for ($i = 0; $i -lt $RepeatCount; $i++) {
        if ($hwnd -ne [IntPtr]::Zero) {
            [Native.Window]::FlashWindow($hwnd, $true) | Out-Null
        }
        [System.Media.SystemSounds]::Exclamation.Play()

        $waited = [TimeSpan]::Zero
        $step = [TimeSpan]::FromMilliseconds(100)
        while ($waited -lt [TimeSpan]::FromSeconds($DelaySeconds)) {
            if ([Console]::KeyAvailable) {
                [void][Console]::ReadKey($true)
                return
            }
            Start-Sleep -Milliseconds 100
            $waited += $step
        }
    }
}

# ---------------------------------------------------------------------------
# Returns $true if $Value contains (case-insensitively) at least one of the
# entries in $Filters. An empty/null $Filters array always matches (no
# restriction for that field).
# ---------------------------------------------------------------------------
function Test-ArrayContainsMatch {
    param(
        [string]$Value,
        [string[]]$Filters
    )

    if (-not $Filters -or $Filters.Count -eq 0) {
        return $true
    }

    if (-not $Value) {
        return $false
    }

    foreach ($filter in $Filters) {
        if ([string]::IsNullOrWhiteSpace($filter)) { continue }
        if ($Value.IndexOf($filter, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
            return $true
        }
    }

    return $false
}

# ---------------------------------------------------------------------------
# Returns $true only if the whole combination matches a single course row:
# FreiePlaetze -ge MinSeats AND Kurs AND Wochentag AND Standort (each of the
# latter three matching via Test-ArrayContainsMatch, i.e. OR within the array,
# AND across the different parameters).
# ---------------------------------------------------------------------------
function Test-KursAlertMatch {
    param([Parameter(Mandatory)]$Row)

    if ($Row.FreiePlaetze -lt $MinSeats) { return $false }
    if (-not (Test-ArrayContainsMatch -Value $Row.Kurs -Filters $Kurs)) { return $false }
    if (-not (Test-ArrayContainsMatch -Value $Row.Wochentag -Filters $Wochentag)) { return $false }
    if (-not (Test-ArrayContainsMatch -Value $Row.Standort -Filters $Standort)) { return $false }

    return $true
}

# ---------------------------------------------------------------------------
# Builds a one-line human-readable description of the active -Kurs/-Wochentag/
# -Standort/-MinSeats filters (or a "no filters" note) for use as the table
# header / startup banner.
# ---------------------------------------------------------------------------
function Get-FilterBeschreibung {
    if (-not $AlertingAktiv) {
        return "Keine Filter gesetzt - es wird nur die Tabelle angezeigt (kein Alarm)"
    }

    $teile = @()
    $teile += "Kurs: $(if ($Kurs.Count -gt 0) { $Kurs -join ', ' } else { '(alle)' })"
    $teile += "Wochentag: $(if ($Wochentag.Count -gt 0) { $Wochentag -join ', ' } else { '(alle)' })"
    $teile += "Standort: $(if ($Standort.Count -gt 0) { $Standort -join ', ' } else { '(alle)' })"
    $teile += "Min Freie Plätze: $MinSeats"
    return ($teile -join '; ')
}

# ---------------------------------------------------------------------------
# Formats a number of seconds as a mm:ss countdown string, e.g. 65 -> "01:05".
# ---------------------------------------------------------------------------
function Format-Countdown {
    param([int]$TotalSeconds)

    $ts = [TimeSpan]::FromSeconds([Math]::Max(0, $TotalSeconds))
    return ('{0:00}:{1:00}' -f [int]$ts.Minutes, $ts.Seconds)
}

# ---------------------------------------------------------------------------
# Prints the course rows as a table, highlighting (in Green) each individual
# cell that matches its own column's filter - independently of whether the
# rest of the row also matches. Kurs/Wochentag/Standort cells are colored
# when Test-ArrayContainsMatch succeeds for that column's filter;
# FreiePlaetze is colored when it is -ge MinSeats (and -MinSeats -gt 0).
# Termin is never colored since it has no corresponding filter. A cell is
# only ever colored while alerting is active (any filter given at all).
# In addition, if the WHOLE row matches (Test-KursAlertMatch), the entire
# row (including separators/padding) gets a DarkRed background so it stands
# out as an actual alert candidate; cells whose own column filter also
# matches keep their Green foreground on top of that DarkRed background,
# while the rest of the row's cells use a White foreground for readability.
# Format-Table can't color individual cells, so the table is rendered
# manually cell by cell using Write-Host -NoNewline.
# ---------------------------------------------------------------------------
function Write-KursTable {
    param([Parameter(Mandatory)][array]$Kurse)

    $columns = 'Kurs', 'Wochentag', 'Termin', 'Standort', 'FreiePlaetze'

    $widths = @{}
    foreach ($col in $columns) {
        $headerLen = $col.Length
        $maxValueLen = ($Kurse | ForEach-Object { "$($_.$col)".Length } | Measure-Object -Maximum).Maximum
        if (-not $maxValueLen) { $maxValueLen = 0 }
        $widths[$col] = [Math]::Max($headerLen, $maxValueLen)
    }

    $headerLine = ($columns | ForEach-Object { "$_".PadRight($widths[$_]) }) -join '  '
    Write-Host $headerLine -ForegroundColor White
    $separatorLine = ($columns | ForEach-Object { '-' * $widths[$_] }) -join '  '
    Write-Host $separatorLine -ForegroundColor White

    foreach ($row in $Kurse) {
        $cellMatches = @{
            Kurs         = $AlertingAktiv -and ($Kurs.Count -gt 0) -and (Test-ArrayContainsMatch -Value $row.Kurs -Filters $Kurs)
            Wochentag    = $AlertingAktiv -and ($Wochentag.Count -gt 0) -and (Test-ArrayContainsMatch -Value $row.Wochentag -Filters $Wochentag)
            Termin       = $false
            Standort     = $AlertingAktiv -and ($Standort.Count -gt 0) -and (Test-ArrayContainsMatch -Value $row.Standort -Filters $Standort)
            FreiePlaetze = $AlertingAktiv -and ($MinSeats -gt 0) -and ($row.FreiePlaetze -ge $MinSeats)
        }

        $rowMatches = $AlertingAktiv -and (Test-KursAlertMatch -Row $row)

        for ($i = 0; $i -lt $columns.Count; $i++) {
            $col = $columns[$i]
            $cellText = "$($row.$col)".PadRight($widths[$col])

            if ($rowMatches) {
                $fg = if ($cellMatches[$col]) { 'Green' } else { 'White' }
                Write-Host $cellText -ForegroundColor $fg -BackgroundColor DarkRed -NoNewline
            }
            elseif ($cellMatches[$col]) {
                Write-Host $cellText -ForegroundColor Green -NoNewline
            }
            else {
                Write-Host $cellText -NoNewline
            }

            if ($i -lt $columns.Count - 1) {
                if ($rowMatches) {
                    Write-Host '  ' -BackgroundColor DarkRed -NoNewline
                }
                else {
                    Write-Host '  ' -NoNewline
                }
            }
        }
        Write-Host ''
    }
}

# ---------------------------------------------------------------------------
# Main polling loop
# ---------------------------------------------------------------------------
$AlertingAktiv = ($Kurs.Count -gt 0) -or ($Wochentag.Count -gt 0) -or ($Standort.Count -gt 0) -or ($MinSeats -gt 0)

Write-Host "Überwache Baederland Schwimmschule." -ForegroundColor Cyan
Write-Host "$(Get-FilterBeschreibung); Intervall: $IntervalMinutes Minute(n)" -ForegroundColor Cyan
Write-Host "Zum Beenden: Strg+C" -ForegroundColor DarkGray

while ($true) {
    $countdownLine = -1
    try {
        $kurse = @(Get-AlleKurse)

        Clear-Host
        Write-Host "$(Get-FilterBeschreibung)" -ForegroundColor Cyan
        Write-Host "Letzte Aktualisierung: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Cyan
        $countdownLine = [Console]::CursorTop
        Write-Host "Naechste Aktualisierung: $(Format-Countdown -TotalSeconds ($IntervalMinutes * 60))" -ForegroundColor Cyan
        Write-Host ""

        if ($kurse.Count -eq 0) {
            Write-Warning "Keine Kurse gefunden - Antwortformat evtl. geändert oder Session abgelaufen."
        }
        else {
            $sortierteKurse = @($kurse | Sort-Object Standort, @{Expression = 'FreiePlaetze'; Descending = $true })
            Write-KursTable -Kurse $sortierteKurse
            if ($AlertingAktiv) {
                Write-Host ""
                Write-Host "(Grün hervorgehobene Zellen: der jeweilige Filter für diese Spalte trifft auf diese Zelle zu; dunkelrot hinterlegte Zeilen: die GESAMTE Zeile erfüllt alle Filter und loest den Alarm aus)" -ForegroundColor DarkGray
            }
        }

        if ($AlertingAktiv) {
            $match = $kurse | Where-Object { Test-KursAlertMatch -Row $_ }
            if ($match) {
                Start-Alert
            }
        }
    }
    catch {
        Write-Warning "Fehler beim Abrufen/Verarbeiten der Seite: $($_.Exception.Message)"
    }

    $gesamtSekunden = $IntervalMinutes * 60
    for ($restSekunden = $gesamtSekunden; $restSekunden -ge 0; $restSekunden--) {
        if ($countdownLine -ge 0) {
            $originalTop = [Console]::CursorTop
            $originalLeft = [Console]::CursorLeft
            [Console]::SetCursorPosition(0, $countdownLine)
            Write-Host ("Naechste Aktualisierung: {0}   " -f (Format-Countdown -TotalSeconds $restSekunden)) -ForegroundColor Cyan -NoNewline
            [Console]::SetCursorPosition($originalLeft, $originalTop)
        }
        else {
            Write-Host ("`rNaechste Aktualisierung: {0}" -f (Format-Countdown -TotalSeconds $restSekunden)) -ForegroundColor Cyan -NoNewline
        }
        if ($restSekunden -gt 0) {
            Start-Sleep -Seconds 1
        }
    }
    if ($countdownLine -lt 0) {
        Write-Host ""
    }
}
