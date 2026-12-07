unit uDr202PageMidi;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De pagina MIDI: poorten, device-ID en kanalen, de controles van de verbinding (het gedeelde
  MIDI-tabblad van de VSR) en het logboek. }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils,
{$ELSE}
  System.Classes, System.SysUtils,
{$ENDIF}
  uStylePage, uStyleStepper, uStyleList, uStylePlatform, uRolandMidiView, uRolandMidiSetup,
  uDr202SysEx, uDr202Session, uDr202Page;

type
  TDr202MidiPage = class(TDr202Page)
  private
    FIn, FOut, FDevice, FDrum, FBass, FExt: TStyleStepper;
    FView: TRolandMidiView;
    FLog: TStyleList;
    FLogRevision: Integer;
    FShown: string;
    FOnClose: TNotifyEvent;
    procedure ViewClose(Sender: TObject);
    procedure FillPorts;
    procedure PortChange(Sender: TObject);
    procedure NumberChange(Sender: TObject);
    procedure ConnectClick(Sender: TObject);
    procedure DisconnectClick(Sender: TObject);
    procedure RefreshClick(Sender: TObject);
    procedure TestClick(Sender: TObject);
    procedure CheckClick(Sender: TObject; AIndex: Integer);
    function GetLogLine(Sender: TObject; AIndex: Integer): string;
    procedure UpdateChecks;
  public
    procedure Setup(ASession: TDr202Session); override;
    { Regelmatig aanroepen: werkt de controles en het logboek bij. }
    procedure Tick;
    { De X van het MIDI-tabblad. }
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
  end;

implementation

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
  FIn := AddStepper(24, 36, 320, 24, 'MIDI IN', 90, PortChange);
  FOut := AddStepper(24, 66, 320, 24, 'MIDI OUT', 90, PortChange);
  FDevice := AddStepper(24, 96, 320, 24, 'SYS EXCLUS', 90, NumberChange);
  FDevice.SetNumbers(DR202_DEVICE_MIN, DR202_DEVICE_MAX);
  FDevice.SetIndexSilent(Session.Settings.DeviceId - DR202_DEVICE_MIN);
  FDrum := Channel(134, 'DRUM CHANNEL', Session.Settings.DrumChannel);
  FBass := Channel(164, 'BASS CHANNEL', Session.Settings.BassChannel);
  FExt := Channel(194, 'EXT CHANNEL', Session.Settings.ExtChannel);
  AddButton(24, 232, 100, 28, 'CONNECT', ConnectClick);
  AddButton(130, 232, 100, 28, 'DISCONNECT', DisconnectClick);
  AddButton(236, 232, 108, 28, 'PORTS', RefreshClick);
  AddText(24, 268, 320, 16, 'Channels and device ID as on the DR-202.', 8);

  AddPanel(10, 305, 900, 215, 'LOG (TX sent, RX received)');
  FLog := TStyleList.Create(Self);
  FLog.OnGetLine := GetLogLine;
  AddControl(FLog, 20, 330, 880, 180);

  FView := TRolandMidiView.Create(Self);
  FView.Parent := Self;
  PlaceControl(FView, 370, 10, 540, 285);
  FView.Title := 'DR-202';
  FView.OnCheckClick := CheckClick;
  FView.OnClose := ViewClose;
  FView.OkText := 'THE DR-202 IS CONNECTED';
  FView.NotOkText := 'THE DR-202 CANNOT BE CONTROLLED YET';

  FillPorts;
  UpdateChecks;
end;

procedure TDr202MidiPage.FillPorts;
var
  lIns, lOuts: TStringList;

  procedure Fill(AStepper: TStyleStepper; APorts: TStringList; var AChosen: string);
  var
    lI, lFound: Integer;
  begin
    AStepper.Items.Clear;
    lFound := -1;
    for lI := 0 to APorts.Count - 1 do
    begin
      AStepper.Items.Add(RolandStripPortIndex(APorts[lI]));
      if (AChosen <> '') and (AStepper.Items[lI] = AChosen) then
        lFound := lI;
    end;
    if lFound >= 0 then
      AStepper.SetIndexSilent(lFound)
    else if AStepper.Items.Count > 0 then
    begin
      AStepper.SetIndexSilent(0);
      if AChosen = '' then
        AChosen := AStepper.Text;
    end;
  end;

begin
  lIns := TStringList.Create;
  lOuts := TStringList.Create;
  try
    Session.Channel.ListPorts(lIns, lOuts);
    Fill(FIn, lIns, Session.Settings.InPort);
    Fill(FOut, lOuts, Session.Settings.OutPort);
  finally
    lOuts.Free;
    lIns.Free;
  end;
end;

procedure TDr202MidiPage.ViewClose(Sender: TObject);
begin
  if Assigned(FOnClose) then
    FOnClose(Self);
end;

procedure TDr202MidiPage.PortChange(Sender: TObject);
begin
  Session.Settings.InPort := FIn.Text;
  Session.Settings.OutPort := FOut.Text;
  if Session.Connected then
    Session.Connect;
end;

procedure TDr202MidiPage.NumberChange(Sender: TObject);
begin
  Session.Settings.DeviceId := DR202_DEVICE_MIN + FDevice.ItemIndex;
  Session.Settings.DrumChannel := FDrum.ItemIndex + 1;
  Session.Settings.BassChannel := FBass.ItemIndex + 1;
  Session.Settings.ExtChannel := FExt.ItemIndex + 1;
  Session.ApplySettings;
end;

procedure TDr202MidiPage.ConnectClick(Sender: TObject);
begin
  Session.Settings.InPort := FIn.Text;
  Session.Settings.OutPort := FOut.Text;
  Session.Connect;
  UpdateChecks;
end;

procedure TDr202MidiPage.DisconnectClick(Sender: TObject);
begin
  Session.Disconnect;
  UpdateChecks;
end;

procedure TDr202MidiPage.RefreshClick(Sender: TObject);
begin
  FillPorts;
end;

procedure TDr202MidiPage.TestClick(Sender: TObject);
begin
  Session.RequestIdentity;
end;

procedure TDr202MidiPage.CheckClick(Sender: TObject; AIndex: Integer);
begin
  if (AIndex = 0) or not Session.Connected then
    ConnectClick(Sender)
  else
    TestClick(Sender);
end;

procedure TDr202MidiPage.UpdateChecks;
var
  lChecks: TMidiChecks;
  lKey: string;
  lI: Integer;

  procedure Add(AIndex: Integer; const ACaption, ADetail, AFix: string; AOk: Boolean);
  begin
    lChecks[AIndex].Caption := ACaption;
    lChecks[AIndex].Detail := ADetail;
    lChecks[AIndex].Fix := AFix;
    lChecks[AIndex].Ok := AOk;
    lChecks[AIndex].Clickable := True;
  end;

begin
  lChecks := nil;
  SetLength(lChecks, 2);
  Add(0, 'MIDI ports', Session.Settings.InPort + ' / ' + Session.Settings.OutPort,
    'Choose the ports on the left and click here.', Session.Connected);
  Add(1, 'DR-202 answers', 'Identity Request',
    'Power on, in and out cables, same SYS EXCLUS.|Click to test again.', Session.IdentityOk);
  lKey := '';
  for lI := 0 to High(lChecks) do
    lKey := lKey + lChecks[lI].Detail + IntToStr(Ord(lChecks[lI].Ok)) + ';';
  if lKey <> FShown then
  begin
    FShown := lKey;
    FView.SetChecks(lChecks);
  end;
end;

procedure TDr202MidiPage.Tick;
begin
  UpdateChecks;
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
