# Meme-Coin-Seite per Bash starten

## 1. ZIP entpacken

Öffne ein Terminal im entpackten Ordner.

## 2. Skript ausführbar machen

```bash
chmod +x publish.sh
```

## 3. Lokal testen

```bash
./publish.sh serve
```

Danach im Browser öffnen:

```text
http://localhost:8080
```

## 4. Für alle öffentlich machen

Installiert sein müssen `git` und die GitHub CLI `gh`.

```bash
./publish.sh deploy mein-coin
```

Beim ersten Durchlauf öffnet sich die GitHub-Anmeldung. Das Skript erstellt
ein öffentliches Repository, lädt die Seite hoch und aktiviert GitHub Pages.

Spätere Änderungen veröffentlichst du mit demselben Befehl erneut.
