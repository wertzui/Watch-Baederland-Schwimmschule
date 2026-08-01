# Watch-Baederland-Schwimmschule

🇬🇧 [English](#english) | 🇩🇪 [Deutsch](#deutsch)

---

## English

A small helper tool that automatically and repeatedly checks the **Bäderland Hamburg "Schwimmschule"** course website for you, and **sounds an alarm as soon as a free spot appears** in a swimming course you are interested in. No more manually reloading the website every few minutes!

> ⚠️ **Disclaimer:** This is an unofficial, privately created tool. It is **not affiliated with, endorsed by, or supported by Bäderland Hamburg**. It only reads the publicly visible course list — it does not book anything for you and does not log in with any account. Use it at your own risk and please be considerate (the default check interval is 5 minutes so the tool does not put unnecessary load on Bäderland's website).

### What does it do?

1. The tool regularly (by default every 5 minutes) fetches the current course list from the Bäderland Schwimmschule page — exactly the same data you would see in your browser at <https://www.baederland-shop.de/schwimmschule>.
2. It shows you a neat table in the window with course name, weekday, time, location and the number of free spots.
3. You can tell the tool which courses, weekdays, locations, and minimum number of free spots you are interested in.
4. As soon as a course matches **all** your criteria and has enough free spots, the tool:
   - flashes the window,
   - plays a repeating alert sound,
   - and automatically opens the booking website in your browser,

   so you can quickly grab the spot before someone else does.
5. Press any key to stop the alarm sound; the tool then keeps watching in the background.

### Requirements

- A Windows PC.
- **PowerShell** (already included in every modern version of Windows — no extra installation needed).
- An internet connection.

### How to download it

1. Go to the project page on GitHub.
2. Click the green **"Code"** button, then **"Download ZIP"**.
3. Once downloaded, right-click the ZIP file and choose **"Extract All..."** to unpack it into a folder of your choice (e.g. your Desktop).

### How to run it (step by step)

1. Open the folder where you extracted the files.
2. Right-click on `Watch-Baederland-Schwimmschule.ps1` and choose **"Run with PowerShell"**.
   - If that menu entry is missing, you can instead:
     1. Click into the address bar of the folder window, type `powershell` and press **Enter**. A blue PowerShell window opens in that folder.
     2. In that window, type `.\Watch-Baederland-Schwimmschule.ps1` and press **Enter**.
3. A window opens showing the current courses and how many seats are free. It will keep updating automatically — you can just leave it running in the background.
4. To stop watching at any time, click into the window and press **Ctrl + C**, or simply close the window.

#### "Running scripts is disabled on this system" error

Windows sometimes blocks PowerShell scripts by default for security reasons. If you see a red error message mentioning an "execution policy", open PowerShell as described above and run this command once (only needed a single time per user account):

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

Confirm with `Y` if asked, then try running the script again.

### Telling it what to watch for (parameters)

By default, if you start the script without any extra options, it will simply **show you the table of all courses** every 5 minutes — no alarm will sound, because you have not told it what you're looking for yet.

To make it alert you, run it with one or more of the following options. You can just type them after the script name, e.g. directly in the PowerShell window:

```powershell
.\Watch-Baederland-Schwimmschule.ps1 -Kurs "Bronze","Silber" -Wochentag "Samstag","Sonntag" -Standort "Alsterschwimmhalle" -MinSeats 1 -IntervalMinutes 5
```

This example means: *"Alert me about Bronze or Silver courses, on Saturday or Sunday, at a location containing 'Alsterschwimmhalle', as soon as at least 1 seat is free, and check every 5 minutes."*

| Option | What it means | Example | Notes |
| --- | --- | --- | --- |
| `-Kurs` | Which course name(s) to look for | `-Kurs "Bronze","Silber"` | Matches if the course name **contains** the text (not case-sensitive). Leave out to match any course. |
| `-Wochentag` | Which weekday(s) to look for | `-Wochentag "Samstag"` | Matches if the listed weekday(s) contain the text. Leave out to match any day. |
| `-Standort` | Which location(s) to look for | `-Standort "Alsterschwimmhalle","Barmbek"` | Matches if the location name contains the text. Leave out to match any location. |
| `-MinSeats` | Minimum number of free seats required | `-MinSeats 2` | Default is `0`, meaning "any number of free seats counts" — but note: no alarm is triggered at all unless at least one of the four options above is set. |
| `-IntervalMinutes` | How often (in minutes) to re-check the website | `-IntervalMinutes 10` | Default is `5` minutes. Please don't set this too low, to be considerate of Bäderland's servers. |

You can combine as many of these options as you like, in any order. If you provide several values for `-Kurs`, `-Wochentag` or `-Standort` (separated by commas), the tool alerts if **any one** of them matches — but all the different options you specified must match together (e.g. the correct course **and** the correct weekday **and** the correct location).

### Frequently asked questions

**Does this book the course for me?**
No. It only watches for availability and opens the booking page in your browser once free seats appear — you still need to complete the booking yourself, as quickly as possible.

**Can I leave it running overnight / while I'm away?**
Yes, that's exactly what it's for. Just make sure your PC does not go to sleep, and that the sound is not muted, if you want to hear the alarm.

**How do I change my search criteria later?**
Stop the tool (`Ctrl + C` or close the window) and start it again with different options.

**Is my data safe? Does this need a login?**
No login or personal data is required or used. The tool only reads the publicly available course list.

### License

This project is released under the [Unlicense](LICENSE) — public domain, use it however you like.

---

## Deutsch

Ein kleines Hilfswerkzeug, das für Sie automatisch und wiederholt die Kursseite der **Bäderland Hamburg "Schwimmschule"** überprüft und **Alarm schlägt, sobald ein freier Platz** in einem Schwimmkurs auftaucht, für den Sie sich interessieren. Kein manuelles Neuladen der Webseite mehr!

> ⚠️ **Hinweis:** Dies ist ein inoffizielles, privat erstelltes Werkzeug. Es steht in **keiner Verbindung zu Bäderland Hamburg** und wird von Bäderland weder unterstützt noch bereitgestellt. Es liest nur die öffentlich sichtbare Kursliste aus — es bucht nichts für Sie und meldet sich mit keinem Benutzerkonto an. Nutzung auf eigenes Risiko; bitte gehen Sie rücksichtsvoll mit der Prüffrequenz um (Standard: alle 5 Minuten), damit die Webseite von Bäderland nicht unnötig belastet wird.

### Was macht das Tool?

1. Das Tool ruft regelmäßig (standardmäßig alle 5 Minuten) die aktuelle Kursliste der Bäderland-Schwimmschule ab — genau dieselben Daten, die Sie auch im Browser unter <https://www.baederland-shop.de/schwimmschule> sehen würden.
2. Es zeigt Ihnen eine übersichtliche Tabelle mit Kursname, Wochentag, Uhrzeit, Standort und Anzahl der freien Plätze im Fenster an.
3. Sie können dem Tool sagen, für welche Kurse, Wochentage, Standorte und welche Mindestanzahl an freien Plätzen Sie sich interessieren.
4. Sobald ein Kurs **alle** Ihre Kriterien erfüllt und genügend freie Plätze hat, wird das Tool:
   - das Fenster aufblinken lassen,
   - einen sich wiederholenden Alarmton abspielen,
   - und automatisch die Buchungsseite in Ihrem Browser öffnen,

   damit Sie sich den Platz schnell sichern können, bevor es jemand anderes tut.
5. Drücken Sie eine beliebige Taste, um den Alarmton zu stoppen; das Tool überwacht danach im Hintergrund weiter.

### Voraussetzungen

- Ein PC mit Windows.
- **PowerShell** (ist bereits in jeder modernen Windows-Version enthalten — keine zusätzliche Installation nötig).
- Eine Internetverbindung.

### Herunterladen

1. Öffnen Sie die Projektseite auf GitHub.
2. Klicken Sie auf den grünen **"Code"**-Button und dann auf **"Download ZIP"**.
3. Klicken Sie nach dem Herunterladen mit der rechten Maustaste auf die ZIP-Datei und wählen Sie **"Alle extrahieren..."**, um die Dateien in einen Ordner Ihrer Wahl zu entpacken (z. B. auf Ihren Desktop).

### Ausführen (Schritt für Schritt)

1. Öffnen Sie den Ordner, in den Sie die Dateien entpackt haben.
2. Klicken Sie mit der rechten Maustaste auf `Watch-Baederland-Schwimmschule.ps1` und wählen Sie **"Mit PowerShell ausführen"**.
   - Falls dieser Menüpunkt fehlt, können Sie alternativ:
     1. In die Adresszeile des Ordnerfensters klicken, `powershell` eintippen und **Enter** drücken. Es öffnet sich ein blaues PowerShell-Fenster in diesem Ordner.
     2. In diesem Fenster `.\Watch-Baederland-Schwimmschule.ps1` eintippen und **Enter** drücken.
3. Es öffnet sich ein Fenster mit den aktuellen Kursen und der Anzahl freier Plätze. Es aktualisiert sich automatisch — Sie können es einfach im Hintergrund laufen lassen.
4. Um die Überwachung jederzeit zu beenden, klicken Sie in das Fenster und drücken Sie **Strg + C**, oder schließen Sie einfach das Fenster.

#### Fehlermeldung "Die Ausführung von Skripts ist auf diesem System deaktiviert"

Windows blockiert PowerShell-Skripte aus Sicherheitsgründen manchmal standardmäßig. Wenn Sie eine rote Fehlermeldung mit dem Begriff "Ausführungsrichtlinie" ("execution policy") sehen, öffnen Sie PowerShell wie oben beschrieben und führen Sie einmalig folgenden Befehl aus (nur einmal pro Benutzerkonto nötig):

```powershell
Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
```

Bestätigen Sie ggf. mit `J` (Ja) und versuchen Sie danach erneut, das Skript zu starten.

### Suchkriterien festlegen (Parameter)

Starten Sie das Skript ohne zusätzliche Optionen, zeigt es standardmäßig einfach alle 5 Minuten **die Tabelle aller Kurse** an — es wird kein Alarm ausgelöst, da Sie noch nicht angegeben haben, wonach Sie suchen.

Um Alarme zu erhalten, starten Sie das Skript mit einer oder mehreren der folgenden Optionen. Sie können diese direkt nach dem Skriptnamen eintippen, z. B. direkt im PowerShell-Fenster:

```powershell
.\Watch-Baederland-Schwimmschule.ps1 -Kurs "Bronze","Silber" -Wochentag "Samstag","Sonntag" -Standort "Alsterschwimmhalle" -MinSeats 1 -IntervalMinutes 5
```

Dieses Beispiel bedeutet: *"Alarmiere mich bei Bronze- oder Silberkursen, am Samstag oder Sonntag, an einem Standort, der 'Alsterschwimmhalle' enthält, sobald mindestens 1 Platz frei ist, und prüfe alle 5 Minuten."*

| Option | Bedeutung | Beispiel | Hinweise |
| --- | --- | --- | --- |
| `-Kurs` | Nach welchem/welchen Kursnamen gesucht werden soll | `-Kurs "Bronze","Silber"` | Trifft zu, wenn der Kursname den Text **enthält** (Groß-/Kleinschreibung egal). Weglassen = jeder Kurs passt. |
| `-Wochentag` | Nach welchem/welchen Wochentag(en) gesucht werden soll | `-Wochentag "Samstag"` | Trifft zu, wenn die angegebenen Wochentage den Text enthalten. Weglassen = jeder Tag passt. |
| `-Standort` | Nach welchem/welchen Standort(en) gesucht werden soll | `-Standort "Alsterschwimmhalle","Barmbek"` | Trifft zu, wenn der Standortname den Text enthält. Weglassen = jeder Standort passt. |
| `-MinSeats` | Mindestanzahl an freien Plätzen | `-MinSeats 2` | Standard ist `0` ("beliebige Anzahl freier Plätze zählt") — aber Achtung: Es wird gar kein Alarm ausgelöst, solange keine der vier obigen Optionen gesetzt ist. |
| `-IntervalMinutes` | Wie oft (in Minuten) die Webseite erneut geprüft wird | `-IntervalMinutes 10` | Standard ist `5` Minuten. Bitte nicht zu niedrig einstellen, aus Rücksicht auf die Server von Bäderland. |

Sie können beliebig viele dieser Optionen in beliebiger Reihenfolge kombinieren. Geben Sie mehrere Werte für `-Kurs`, `-Wochentag` oder `-Standort` an (durch Komma getrennt), alarmiert das Tool, wenn **einer davon** zutrifft — aber alle von Ihnen angegebenen unterschiedlichen Optionen müssen zusammen zutreffen (z. B. der richtige Kurs **und** der richtige Wochentag **und** der richtige Standort).

### Häufige Fragen

**Bucht das Tool den Kurs für mich?**
Nein. Es überwacht nur die Verfügbarkeit und öffnet die Buchungsseite in Ihrem Browser, sobald freie Plätze verfügbar sind — die Buchung müssen Sie selbst so schnell wie möglich abschließen.

**Kann ich es über Nacht bzw. während ich weg bin laufen lassen?**
Ja, genau dafür ist es gedacht. Achten Sie nur darauf, dass Ihr PC nicht in den Ruhezustand wechselt und der Ton nicht stummgeschaltet ist, wenn Sie den Alarm hören möchten.

**Wie ändere ich später meine Suchkriterien?**
Beenden Sie das Tool (`Strg + C` oder Fenster schließen) und starten Sie es erneut mit anderen Optionen.

**Sind meine Daten sicher? Wird ein Login benötigt?**
Es wird kein Login und keine persönlichen Daten benötigt oder verwendet. Das Tool liest lediglich die öffentlich verfügbare Kursliste aus.

### Lizenz

Dieses Projekt steht unter der [Unlicense](LICENSE) — gemeinfrei (Public Domain), Sie können es frei verwenden.
