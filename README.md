# Meshtastic T-Pager — Channel Wheel

**[Italiano](#italiano) · [English](#english)**

Modifica al firmware [Meshtastic](https://meshtastic.org) per il **LilyGo T-LoRa Pager** (interfaccia classica): mentre scrivi un messaggio, **giri la rotella e scegli il canale** a cui inviarlo.

A [Meshtastic](https://meshtastic.org) firmware modification for the **LilyGo T-LoRa Pager** (classic UI): while writing a message, **turn the wheel to pick the channel** it goes to.

```
┌──────────────────────────────────────┐
│ To: #Squadra (2/4) 3 new     187 left│  ◄ rotella / wheel: ⟳ next · ⟲ previous
│                                      │
│ Arrivo tra 10 minuti_                │
│                                      │
└──────────────────────────────────────┘
```

---

## Italiano

### Cosa fa

Nel firmware originale, per cambiare il destinatario di un messaggio bisogna premere **Tab**, scorrere una lista che mescola canali e nodi, e confermare. Con molti nodi in rete è lento.

Con questa modifica, **nella schermata di scrittura del messaggio**:

| Azione | Risultato |
|---|---|
| Rotella in senso **orario** | passa al canale **successivo** |
| Rotella in senso **antiorario** | torna al canale **precedente** |
| **Pressione** della rotella | invia il messaggio sul canale mostrato (come prima) |
| Frecce **su/giù** o trackball (T-Deck e tastiere) | canale precedente / successivo |
| **Tab** | apre la lista completa canali + nodi, per i messaggi diretti (come prima) |

- In alto vedi sempre il destinatario e la posizione nella lista: `To: #Squadra (2/4)`.
- Se nel canale mostrato ci sono **messaggi non letti**, compare anche il loro numero: `To: #Squadra (2/4) 3 new`. Il conteggio si azzera quando apri la conversazione del canale (o la vista con tutti i messaggi); i canali silenziati non vengono contati.
- La lista **gira in tondo**: dopo l'ultimo canale torna al primo.
- I canali **disabilitati vengono saltati**.
- Se stavi scrivendo un **messaggio diretto** a una persona, il primo scatto della rotella ti porta sul canale.
- Il testo già scritto **non si perde** cambiando canale.
- Include anche una correzione al firmware Meshtastic di sviluppo: senza fix GPS né app collegata, il numero dei **nodi online** restava sempre a 0 anche ricevendo nodi ([proposta a Meshtastic](https://github.com/meshtastic/firmware/pull/12593)).
- Funziona anche sugli altri dispositivi Meshtastic con tastiera fisica e interfaccia classica: rotella, trackball (es. **T-Deck**) o frecce su/giù della tastiera (es. CardKB). Le release qui contengono però solo il firmware per il T-Pager, l'unico provato sul dispositivo vero; per gli altri si compila dal sorgente.

### Requisiti

- LilyGo **T-LoRa Pager** con firmware Meshtastic e **interfaccia classica** (non la "Meshtastic UI" grafica).
- PC **Windows** con cavo USB **dati** (alcuni cavi trasmettono solo la ricarica).
- Per compilare da sorgente: [Git](https://git-scm.com/download/win) e [Python 3.10+](https://www.python.org/downloads/) nel PATH, circa 6 GB liberi.

### Installazione dal browser (web flasher Meshtastic) — consigliata

Il modo più semplice: niente programmi da installare.

1. Scarica dalla pagina [**Releases**](../../releases) il file `firmware-tlora-pager-<versione>-webflasher.zip` (**non scompattarlo**).
2. **Fai un backup della configurazione** dalla app Meshtastic (canali e chiavi).
3. Apri [**flasher.meshtastic.org**](https://flasher.meshtastic.org) con **Chrome** o **Edge** (Firefox e Safari non supportano la porta seriale dal browser).
4. Collega il T-Pager con un cavo USB dati e scegli il dispositivo **LILYGO T-LoRa Pager**.
5. Nella scelta del firmware, invece di selezionare una versione, clicca l'**icona di caricamento** ("Carica la tua versione di firmware") e seleziona il file `.zip`.
6. Lascia **disattivata** l'opzione **MUI / Meshtastic UI**: questa modifica riguarda l'interfaccia classica.
7. Scegli come installare:
   - **senza** "Cancellare e installare completamente" → **aggiornamento**: canali, chiavi e nome del nodo restano;
   - **con** "Cancellare e installare completamente" → installazione da zero: **cancella tutta la configurazione**.
8. Premi **Flash**, scegli la porta del T-Pager nella finestra del browser e attendi la fine.

Lo zip contiene gli stessi file della release, con i nomi che il web flasher si aspetta, più il programma ufficiale Meshtastic per gli aggiornamenti via Bluetooth (`bleota-s3.bin`, da [meshtastic/esp32-unified-ota](https://github.com/meshtastic/esp32-unified-ota)) usato dall'installazione completa.

### Installazione da riga di comando (esptool)

1. Scarica dalla pagina [**Releases**](../../releases) il file `firmware-tlora-pager-<versione>.bin`.
2. **Fai un backup della configurazione** dalla app Meshtastic (canali e chiavi).
3. Collega il T-Pager al PC e trova la sua porta in **Gestione dispositivi → Porte (COM e LPT)**, per esempio `COM7`.
4. Chiudi la app Meshtastic, il web flasher e ogni programma che usa la porta.
5. Apri **PowerShell** (non serve come amministratore) e installa esptool, se non lo hai:
   ```powershell
   python -m pip install --user esptool
   ```
6. Scrivi il firmware (sostituisci `COM7` e il percorso del file):
   ```powershell
   python -m esptool --chip esp32s3 --port COM7 --baud 921600 write_flash 0x10000 "$HOME\Downloads\firmware-tlora-pager-2.8.4.9c1ccc2.bin"
   ```
7. Al termine compare `Hash of data verified.` e il T-Pager si riavvia da solo.

Questo metodo scrive solo il programma (indirizzo `0x10000`): **canali, chiavi e nome del nodo restano intatti**.

> **Installazione completa.** Se il tuo T-Pager ha un firmware molto più vecchio, o vuoi ripartire da zero, usa `firmware-tlora-pager-<versione>.factory.bin` all'indirizzo `0x0` e `littlefs-tlora-pager-<versione>.bin` all'indirizzo `0xc90000`. **Cancella tutta la configurazione.**
> ```powershell
> python -m esptool --chip esp32s3 --port COM7 --baud 921600 write_flash 0x0 firmware-tlora-pager-2.8.4.9c1ccc2.factory.bin 0xc90000 littlefs-tlora-pager-2.8.4.9c1ccc2.bin
> ```

### Compilare da sorgente

Lo script scarica il firmware ufficiale alla versione testata, applica la modifica e compila.

```powershell
git clone https://github.com/iw8ffg/meshtastic-tpager-channel-wheel.git
cd meshtastic-tpager-channel-wheel
powershell -ExecutionPolicy Bypass -File .\scripts\build.ps1
```

I file compilati finiscono nella cartella `out\`, compreso lo zip per il web flasher. Poi, per installarli:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\flash.ps1 -Port COM7
```

(aggiungi `-Factory` per l'installazione completa, che cancella la configurazione).

**Tempi:** la **prima** compilazione può richiedere **45–60 minuti**, perché scarica la toolchain ESP32 (~1,5 GB) e compila le librerie ESP-IDF. Le successive richiedono pochi minuti.

**Note importanti per Windows** (lo script se ne occupa già):

- Usa **PowerShell** o il Prompt dei comandi, **non Git Bash**: la build ESP-IDF si rifiuta di girare in ambienti MSYS/MinGW (`MSys/Mingw is not supported`).
- La toolchain contiene percorsi più lunghi di 260 caratteri. Lo script usa la cartella corta `C:\p` per PlatformIO (`-PioDir` per cambiarla). In alternativa abilita i percorsi lunghi di Windows (`LongPathsEnabled`).
- Lo script fissa PlatformIO alla versione **6.2.0**, anche nell'ambiente Python interno della piattaforma ESP32 (`C:\p\penv`): la versione `6.2.0.post1` viene rifiutata dal controllo di compatibilità della piattaforma.

Per compilare un'altra versione di Meshtastic: `.\scripts\build.ps1 -Ref <commit-o-tag>`. Se la modifica non si applica, lo script lo segnala.

### Applicare la modifica a mano

Se hai già il sorgente di Meshtastic:

```bash
cd firmware
git apply /percorso/patches/tpager-channel-wheel.patch
pio run -e tlora-pager
```

La modifica tocca solo `src/modules/CannedMessageModule.cpp/.h` (cambio canale) e `src/graphics/draw/MessageRenderer.cpp/.h` (conteggio dei non letti) e `src/mesh/NodeDB.cpp` (correzione del conteggio dei nodi online). Per un altro dispositivo sostituisci `tlora-pager` con il suo ambiente, per esempio `t-deck`.

### Risoluzione problemi

| Problema | Soluzione |
|---|---|
| `Failed to connect` | Di norma non serve nessun tasto: esptool riavvia da solo il T-Pager in modalità download. Se fallisce, scollega e ricollega l'USB e riprova; se continua a fallire, consulta la guida LilyGo del dispositivo per entrare manualmente in modalità download. |
| `Access denied` / porta occupata | Chiudi la app Meshtastic, il web flasher, monitor seriali e altri programmi che usano la porta. |
| Nessuna porta COM | Prova un altro cavo USB (deve trasmettere dati) o un'altra porta del PC. |
| La rotella non cambia canale | Verifica di essere nella schermata di **scrittura** (il messaggio in composizione) e non nella lista dei messaggi predefiniti. Con un solo canale attivo non c'è niente da scorrere. |
| Dopo un aggiornamento ufficiale la funzione sparisce | È normale: il firmware ufficiale non contiene la modifica. Reinstalla quello di questo repository. |

### Licenza

Meshtastic è distribuito con licenza **GPL-3.0**; questa modifica e i firmware compilati sono distribuiti con la stessa licenza (vedi [LICENSE](LICENSE)). Il sorgente corrispondente è il firmware ufficiale al commit [`68d12ab`](https://github.com/meshtastic/firmware/commit/68d12abc15912b95486513b55f78ff4e8798431f) più la patch in `patches/`.

Progetto non ufficiale, non affiliato a Meshtastic LLC né a LilyGo. Usalo a tuo rischio.

---

## English

### What it does

In the stock firmware, changing a message's destination means pressing **Tab**, scrolling a list that mixes channels and nodes, and confirming. On a busy mesh that is slow.

With this modification, **on the message compose screen**:

| Action | Result |
|---|---|
| Turn the wheel **clockwise** | **next** channel |
| Turn the wheel **counter-clockwise** | **previous** channel |
| **Press** the wheel | send the message on the channel shown (unchanged) |
| **Up/down** arrows or trackball (T-Deck and keyboards) | previous / next channel |
| **Tab** | opens the full channels + nodes list, for direct messages (unchanged) |

- The header always shows the destination and its position: `To: #Team (2/4)`.
- When the channel shown has **unread messages**, their count appears too: `To: #Team (2/4) 3 new`. It resets when you open that channel's conversation (or the all-messages view); muted channels are not counted.
- The list **wraps around**: after the last channel comes the first.
- **Disabled channels are skipped**.
- If you were writing a **direct message**, the first click of the wheel moves you to a channel.
- Text already typed **is kept** when you change channel.
- Also includes a fix to the Meshtastic development firmware: without a GPS fix or a connected app, the **online node** count stayed at 0 even while receiving nodes ([proposed to Meshtastic](https://github.com/meshtastic/firmware/pull/12593)).
- It also works on other Meshtastic devices with a physical keyboard and the classic UI: wheel, trackball (e.g. **T-Deck**) or keyboard up/down arrows (e.g. CardKB). The releases here only ship T-Pager firmware, the only device tested on real hardware; for the others, build from source.

### Requirements

- LilyGo **T-LoRa Pager** running Meshtastic with the **classic UI** (not the graphical "Meshtastic UI").
- A **Windows** PC and a USB **data** cable (some cables only charge).
- To build from source: [Git](https://git-scm.com/download/win) and [Python 3.10+](https://www.python.org/downloads/) on PATH, about 6 GB free.

### Install from the browser (Meshtastic web flasher) — recommended

The easiest way: nothing to install.

1. Download `firmware-tlora-pager-<version>-webflasher.zip` from the [**Releases**](../../releases) page (**do not unzip it**).
2. **Back up your configuration** from the Meshtastic app (channels and keys).
3. Open [**flasher.meshtastic.org**](https://flasher.meshtastic.org) in **Chrome** or **Edge** (Firefox and Safari cannot access serial ports from the browser).
4. Connect the T-Pager with a USB data cable and pick the **LILYGO T-LoRa Pager** device.
5. In the firmware selection, instead of choosing a version, click the **upload icon** ("Upload your own firmware release zip or bin") and select the `.zip` file.
6. Leave the **MUI / Meshtastic UI** option **off**: this modification is for the classic UI.
7. Choose how to install:
   - **without** "Full Erase and Install" → **update**: channels, keys and node name are kept;
   - **with** "Full Erase and Install" → clean install: **erases the whole configuration**.
8. Press **Flash**, pick the T-Pager's port in the browser dialog and wait until it finishes.

The zip holds the same files as the release, named the way the web flasher expects, plus the official Meshtastic Bluetooth OTA loader (`bleota-s3.bin`, from [meshtastic/esp32-unified-ota](https://github.com/meshtastic/esp32-unified-ota)) used by the full install.

### Command-line install (esptool)

1. Download `firmware-tlora-pager-<version>.bin` from the [**Releases**](../../releases) page.
2. **Back up your configuration** from the Meshtastic app (channels and keys).
3. Connect the T-Pager and find its port in **Device Manager → Ports (COM & LPT)**, e.g. `COM7`.
4. Close the Meshtastic app, the web flasher and anything else using the port.
5. Open **PowerShell** (administrator rights are not needed) and install esptool if you don't have it:
   ```powershell
   python -m pip install --user esptool
   ```
6. Write the firmware (replace `COM7` and the file path):
   ```powershell
   python -m esptool --chip esp32s3 --port COM7 --baud 921600 write_flash 0x10000 "$HOME\Downloads\firmware-tlora-pager-2.8.4.9c1ccc2.bin"
   ```
7. It ends with `Hash of data verified.` and the T-Pager restarts by itself.

This writes only the application (address `0x10000`): **channels, keys and node name are kept**.

> **Full install.** If your T-Pager runs a much older firmware, or you want a clean start, write `firmware-tlora-pager-<version>.factory.bin` at `0x0` and `littlefs-tlora-pager-<version>.bin` at `0xc90000`. **This erases the whole configuration.**
> ```powershell
> python -m esptool --chip esp32s3 --port COM7 --baud 921600 write_flash 0x0 firmware-tlora-pager-2.8.4.9c1ccc2.factory.bin 0xc90000 littlefs-tlora-pager-2.8.4.9c1ccc2.bin
> ```

### Build from source

The script fetches the official firmware at the tested version, applies the patch and builds it.

```powershell
git clone https://github.com/iw8ffg/meshtastic-tpager-channel-wheel.git
cd meshtastic-tpager-channel-wheel
powershell -ExecutionPolicy Bypass -File .\scripts\build.ps1
```

The output goes to the `out\` folder, including the web flasher zip. To flash it:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\flash.ps1 -Port COM7
```

(add `-Factory` for a full install, which erases the configuration).

**Timing:** the **first** build can take **45–60 minutes**: it downloads the ESP32 toolchain (~1.5 GB) and compiles the ESP-IDF libraries. Later builds take a few minutes.

**Windows notes** (the script already handles them):

- Use **PowerShell** or Command Prompt, **not Git Bash**: the ESP-IDF build refuses to run under MSYS/MinGW (`MSys/Mingw is not supported`).
- The toolchain contains paths longer than 260 characters. The script keeps PlatformIO in the short folder `C:\p` (change it with `-PioDir`). Alternatively, enable Windows long paths (`LongPathsEnabled`).
- The script pins PlatformIO to **6.2.0**, also inside the ESP32 platform's own Python environment (`C:\p\penv`): version `6.2.0.post1` is rejected by the platform's compatibility check.

To build another Meshtastic version: `.\scripts\build.ps1 -Ref <commit-or-tag>`. If the patch no longer applies, the script says so.

### Apply the patch manually

If you already have the Meshtastic source:

```bash
cd firmware
git apply /path/to/patches/tpager-channel-wheel.patch
pio run -e tlora-pager
```

The patch only touches `src/modules/CannedMessageModule.cpp/.h` (channel switching) and `src/graphics/draw/MessageRenderer.cpp/.h` (unread count) and `src/mesh/NodeDB.cpp` (online node count fix). For another device, replace `tlora-pager` with its environment, e.g. `t-deck`.

### Troubleshooting

| Problem | Fix |
|---|---|
| `Failed to connect` | Normally no button is needed: esptool resets the T-Pager into download mode by itself. If it fails, unplug and replug USB and retry; if it keeps failing, see LilyGo's guide for the device to enter download mode manually. |
| `Access denied` / port busy | Close the Meshtastic app, the web flasher, serial monitors and anything else using the port. |
| No COM port | Try another USB cable (it must carry data) or another USB port. |
| The wheel doesn't change channel | Make sure you are on the **compose** screen (the message being typed), not the canned-messages list. With a single active channel there is nothing to cycle. |
| Feature gone after an official update | Expected: the official firmware doesn't include this change. Flash the one from this repository again. |

### License

Meshtastic is licensed under **GPL-3.0**; this modification and the prebuilt firmware are distributed under the same license (see [LICENSE](LICENSE)). The corresponding source is the official firmware at commit [`68d12ab`](https://github.com/meshtastic/firmware/commit/68d12abc15912b95486513b55f78ff4e8798431f) plus the patch in `patches/`.

Unofficial project, not affiliated with Meshtastic LLC or LilyGo. Use at your own risk.
