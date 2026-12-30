# Schermo 3D PSVR

[English](README.md) | **Italiano**

Usa il PlayStation VR (PSVR1) come schermo 3D su Windows, per guardare i video 3D aperti in Chrome.
Non servono Steam, SteamVR, controller o programmi da scaricare.

![La pagina con i tre passi, le regolazioni e l'anteprima](schermate/pagina.png)

*Le schermate sono in inglese e usano una scena di prova disegnata al computer. La lingua si sceglie in alto a destra nella pagina.*

## Cosa serve

- Windows 11 (provato su Windows 11 Pro) e Google Chrome
- PSVR1 con la sua Processor Unit (la scatoletta) e l'alimentatore
- Un'uscita HDMI libera sulla scheda video e una porta USB

## 1. Collegare il visore

1. Collega l'alimentatore alla Processor Unit.
2. Porta un cavo HDMI dalla **scheda video** all'ingresso **HDMI PS4** della Processor Unit.
3. Collega il cavo USB dalla Processor Unit al PC.
4. Attacca il visore alla Processor Unit e accendilo.
5. Premi `Win+P` e scegli **Estendi**. Il visore non deve essere lo schermo principale.

## 2. Installare (una volta sola)

1. Scarica i file con **Code → Download ZIP** ed estraili in una cartella stabile, da non spostare più.
2. Apri PowerShell in quella cartella e crea l'icona sul desktop:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\crea-icona.ps1
   ```

3. Chiudi i programmi che usano il visore, accendilo e fai doppio clic sull'icona **Schermo 3D PSVR**.
4. Se manca il driver, in alto compare **Installa driver**. Premilo e conferma la richiesta di amministratore di Windows.
5. Quando la pagina lo chiede, **spegni e riaccendi il visore**.

Se il pulsante non funziona, puoi installare il driver a mano da PowerShell **come amministratore**, a visore acceso:

```powershell
powershell -ExecutionPolicy Bypass -File .\installa-driver.ps1
```

**Cosa cambia sul PC:** lo script assegna il driver WinUSB, già incluso in Windows, solo al canale comandi del PSVR
(USB `054C:09AF`, interfaccia 5). Con il driver standard quel canale è in sola lettura e il 3D non si può accendere.
Schermo, audio e sensori non vengono toccati. Il driver vale per la porta USB usata: se la cambi, il pulsante ricompare.

## 3. Guardare un video

1. Fai doppio clic sull'icona **Schermo 3D PSVR**, a visore acceso.
2. Premi **1. Collega il visore** e scegli "PS VR". Deve comparire "Visore collegato".
3. Avvia il video in una normale finestra di Chrome, premi **2. Scegli il film** e seleziona quella scheda. Poi metti il video a schermo intero nel sito.
4. Scegli il **Formato** giusto (vedi sotto).
5. Premi **3. Guarda nel visore** e consenti l'uso degli schermi, se Chrome lo chiede.
6. Indossa il visore e premi `R` per centrare lo schermo.

Questa è l'immagine che arriva al visore, una metà per occhio. La curvatura compensa le lenti:

![Immagine inviata al visore](schermate/visore.png)

### Quale formato scegliere

![Come si riconoscono i formati](schermate/formati.png)

| Cosa vedi sul sito | Formato |
|---|---|
| Due immagini affiancate normali | 3D affiancato |
| Due immagini affiancate, quasi quadrate, curve o deformate ai bordi | VR 180° affiancato |
| Due immagini una sopra l'altra | 3D sopra/sotto |
| Due immagini panoramiche una sopra l'altra | VR 360° sopra/sotto |
| Una sola immagine | Video normale 2D |

### Tasti durante la visione

| Tasto | Effetto |
|---|---|
| `R` | rimette lo schermo davanti a te |
| `+` `−` o rotella del mouse | avvicina e allontana |
| `→` `←` | porta l'immagine verso di te o più lontano |
| `↑` `↓` | immagine più alta o più bassa |
| `,` `.` | meno o più nitidezza |
| `K` `L` | distanza tra gli occhi, 1 mm alla volta: aiuta se vedi doppio o ti si affaticano gli occhi |
| `0` | riporta profondità, altezza, nitidezza e distanza occhi ai valori iniziali |
| `S` | scambia gli occhi, se la profondità sembra al contrario |
| `Esc` | esce. Se non risponde, tieni premuto muto sul cavo o fai di nuovo doppio clic sull'icona dell'app |

### Pulsanti sul cavo del visore

| Pulsante | Effetto |
|---|---|
| muto (microfono) | rimette lo schermo davanti a te |
| muto tenuto premuto per circa un secondo | esce dal visore e riporta la pagina sul monitor |
| `+` `−` | avvicina e allontana lo schermo |

`+` e `−` continuano anche a cambiare il volume delle cuffie del visore.

## 4. Giocare con il visore come schermo normale

1. Accendi il visore e fai doppio clic sull'icona **Schermo 3D PSVR**. Puoi chiudere subito la pagina: i passi 1, 2 e 3 non servono.
2. Nelle impostazioni grafiche del gioco scegli il visore come schermo, a 1920×1080.
3. Usa i pulsanti sul cavo per centrare e avvicinare lo schermo.

L'immagine è in 2D. Ogni cambio di dimensione ricentra anche lo schermo. In un punto della regolazione, verso le dimensioni piccole, il visore mostra una rotellina per un paio di secondi: è normale, sparisce da sola.

### Muovere la visuale con la testa

Il movimento della testa può sostituire quello del mouse. Parte sempre spento.

| Pulsante sul cavo | Effetto |
|---|---|
| muto tenuto premuto per circa un secondo | accende o spegne, con un segnale acustico dal PC |
| `+` `−` mentre è acceso | sensibilità |
| muto breve | ricentra lo schermo, come sempre |

- Mentre è acceso lo schermo resta fisso davanti agli occhi. Quando lo spegni torna fermo nella stanza.
- Agisce solo se davanti c'è una finestra a schermo intero. Spegnilo nei menu e nelle mappe, dove muoverebbe il puntatore.
- Provato con Red Dead Redemption 2 (modalità Storia) usando mouse e tastiera. Con un controller collegato il gioco ignora il mouse, e quindi anche la testa: spegni il controller.
- Altri giochi possono ignorare un mouse simulato.
- **Solo giocatore singolo.** Non usarlo nei giochi online: un anti-cheat potrebbe scambiarlo per un trucco.

## File sul PC

Con **Apri un file dal PC** l'app riconosce il formato 3D dal nome del file (per esempio `HSBS`, `Half-OU`, `VR180`) o dalle proporzioni. Se non ci riesce lo dice, e il formato si sceglie a mano.

Sotto l'anteprima compaiono play, pausa, avanti e indietro di 10 secondi e la barra del film. Con il visore indossato:

| Comando | Effetto |
|---|---|
| `Spazio` | pausa e riprendi |
| `A` `D` | indietro e avanti di 10 secondi |
| movimento del mouse | fa comparire i comandi per 3 secondi; clicca i pulsanti o la barra |

Il mouse funziona se si trova sullo schermo del visore.

Le regolazioni fatte su un file valgono solo per i file di quel formato. Quelle abituali tornano quando scegli un video da un sito o riapri la pagina.

## Siti WebXR (sperimentale)

`estensione-webxr` è un'estensione per Chrome che presenta il PSVR alle pagine web come visore WebXR, senza SteamVR. Sposta la finestra di Chrome nel visore, corregge l'immagine per le lenti e passa alla pagina la rotazione della testa.

È una prima prova: **agisce solo sugli [esempi ufficiali di WebXR](https://immersive-web.github.io/webxr-samples/)** e finora è stata provata con un visore simulato, non ancora con uno vero.

1. Apri `chrome://extensions`, attiva **Modalità sviluppatore**, premi **Carica estensione non pacchettizzata** e scegli la cartella `estensione-webxr`.
2. Accendi il visore e apri l'app **Schermo 3D PSVR**: deve restare aperta.
3. Nella pagina dell'estensione premi **Collega il visore**. Le tre righe devono diventare verdi.
4. Apri la [pagina dimostrativa](https://immersive-web.github.io/webxr-samples/immersive-vr-session.html) e premi **Enter VR**.

| Comando | Effetto |
|---|---|
| muto sul cavo, oppure `R` | centra la visuale |
| muto tenuto premuto per circa un secondo, oppure `Esc` | esce e riporta la finestra sul monitor |
| clic del mouse o `Spazio` | seleziona quello che stai guardando |

I controller da tenere in mano e la posizione della testa non sono supportati: viene seguita solo la rotazione.

## Impostazioni salvate

Vicinanza e altezza sono ricordate per ogni formato. Lingua, formato e regolazioni vengono salvati in `Documenti\Schermo 3D PSVR\impostazioni.json`. Per ripartire da zero, cancella quel file a pagina chiusa. La dimensione dello schermo per i giochi è in `dimensione-schermo.txt` e la sensibilità della testa in `sensibilita-testa.txt`, nella stessa cartella.

Nei formati VR 180° e 360° vicinanza e altezza non hanno effetto.

## Se qualcosa non va

| Problema | Cosa fare |
|---|---|
| "Non accetta comandi" | Spegni e riaccendi il visore, poi premi di nuovo 1. Se compare **Installa driver**, premilo. |
| L'elenco dei dispositivi è vuoto | Il visore è spento oppure il cavo USB è scollegato. |
| "Il visore è occupato" | Chiudi SteamVR, iVRy o altre finestre di questa pagina. |
| "Non vedo lo schermo del visore" | Accendi il visore, premi `Win+P` e scegli Estendi. |
| I tasti non rispondono | Fai clic sull'immagine del visore: l'ultimo clic era su un'altra finestra. |
| Immagine schiacciata | Controlla il formato e che il video sia a schermo intero, poi correggi con `↑` e `↓`. |
| Schermo nero | Probabilmente il sito ha una protezione anticopia. |
| L'audio non esce dalle cuffie del visore | Prova a scegliere il visore come uscita audio di Windows. |

In fondo alla pagina, **Dettagli tecnici** mostra i comandi inviati e le proporzioni rilevate.

## Tornare al driver originale

A visore acceso, clic destro su `ripristina-driver.ps1` e **Esegui con PowerShell**. Questo script non è ancora stato provato.
iVRy e programmi simili potrebbero richiedere prima questo ripristino.

## Limiti

- Il video deve essere già in 3D: un video normale resta in 2D.
- Viene seguita solo la rotazione della testa, non gli spostamenti.

## Come funziona

- `avvia.ps1` apre un piccolo servizio raggiungibile solo da questo PC (`localhost:47853`), mostra la pagina, controlla il driver, salva le impostazioni e invia i comandi al visore tramite WinUSB. Legge anche i pulsanti sul cavo. Si chiude da solo circa 3 minuti dopo che hai chiuso la pagina e spento il visore.
- `schermo-3d-psvr.html` cattura la scheda di Chrome, legge i sensori con WebHID e disegna l'immagine per i due occhi con WebGL.

## Crediti

Protocollo del visore e correzione delle lenti ricavati da questi progetti:
[Monado](https://gitlab.freedesktop.org/monado/monado), [OpenHMD](https://github.com/OpenHMD/OpenHMD),
[PSVRFramework](https://github.com/gusmanb/PSVRFramework) e [psvr](https://github.com/thestr4ng3r/psvr).

Progetto non ufficiale, non legato a Sony Interactive Entertainment.
