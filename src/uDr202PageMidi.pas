unit uDr202PageMidi;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De pagina MIDI: de gekozen poort, device-ID en kanalen, de knop voor het MIDI-paneel en het
  logboek. De poort kies je op het MIDI-paneel (zoals bij de VSR-recorder); Dr202MidiChecks maakt de
  regels van dat paneel. }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils, uGfxLcl,
{$ELSE}
  System.Classes, System.SysUtils, FMX.Types,
{$ENDIF}
  uStylePage, uStyleStepper, uStyleList, uStylePlatform, uRolandChannel, uRolandMidiCheck,
  uRolandWatch, uDr202SysEx, uDr202Session, uDr202Page;

type
  TDr202MidiPage = class(TDr202Page)
  private
    FDevice, FDrum, FBass, FExt: TStyleStepper;
    FPortText: Integer;
    FShownPort: string;
    FLog: TStyleList;
    FLogRevision: Integer;
    FOnShowChecks: TNotifyEvent;
    procedure NumberChange(Sender: TObject);
    procedure ChecksClick(Sender: TObject);
    procedure NextPortClick(Sender: TObject);
    function GetLogLine(Sender: TObject; AIndex: Integer): string;
  public
    procedure Setup(ASession: TDr202Session); override;
    { Regelmatig aanroepen: werkt de poort en het logboek bij. }
    procedure Tick;
    { De knop MIDI CHECK: de host toont het MIDI-paneel. }
    property OnShowChecks: TNotifyEvent read FOnShowChecks write FOnShowChecks;
  end;

{ De regels van het MIDI-paneel: de vier van de VSR (poort, TX, RX, de DR-202 antwoordt). }
function Dr202MidiChecks(ASession: TDr202Session; ANowMs: Int64): TMidiChecks;

implementation

function Dr202MidiChecks(ASession: TDr202Session; ANowMs: Int64): TMidiChecks;
begin
  Result := RolandWatchChecks(ASession.Watch, ANowMs, 'DR-202',
    'No answer from the DR-202. Check the in and out cables|and SYS EXCLUS (MIDI page and the DR-202).');
end;

procedure TDr202MidiPage.Setup(ASession: TDr202Session);

  function Channel(ATop: Integer; const ATitle: string; AValue: Integer): TStyleStepper;
  begin
    Result := AddStepper(24, ATop, 320, 24, ATitle, 90, NumberChange);
    Result.SetNumbers(1, 16);
    Result.SetIndexSilent(AValue - 1);
  end;

begin
  inherited Setup(ASession);

  AddPanel(10, 10, 350, 285, 'CONNECTION');
  AddText(24, 36, 90, 24, 'MIDI PORT', 9);
  FPortText := AddText(114, 36, 230, 24, '', 9, TTextAlign.Leading, True);
  FDevice := AddStepper(24, 66, 320, 24, 'SYS EXCLUS', 90, NumberChange);
  FDevice.SetNumbers(DR202_DEVICE_MIN, DR202_DEVICE_MAX);
  FDevice.SetIndexSilent(Session.Settings.DeviceId - DR202_DEVICE_MIN);
  FDrum := Channel(104, 'DRUM CHANNEL', Session.Settings.DrumChannel);
  FBass := Channel(134, 'BASS CHANNEL', Session.Settings.BassChannel);
  FExt := Channel(164, 'EXT CHANNEL', Session.Settings.ExtChannel);
  AddButton(24, 204, 156, 28, 'MIDI CHECK', ChecksClick);
  AddButton(188, 204, 156, 28, 'NEXT PORT', NextPortClick);
  AddText(24, 244, 320, 16, 'Channels and device ID as on the DR-202.', 8);
  AddText(24, 262, 320, 16, 'MIDI CHECK shows whether the DR-202 answers.', 8);

  AddPanel(10, 305, 900, 215, 'LOG (TX sent, RX received)');
  FLog := TStyleList.Create(Self);
  FLog.OnGetLine := GetLogLine;
  AddControl(FLog, 20, 330, 880, 180);

  FShownPort := #0;
  Tick;
end;

procedure TDr202MidiPage.NumberChange(Sender: TObject);
begin
  Session.Settings.DeviceId := DR202_DEVICE_MIN + FDevice.ItemIndex;
  Session.Settings.DrumChannel := FDrum.ItemIndex + 1;
  Session.Settings.BassChannel := FBass.ItemIndex + 1;
  Session.Settings.ExtChannel := FExt.ItemIndex + 1;
  Session.ApplySettings;
end;

procedure TDr202MidiPage.ChecksClick(Sender: TObject);
begin
  if Assigned(FOnShowChecks) then
    FOnShowChecks(Self);
end;

procedure TDr202MidiPage.NextPortClick(Sender: TObject);
begin
  Session.Watch.CyclePort(NowMs);
  Tick;
end;

procedure TDr202MidiPage.Tick;
var
  lPort: string;
begin
  if Session.Settings.OutPort = '' then
    lPort := 'none - click NEXT PORT'
  else
    lPort := RolandStripPortIndex(Session.Settings.OutPort);
  if not Session.Connected then
    lPort := lPort + ' (closed)';
  if lPort <> FShownPort then
  begin
    FShownPort := lPort;
    SetText(FPortText, lPort);
  end;
  if FLogRevision <> Session.LogRevision then
  begin
    FLogRevision := Session.LogRevision;
    FLog.SetCount(Session.Log.Count, True);
  end;
end;

function TDr202MidiPage.GetLogLine(Sender: TObject; AIndex: Integer): string;
begin
  Result := Session.Log[AIndex];
end;

end.
