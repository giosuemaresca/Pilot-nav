# Pilot Nav: la nave sulla carta con l'iPhone (e il Garmin GLO 2)

## Cosa mostra
- La nave in scala reale sulla carta (OpenStreetMap con OpenSeaMap) o sul satellite. La sagoma è disegnata attorno al punto dove ti trovi tu. Quando è troppo piccola per vedersi, al suo posto compare il simbolo ECDIS a due cerchi.
- SOG, COG, HDG e ROT, con una barra della ROT (verso destra = accostata a dritta).
- La **previsione a "binario"**: una fascia leggera che mostra tutto lo spazio che la nave occuperà da ora fino ai minuti impostati, seguendo la curva data da velocità, rotta e ROT, con la sagoma disegnata alla fine.
- La scia, VRM/EBL con il pulsante **VRM** (maniglia da trascinare per distanza e rilevamento), la modalità notte, lo schermo sempre acceso e la cache della carta per l'uso offline.
- **Movimento fluido**: la carta si ridisegna 30 volte al secondo. iOS fornisce una posizione al secondo (anche con il GLO 2); tra un fix e l'altro la nave avanza stimata con SOG, COG e ROT, e la prora gira subito con il giroscopio. Quando arriva il fix nuovo la differenza viene assorbita in mezzo secondo, senza scatti.
- Presentazione secondo le convenzioni ECDIS (IHO S-52): con lo zoom lontano la nave diventa il simbolo a due cerchi concentrici con la linea di prora.
- Le linee sono sottili con un leggero bordo scuro sotto il colore, così si leggono sul blu della carta, sulla terra e sul satellite.

## 1. Metterla online (una volta sola, gratis)
L'iPhone dà GPS e giroscopio a una pagina web solo se è in **HTTPS**, quindi la cartella va pubblicata su un sito.
1. Vai su **app.netlify.com/drop** e crea un account gratuito.
2. Trascina la cartella `pilot-phone` nella pagina: ottieni un indirizzo `https://….netlify.app`.
3. **Aggiornamenti**: apri lo stesso sito, vai su **Deploys** e trascina la cartella nuova. Non creare un sito nuovo, altrimenti perdi impostazioni e punti salvati.

## 2. Sull'iPhone
1. Apri l'indirizzo in **Safari**, tocca **Condividi → Aggiungi alla schermata Home** e da lì in poi usa l'icona.
2. Tocca **Avvia sensori** e consenti posizione e movimento ("Posizione esatta" attiva).
3. Con la rete attiva, sfoglia una volta la zona del porto ai diversi zoom: la carta resta in memoria.

## 3. Garmin GLO 2
- Abbinalo in **Impostazioni → Bluetooth**. iOS lo usa da solo al posto del GPS interno, anche per Pilot Nav e iSailor.
- Mettilo dove vede il cielo: vetro della plancia o aletta. L'iPhone lo appoggi dove ti è comodo.
- Per verificare che lo stia usando, guarda il riquadro della posizione: deve mostrare circa **±3–5 m · 60/min**, e sopra la velocità deve comparire **SOG GPS**.
- Con un segnale così buono l'app calcola SOG e COG su una finestra più corta (10 s invece di 20 s) e li rende più reattivi.
- Il GLO non dà la prora (ha una sola antenna): per quella continua a servire **Allinea a girobussola**.

## 4. A ogni nave (⚙︎)
- Inserisci **lunghezza**, **larghezza**, **tua distanza da prua** e **scostamento dall'asse** (+ a dritta, − a sinistra).
- **Previsione (minuti)**: per quanti minuti disegnare il "binario", da 0,5 a 15.
- Appoggia il telefono **fermo**, con la parte alta verso prua.
- **Allinea a girobussola**: scrivi la prora che leggi sulla girobussola e premi Allinea.
- **Azzera ROT**: premilo con la nave in rotta dritta.
- **Smorzamento ROT**: basso, medio o alto. Più è alto, più la ROT è calma ma reagisce in ritardo.

## 5. True Motion e Relative Motion (pulsante TM/RM)
- **TM (True Motion)**: la carta resta ferma e la nave si muove. Quando la nave arriva vicino al bordo dello schermo, la carta si risposta e rimette la nave indietro, con spazio libero davanti alla prua.
- **RM (Relative Motion)**: la nave resta ferma sullo schermo, spostata indietro rispetto alla rotta, e la carta scorre sotto.
- Se trascini la carta con il dito il movimento automatico si sospende: premi **⌖** per tornare alla nave. La scelta resta salvata.

## 6. Distanze dalla sagoma (pulsante ◎)
I punti compaiono **solo quando li accendi** con il pulsante **◎** a destra; spegnendolo spariscono insieme alle distanze.
- Sulla sagoma ci sono 6 pallini: **prua, poppa, mascone dritta e sinistra, giardinetto dritta e sinistra**.
- **Puoi selezionarne più di uno insieme**: ognuno ha la sua linea rossa e la distanza scritta sulla carta, e tutte sono elencate nel riquadro in alto. Tocca di nuovo un pallino per toglierlo.
- **Più vicino**: ogni pallino misura dal riferimento più vicino della carta. Il pulsante accanto sceglie quali riferimenti considerare:
  - **Tutto**: segnalamenti più moli, banchine e costa;
  - **Segnalam.**: solo boe, mede, fanali e punti cospicui;
  - **Banchine**: solo moli, banchine e costa.

  I tuoi punti salvati contano sempre.
- **Scegli punto**: tocca la carta dove vuoi, e tutti i pallini selezionati misurano da lì.
- **✕**: deseleziona tutto.
- **I tuoi punti**: con ◎ acceso, una pressione lunga sulla carta salva un punto con un nome (per esempio "Testata molo 25"). Con un pallino selezionato, toccare un tuo punto misura la distanza da quello; senza pallini selezionati, il tocco ti chiede se eliminarlo.

Con ◎ acceso vedi anche, sottili e tratteggiati in bianco, i riferimenti scaricati (banchine e moli) e i segnalamenti come puntini: così sai sempre da cosa viene misurata la distanza. In ⚙︎ scegli **Riferimenti entro** (200, 500, 1000 o 2000 m): oltre quella distanza non viene preso niente. Le boe d'ormeggio in mezzo ai bacini sono escluse, bitte e briccole restano.

**Le tue banchine (✎)**: con ◎ acceso compare il pulsante **✎**. Toccalo, poi tocca la carta sul bordo della banchina, in due o più punti (aggiungine dove la banchina piega). **Annulla ultimo** toglie l'ultimo punto, **Salva** chiede un nome (per esempio "Banchina 25"). La linea viola viene usata per le distanze come i riferimenti della carta, e ha la precedenza perché l'hai verificata tu. Senza pallini selezionati, toccare una tua banchina chiede se eliminarla.

I riferimenti si scaricano da soli da OpenStreetMap/OpenSeaMap in un raggio di 5 km quando c'è rete, e restano in memoria. Sotto le distanze leggi sempre lo stato, per esempio quanti segnalamenti e quante banchine ci sono in memoria, oppure perché lo scaricamento non è riuscito. In ⚙︎ c'è **Riscarica riferimenti** per scaricarli di nuovo.
**Moli e banchine di OpenStreetMap possono essere spostati di qualche metro**: per gli accosti usa i tuoi punti, verificati sul posto.

## 7. Se manca la velocità
- **SOG GPS** vuol dire che la velocità arriva dal ricevitore; **SOG calc.** vuol dire che l'app la calcola dallo spostamento.
- **no GPS** (rosso) vuol dire che la posizione arriva da Wi-Fi o rete cellulare: avvicina il telefono ai vetri oppure usa il GLO 2.

## Limiti
- La carta OpenSeaMap **non è una carta ufficiale**.
- La carta è sempre con il nord in alto.
- È un ausilio personale, non sostituisce gli strumenti di bordo.


## 8. AIS della stazione piloti (pulsante AIS)
Con il ponte acceso sul PC della Dashboard piloti, l'app riceve l'AIS della stazione base del porto (AISNET, 192.168.0.101 porta 8058, in sola lettura).
Tocca **AIS**, cerca o scegli dall'elenco la nave che piloti (le più vicine in alto, con dimensioni e velocità) e la sagoma si aggancia a quella nave:
- **posizione** dell'antenna GPS di bordo, **prora vera** (girobussola), **SOG, COG, ROT** dall'AIS; tra un messaggio e l'altro la nave avanza stimata e la prora gira con il giroscopio dell'iPhone;
- **dimensioni e posizione dell'antenna** (A, B, C, D) dall'AIS: non serve inserire niente;
- in alto vedi nome della nave ed età del dato (es. "MOBY · AIS 3 s");
- con una nave AIS scelta **tutto viene dall'AIS**: i sensori dell'iPhone (GPS, giroscopio, bussola) non si usano mai; se l'AIS tace resta l'ultima posizione e in alto vedi da quanto (es. "AIS 2′ fa"), in rosso quando il dato è vecchio;
- **SYNC** (compare con una nave AIS scelta):
  - **Sincronizza ora**, a bordo e con il telefono fermo: allinea la bussola dell'iPhone alla prora AIS, azzera il giroscopio con la ROT AIS e calcola dove sei a bordo rispetto all'antenna (copia lunghezza, larghezza e tua posizione nella nave manuale, pronta se l'AIS cade);
  - **Sync costante** (ON/OFF, di base OFF): tra un dato AIS e l'altro usa anche GPS e giroscopio dell'iPhone; l'AIS resta il riferimento; in alto compare "AIS+SYNC".
- **Nave manuale (senza AIS)**, in cima all'elenco, per le navi senza AIS: solo qui si usano GPS e giroscopio dell'iPhone.
Le altre navi compaiono in verde (toccale per la scheda e **"Pilota questa nave"**), in scala quando l'AIS dà le dimensioni, con il vettore di 2 minuti e il nome da vicino.

### Installare il ponte (una volta sola, sul PC della Dashboard piloti)
1. Apri **PowerShell**, vai nella cartella della dashboard (quella con `dashboard_meteo.py` e `accesso.txt`) e scarica i due file:
   ```
   cd "PERCORSO DELLA CARTELLA DELLA DASHBOARD"
   irm https://raw.githubusercontent.com/giosuemaresca/pilot-nav/main/tools/ponte_ais.py -OutFile ponte_ais.py
   irm https://raw.githubusercontent.com/giosuemaresca/pilot-nav/main/tools/avvio_ponte.vbs -OutFile avvio_ponte.vbs
   ```
2. Fai doppio clic su **avvio_ponte.vbs** e apri nel browser del PC **http://127.0.0.1:8766**: deve dire "Flusso AIS: collegato".
3. Avvio automatico: **Win + R**, scrivi `shell:startup`, Invio, e mettici un collegamento ad `avvio_ponte.vbs`.
4. HTTPS con Tailscale: nel Prompt dei comandi scrivi `tailscale serve --bg 8766`. La prima volta Tailscale mostra un link per attivare i certificati HTTPS: aprilo, attiva, e ripeti il comando. Poi `tailscale serve status` mostra l'indirizzo, tipo **https://nome-pc.tailXXXX.ts.net**. La Dashboard piloti non cambia: resta sul suo indirizzo di sempre.
5. Nell'app: ⚙︎ → **AIS della stazione**: incolla l'indirizzo https nel campo **Indirizzo ponte** e scrivi nel campo **Chiave** lo stesso codice di accesso della dashboard.
Sull'iPhone Tailscale deve essere acceso, come per la dashboard.

Per fermarlo: doppio clic su **ferma_ponte.bat**. Per aggiornarlo quando cambia: doppio clic su **aggiorna_ponte.bat** (lo ferma, scarica la versione nuova e lo riavvia). Entrambi toccano solo il ponte, non la dashboard.

Il ponte usa la porta 8766 (la 8765 resta alla dashboard), scrive i messaggi in `ponte_ais.log` e non invia nulla all'AIS.
`tools/prova-feed.ps1` è lo strumento di prova in sola lettura usato per trovare la porta 8058.

### Registro per rivedere una manovra
Il ponte salva tutto quello che riceve nella cartella `registro_ais` (un file al giorno, `AAAA-MM-GG.txt`, tenuto 3 giorni).
Se una manovra non torna, manda il file di quel giorno: si può riprodurre messaggio per messaggio.
L'app scarta le posizioni doppie (la stessa frase da più stazioni base), quelle arrivate in ritardo e i salti impossibili:
il conteggio si vede nella finestra AIS, accanto allo stato del ponte.

## 9. Pivot point e tendenza della ROT
- **Pivot point (PP)**: il punto dell'asse della nave che in quel momento non si sposta di lato. Compare sulla carta (cerchio magenta "PP") e nel pannello ⇔ con la distanza da prua, quando la nave accosta (ROT ≥ 3 °/min) e avanza (≥ 0,5 kn). Si calcola da ROT, prora e COG: con l'AIS segue i loro aggiornamenti.
- **Tendenza ROT**: accanto alla ROT ▲ vuol dire che l'accostata sta aumentando, ▼ che sta calando. Con "Previsione con tendenza ROT" (⚙︎) il binario non usa una ROT fissa ma quella verso cui sta andando l'accostata.

## 10. ROT e velocità trasversali dall'AIS
- La ROT trasmessa dalla nave viene controllata con la prora: se la nave trasmette 0 fisso o valori che non tornano con la prora che cambia, l'app usa la ROT ricavata dalle prore degli ultimi 30 s.
- Le velocità trasversali di prua e poppa vengono dal vettore velocità (media degli ultimi messaggi AIS) scomposto sugli assi della nave, anche a velocità molto basse.
- Nella finestra AIS: "Nomi sulla carta" → Tutti, solo Rimorchiatori (con pilotine e mezzi portuali) o Nessuno.
