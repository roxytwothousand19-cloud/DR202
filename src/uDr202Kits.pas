unit uDr202Kits;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De namen van de preset kits P000-P127 (handleiding p. 71, overgenomen van een scan). }

interface

{ De naam van preset kit 0..127, of een lege tekst buiten dat bereik. }
function Dr202PresetKitName(ANumber: Integer): string;

implementation

const
  cNames: array[0..127] of string = (
    'HipHop 1', 'HipHop 2', 'HipHop 3', 'HipHop 4', 'HipHop 5', 'HipHop 6', 'HipHop 7',
    'HipHop 8', 'HipHop 9', 'HipHop 10', 'HipHop 11', 'HipHop 12', 'HipHop 13', 'HipHop 14',
    'HipHop 15', 'HipHop 16', 'HipHop 17', 'HipHop 18', 'HipHop 19', 'HipHop 20', 'HipHop 21',
    'HipHop 22', 'HipHop 23', 'HipHop 24', 'HipHop 25', 'HipHop 26', 'HipHop 27', 'HipHop 28',
    'BASS', 'Abstract 1', 'Abstract 2', 'Abstract 3', 'Abstract 4', 'Abstract 5', 'Abstract 6',
    'TR-808 1', 'TR-808 2', 'TR-909', 'TR-707&78', '606 DST', 'House 1', 'House 2', 'House 3',
    'House 4', 'House 5', 'House 6', 'House 7', 'House 8', 'House 9', 'Eurobeat', 'Jungle 1',
    'Jungle 2', 'Jungle 3', 'Jungle 4', 'Drum''n''Bs 1', 'Drum''n''Bs 2', 'Drum''n''Bs 3',
    'Drum''n''Bs 4', 'Drum''n''Bs 5', 'Drum''n''Bs 6', 'Drum''n''Bs 7', 'Drum''n''Bs 8',
    'Drum''n''Bs 9', 'Drum''n''Bs10', 'Drum''n''Bs11', 'Drum''n''Bs12', 'Techno 1', 'Techno 2',
    'Techno 3', 'Techno 4', 'Techno 5', 'Techno 6', 'Techno 7', 'Techno 8', 'Techno 9',
    'Electro 1', 'Electro 2', 'Hardcore', 'Industrial1', 'Industrial2', 'Ambient 1', 'Ambient 2',
    'Acid Jazz 1', 'Acid Jazz 2', 'Acid Jazz 3', 'Acid Jazz 4', 'Acid Jazz 5', 'Acid Jazz 6',
    'Acid Jazz 7', 'Acid Jazz 8', 'Acid Jazz 9', 'Acid Jazz10', 'Acid Jazz11', 'Acid Jazz12',
    'Acid Jazz13', 'Latin 1', 'Latin 2', 'Latin 3', 'Latin 4', 'Latin 5', 'Latin 6', 'Latin 7',
    'Latin 8', 'Big Beat 1', 'Big Beat 2', 'Big Beat 3', 'Big Beat 4', 'Big Beat 5', 'Rock 1',
    'Rock 2', 'Standard 1', 'Standard 2', 'Hard Rock', 'Metal', 'Fusion 1', 'Fusion 2',
    'Latin Rock', 'Jazz 1', 'Jazz 2', 'Jazz 3', 'R&B', 'Funk 1', 'Funk 2', 'Funk 3', 'Ballade',
    'Reggae', 'Pop', 'Percussion');

function Dr202PresetKitName(ANumber: Integer): string;
begin
  if (ANumber >= 0) and (ANumber <= High(cNames)) then
    Result := cNames[ANumber]
  else
    Result := '';
end;

end.
