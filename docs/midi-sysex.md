# MIDI en SysEx van de DR-202

Samenvatting van de MIDI Implementation (handleiding p. 80-88, versie 1.00), zodat de gescande
PDF niet opnieuw gelezen hoeft te worden. Overgenomen op het oog van een scan.

## SysEx

Model-ID `00 13`, adres en grootte 4 bytes. Het device-ID in het bericht is de instelling
SYS EXCLUS (17-32) min 1.

```
RQ1  F0 41 dev 00 13 11 aa aa aa aa ss ss ss ss sum F7
DT1  F0 41 dev 00 13 12 aa aa aa aa dd ... sum F7
```

| Gebied | Adres | Grootte |
|---|---|---|
| Kits | `00 00 00 00` | `30 00 00 00` |
| Systeem (MIDI en Utility) | `40 00 00 00` | `10 00 00 00` |
| Songs en patterns | `50 00 00 00` | `20 00 00 00` |

- Alleen deze hele gebieden: het apparaat negeert een RQ1 met een ander adres of andere grootte,
  en niets is per byte te sturen.
- De indeling binnen een gebied is niet beschreven.
- Het apparaat ontvangt SysEx alleen als het stilstaat en zelf geen dump stuurt.
- De handleiding zegt zowel dat het apparaat alleen SysEx stuurt bij een bulk dump vanaf het paneel
  als hoe je een RQ1 stelt. Of RQ1 werkt, moet op het apparaat blijken.
- Identity Request `F0 7E 7F 06 01 F7`; antwoord `F0 7E dev 06 02 41 01 13 00 00 00 03 00 00 F7`.

## Kanaalberichten die de editor gebruikt

| Wat | Bericht |
|---|---|
| Kit kiezen | CC0 = 81 (preset 0-127) of 85 (user 0-63), CC32 = 0, program change |
| Volume / pan | CC7 / CC10 op het kanaal van de part |
| Reverbniveau of delay-feedback / flanger | CC91 / CC93 op het drumkanaal |
| Roll type / snelheid | CC18 (0-67) / CC19 op het drumkanaal |
| Cutoff, resonance, decay van een part | NRPN `01 20`, `01 21`, `01 64`; waarde 14-114 = -50..+50 |
| Idem per druminstrument | NRPN `15 nn`, `16 nn`, `17 nn` (nn = nootnummer) |
| Pads | noten 36, 35, 38, 40, 42, 46, 50, 51, 47, 49, 43, 60, 61; als roll 100-112 |
| Transport | Start, Continue, Stop (niet bij SYNC MODE = INT) |
| Song | Song Select 0-18 |

Het apparaat kent verder modulatie, expressie, portamento, hold, pitch bend en RPN (bendbereik,
fine tune). Die gebruikt de editor nog niet.
