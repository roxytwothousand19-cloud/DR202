unit uDr202Settings;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De instellingen van de editor (MIDI-poorten, device-ID, kanalen), bewaard in een ini-bestand.
  Geen UI. }

interface

uses
{$IFDEF FPC}
  SysUtils, IniFiles;
{$ELSE}
  System.SysUtils, System.IniFiles;
{$ENDIF}

type
  TDr202Settings = record
    InPort: string;
    OutPort: string;
    DeviceId: Integer;        // 17..32, zoals SYS EXCLUS op het apparaat
    DrumChannel: Integer;     // 1..16
    BassChannel: Integer;
    ExtChannel: Integer;
    IntervalMs: Integer;      // tussen twee berichten bij het terugsturen van een dump
  end;

function Dr202DefaultSettings: TDr202Settings;
{ Ontbrekende of onleesbare waarden worden de standaardwaarden. }
function LoadDr202Settings(const AFileName: string): TDr202Settings;
procedure SaveDr202Settings(const AFileName: string; const ASettings: TDr202Settings);

implementation

const
  cSection = 'DR202';

function Dr202DefaultSettings: TDr202Settings;
begin
  Result.InPort := '';
  Result.OutPort := '';
  Result.DeviceId := 17;
  Result.DrumChannel := 10;
  Result.BassChannel := 2;
  Result.ExtChannel := 3;
  Result.IntervalMs := 40;
end;

function Within(AValue, AMin, AMax, ADefault: Integer): Integer;
begin
  if (AValue < AMin) or (AValue > AMax) then
    Result := ADefault
  else
    Result := AValue;
end;

function LoadDr202Settings(const AFileName: string): TDr202Settings;
var
  lIni: TMemIniFile;
  lDefault: TDr202Settings;
begin
  lDefault := Dr202DefaultSettings;
  lIni := TMemIniFile.Create(AFileName);
  try
    Result.InPort := lIni.ReadString(cSection, 'InPort', '');
    Result.OutPort := lIni.ReadString(cSection, 'OutPort', '');
    Result.DeviceId := Within(lIni.ReadInteger(cSection, 'DeviceId', lDefault.DeviceId),
      17, 32, lDefault.DeviceId);
    Result.DrumChannel := Within(lIni.ReadInteger(cSection, 'DrumChannel', lDefault.DrumChannel),
      1, 16, lDefault.DrumChannel);
    Result.BassChannel := Within(lIni.ReadInteger(cSection, 'BassChannel', lDefault.BassChannel),
      1, 16, lDefault.BassChannel);
    Result.ExtChannel := Within(lIni.ReadInteger(cSection, 'ExtChannel', lDefault.ExtChannel),
      1, 16, lDefault.ExtChannel);
    Result.IntervalMs := Within(lIni.ReadInteger(cSection, 'IntervalMs', lDefault.IntervalMs),
      20, 1000, lDefault.IntervalMs);
  finally
    lIni.Free;
  end;
end;

procedure SaveDr202Settings(const AFileName: string; const ASettings: TDr202Settings);
var
  lIni: TMemIniFile;
begin
  lIni := TMemIniFile.Create(AFileName);
  try
    lIni.WriteString(cSection, 'InPort', ASettings.InPort);
    lIni.WriteString(cSection, 'OutPort', ASettings.OutPort);
    lIni.WriteInteger(cSection, 'DeviceId', ASettings.DeviceId);
    lIni.WriteInteger(cSection, 'DrumChannel', ASettings.DrumChannel);
    lIni.WriteInteger(cSection, 'BassChannel', ASettings.BassChannel);
    lIni.WriteInteger(cSection, 'ExtChannel', ASettings.ExtChannel);
    lIni.WriteInteger(cSection, 'IntervalMs', ASettings.IntervalMs);
    lIni.UpdateFile;
  finally
    lIni.Free;
  end;
end;

end.
