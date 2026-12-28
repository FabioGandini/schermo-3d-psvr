# Schermo 3D PSVR

Usa il PlayStation VR (PSVR1) come schermo 3D su Windows, per guardare i video 3D aperti in Chrome.
Non servono Steam, SteamVR, controller o programmi da scaricare.

## Cosa serve

- Windows 11 (provato su Windows 11 Pro) e Google Chrome
- PSVR1 con la sua Processor Unit: HDMI dalla scheda video all'ingresso "HDMI PS4", USB al PC
- Schermo del visore impostato su **Estendi** (`Win+P`)

## Installazione

1. Copia i file in una cartella stabile.
2. Chiudi le pagine o i programmi che usano il visore, poi accendilo.
3. Apri PowerShell **come amministratore** in quella cartella ed esegui:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\installa-driver.ps1
   ```

4. Spegni e riaccendi il visore, così il driver diventa attivo.

Lo script assegna il driver WinUSB, già incluso in Windows, **solo** al canale comandi del PSVR
(USB `054C:09AF`, interfaccia 5). Con il driver standard quel canale è in sola lettura e il 3D non si può accendere.
Il driver vale per la porta USB usata: se la cambi, ripeti l'installazione.

Per tornare al driver originale c'è `ripristina-driver.ps1` (non ancora provato).

## Uso

```powershell
powershell -ExecutionPolicy Bypass -File .\avvia.ps1
```

1. **Collega il visore** e scegli "PS VR".
2. Avvia il video nel sito, premi **Scegli il film**, seleziona la scheda e metti il video a schermo intero.
3. **Guarda nel visore**.

| Tasto | Effetto |
|---|---|
| `R` | rimette lo schermo davanti a te |
| `+` `−` o rotella | avvicina e allontana |
| `←` `→` | profondità |
| `↑` `↓` | altezza dell'immagine |
| `0` | azzera profondità e altezza |
| `S` | scambia gli occhi |
| `Esc` | esce |

Formati: 3D affiancato, 3D sopra/sotto, 2D, VR 180° affiancato, VR 360° sopra/sotto.

## Limiti

- Il video deve essere già in 3D: un video normale resta in 2D.
- I siti con protezione anticopia probabilmente mostrano uno schermo nero.
- Segue solo la rotazione della testa, non gli spostamenti.
- iVRy e programmi simili potrebbero richiedere prima il ripristino del driver.

## Come funziona

- `avvia.ps1` apre un piccolo servizio raggiungibile solo da questo PC (`localhost:47853`), mostra la pagina e invia al visore i comandi via WinUSB. Si chiude da solo circa 3 minuti dopo la chiusura della pagina.
- `schermo-3d-psvr.html` cattura la scheda di Chrome, legge i sensori con WebHID e disegna l'immagine per i due occhi con WebGL.

## Crediti

Protocollo del visore e correzione delle lenti ricavati da questi progetti:
[Monado](https://gitlab.freedesktop.org/monado/monado), [OpenHMD](https://github.com/OpenHMD/OpenHMD),
[PSVRFramework](https://github.com/gusmanb/PSVRFramework) e [psvr](https://github.com/thestr4ng3r/psvr).

Progetto non ufficiale, non legato a Sony Interactive Entertainment.
