# DR202

Lees eerst `..\RolandShared\CLAUDE.md`: die geldt ook voor dit project (stijl, prefixen, gedeelde code, git).

## Dit project
- Doel: editor voor de Boss DR-202. De editor komt eerst, met alles wat SysEx toelaat.
- Omgeving: Lazarus / Free Pascal, met compiler-directives voor Delphi FMX.
- FMX geldt meteen voor alle lagen: model, SysEx, besturingselementen en schermen. De eigenaar test de FMX-kant in de Delphi-IDE.
- Stijl: de default style (zie RolandShared) met het kleurenschema van de DR-202. Bron voor de kleuren: `docs\dr_202_top_main.jpg` en `docs\bossdr202.svg`.
- Documentatie: `docs\midi-sysex.md` (samenvatting, lees die eerst) en `docs\DR-202_OM.pdf` (gescande handleiding, niet in git; pagina's renderen met `pdftoppm` uit `C:\Program Files\Calibre2\app\bin`).
- Opzet: splits functionaliteit zoveel mogelijk in losse units; wat een andere editor kan gebruiken hoort in `RolandShared`.
- Repository: https://github.com/roxytwothousand19-cloud/DR202 (branch `main`). Pushen alleen als de eigenaar erom vraagt.
- Bouwen: zie README.md.

## Afwijkingen van RolandShared
(geen)
