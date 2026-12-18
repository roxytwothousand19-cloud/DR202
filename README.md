# DR202

Editor voor de Boss DR-202 (Dr. Groove). Lazarus / Free Pascal, voorbereid op Delphi FMX, in de
default style met de kleuren van de DR-202. De gedeelde code staat in `..\RolandShared`.

## Wat de SysEx van de DR-202 toelaat

Alleen hele blokken: kits, systeeminstellingen, en songs met patterns. Losse parameters zijn niet
op te vragen of te zetten, en Roland beschrijft niet hoe de data in een blok is ingedeeld. Een
editor die een kit of pattern bij naam bewerkt kan dus pas als die indeling is uitgezocht. De
samenvatting staat in `docs\midi-sysex.md`.

## Schermen

| Pagina | Wat | Via |
|---|---|---|
| BACKUP | Dump ontvangen of opvragen (alles of per blok), bewaren en openen als `.syx`, terugsturen | SysEx |
| DATA | Bytes en tekst van de dump bekijken, een byte aanpassen, vergelijken met een bewaarde dump | SysEx |
| PLAY | Kit en song kiezen, cutoff/resonance/decay (bas en per druminstrument), effecten, volume, pan, roll, transport, pads | CC, NRPN, program change |
| MIDI | De gekozen poort, device-ID, kanalen, MIDI CHECK, NEXT PORT, logboek | Identity Request |

**MIDI-paneel (MIDI SETUP).** Werkt zoals het MIDI-tabblad van de VSR-recorder (`uRolandWatch` en
`TRolandMidiView` uit RolandShared): het zweeft midden boven de pagina's en opent bij het opstarten
vanzelf als de DR-202 nog niet te bedienen is. Regels: MIDI port, MIDI OUT (TX), MIDI IN (RX) en DR-202
answers. Een klik op de poortregel probeert de volgende poort met een ingang en een uitgang met dezelfde
naam; een klik op een andere regel start een verse test. Zonder bewaarde poort kiest de editor bij het
opstarten de eerste poort met `DR-202` in de naam.

### De indeling van de data uitzoeken
1. Maak een dump (BACKUP) en bewaar hem.
2. Verander op de DR-202 precies een ding, bijvoorbeeld de naam van een user kit.
3. Maak een nieuwe dump en kies op DATA: COMPARE WITH .SYX, met het bestand van stap 1.

De verschillen laten zien op welke adressen die instelling staat.

## Bouwen
- Lazarus: `lazbuild DR202.lpi`, uitvoer `bin\DR202.exe`. Nodig: `..\RolandShared` en BGRABitmap in
  `..\..\lazarus-packages\bgrabitmap`. `rtmidi.dll` komt uit `RolandShared\rtmidi\rtmidi-dll\Win32`.
- Delphi FMX: open `DR202.dpr` in de IDE (die maakt dan `DR202.dproj`); daarna werkt ook de
  VSCode-taak. Zet `..\RolandShared\style`, `..\RolandShared` en `..\RolandShared\controls` zo nodig
  in het zoekpad.

De instellingen (poorten, device-ID, kanalen) staan in `DR202.ini` naast het programma.

`DR202.exe -snap <voorvoegsel> [dump.syx [vergelijk.syx]]` schrijft elke pagina en het MIDI-paneel als PNG (alleen
Lazarus), om het uiterlijk te controleren.

## Tests
Vanuit `tests\`:

```
mkdir ..\.build
fpc -Fu..\src -Fu..\..\RolandShared -Fu..\..\RolandShared\rtmidi\rtmidi-dll -FE..\.build -FU..\.build TestDr202.pas
..\.build\TestDr202.exe
```

De gedeelde delen (bulk dump, MIDI-berichten) test `RolandShared\tests\TestRolandBulk.pas`.

## Opbouw

| Unit | Wat |
|---|---|
| `uDr202SysEx` | Model-ID, device-ID, de drie blokken, identiteit |
| `uDr202Midi`, `uDr202Kits` | Kitkeuze, pads, NRPN; namen van de preset kits |
| `uDr202Session` | Verbinding, ontvangen, opvragen en terugsturen (geen UI) |
| `uDr202Settings`, `uDr202Theme` | Ini-bestand; kleurenschema |
| `uDr202Page`, `uDr202Page*` | Een unit per pagina |
| `uDr202Frame`, `uDr202Main` | Het hele scherm met het MIDI-paneel (in te bouwen in een ander programma); het venster |

## Let op
- Het MIDI-paneel kiest een poort die als ingang en als uitgang dezelfde naam heeft. Aparte in- en
  uitgangen met verschillende namen zijn niet meer te kiezen.
- **Nog niet met een echte DR-202 getest.** De dump is heen en terug getest via een virtuele
  MIDI-poort met zelfgemaakte data. Nog te controleren op het apparaat: of het op RQ1 antwoordt, de
  bytes van de Identity Reply, het device-ID, en of de pauze van 40 ms bij terugsturen genoeg is.
- Maak en bewaar eerst een volledige backup voordat je iets terugstuurt.
- Een aangepaste byte krijgt een geldige checksum, maar niemand weet vooraf wat die byte doet.
- De standaardkanalen voor bas (2) en ext (3) zijn een aanname; zet ze gelijk aan het apparaat.
- De knoppen op PLAY kunnen de stand van het apparaat niet opvragen. Ze volgen alleen wat de
  DR-202 zelf stuurt.
- De kitnamen en MIDI-gegevens zijn overgenomen van een gescande handleiding.
- De FMX-kant is nog niet gecompileerd.
- De handleiding (`docs\DR-202_OM.pdf`) staat niet in git.
