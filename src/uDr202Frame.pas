unit uDr202Frame;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ Het hele scherm van de editor: kop met titel, display en tabbladen, de pagina's en het MIDI-paneel.
  Los van het venster, zodat een ander programma het kan inbouwen. De host roept Tick aan (elke
  10-20 ms).

  Het MIDI-paneel werkt zoals dat van de VSR-recorder: het zweeft midden boven de pagina's, opent
  bij het opstarten vanzelf als de DR-202 nog niet te bedienen is, en een klik op een regel lost het
  op (poortregel: volgende poort; de andere: een verse test). }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils, uGfxLcl,
{$ELSE}
  System.Classes, System.SysUtils, System.UITypes, FMX.Types,
{$ENDIF}
  uTheme, uStylePage, uRolandMidiView, uRolandMidiCheck, uStyleLcd, uToolButton, uStylePlatform, uDr202Session, uDr202Page,
  uDr202PageBackup, uDr202PageData, uDr202PagePlay, uDr202PageMidi;

const
  DR202_WIDTH = DR202_PAGE_WIDTH;
  DR202_HEIGHT = DR202_PAGE_HEIGHT + 62;
  DR202_PAGE_COUNT = 4;

type
  TDr202Frame = class(TStylePage)
  private
    FSession: TDr202Session;
    FLcd: TStyleLcd;
    FPages: array[0..DR202_PAGE_COUNT - 1] of TDr202Page;
    FTabs: array[0..DR202_PAGE_COUNT - 1] of TToolButton;
    FBackup: TDr202BackupPage;
    FData: TDr202DataPage;
    FPlay: TDr202PlayPage;
    FMidi: TDr202MidiPage;
    FChecks: TRolandMidiView;
    FStartMs: Int64;
    FChecksAutoShown: Boolean;
    FAutoShowChecks: Boolean;
    FRevision: Integer;
    FActive: Integer;
    procedure TabClick(Sender: TObject);
    procedure ChecksShow(Sender: TObject);
    procedure ChecksClose(Sender: TObject);
    procedure ChecksClick(Sender: TObject; AIndex: Integer);
    procedure UpdateChecks(ANow: Int64);
    procedure DeviceMessage(Sender: TObject; AOutgoing: Boolean; const ABytes: TBytes);
    procedure ShowStatus;
  public
    procedure Setup(ASession: TDr202Session);
    procedure ShowPage(AIndex: Integer);
    procedure Tick;
    { Toont het MIDI-paneel. }
    procedure ShowChecks;
    { Aantal schermen voor de snap-modus: de pagina's en het MIDI-paneel. }
    function SnapCount: Integer;
    { Toont scherm AIndex (0 .. SnapCount - 1) voor de snap-modus. }
    procedure ShowSnap(AIndex: Integer);
    { False: het MIDI-paneel niet vanzelf openen (bijvoorbeeld bij -snap). Standaard True. }
    property AutoShowChecks: Boolean read FAutoShowChecks write FAutoShowChecks;
    property DataPage: TDr202DataPage read FData;
  end;

implementation

const
  cTabNames: array[0..DR202_PAGE_COUNT - 1] of string = ('BACKUP', 'DATA', 'PLAY', 'MIDI');

procedure TDr202Frame.Setup(ASession: TDr202Session);
var
  lI: Integer;
begin
  FSession := ASession;
  BackColor := clBackground;
  AddText(14, 10, 220, 24, 'Dr.Groove DR-202', 15, TTextAlign.Leading, True);
  AddText(14, 36, 220, 18, 'editor', 9);
  FLcd := TStyleLcd.Create(Self);
  AddControl(FLcd, 240, 10, 280, 44);
  for lI := 0 to DR202_PAGE_COUNT - 1 do
  begin
    FTabs[lI] := AddButton(545 + lI * 92, 16, 86, 32, cTabNames[lI], TabClick);
    FTabs[lI].Tag := lI;
  end;

  FBackup := TDr202BackupPage.Create(Self);
  FData := TDr202DataPage.Create(Self);
  FPlay := TDr202PlayPage.Create(Self);
  FMidi := TDr202MidiPage.Create(Self);
  FPages[0] := FBackup;
  FPages[1] := FData;
  FPages[2] := FPlay;
  FPages[3] := FMidi;
  FMidi.OnShowChecks := ChecksShow;
  for lI := 0 to DR202_PAGE_COUNT - 1 do
  begin
    FPages[lI].Visible := False;
    AddControl(FPages[lI], 0, 62, DR202_PAGE_WIDTH, DR202_PAGE_HEIGHT);
    FPages[lI].Setup(FSession);
  end;

  // het MIDI-paneel, midden boven de pagina's (als laatste gemaakt, dus bovenop)
  FChecks := TRolandMidiView.Create(Self);
  FChecks.Parent := Self;
  FChecks.Title := 'MIDI SETUP';
  FChecks.OkText := 'ALL SETTINGS OK - YOU CAN CLOSE THIS SCREEN';
  FChecks.NotOkText := 'THE DR-202 CANNOT BE CONTROLLED YET';
  FChecks.OnCheckClick := ChecksClick;
  FChecks.OnClose := ChecksClose;
  FChecks.Visible := False;

  FSession.OnDeviceMessage := DeviceMessage;
  FAutoShowChecks := True;
  FStartMs := NowMs;
  FRevision := -1;
  FActive := -1;
  ShowPage(0);                                // BACKUP; het MIDI-paneel komt erover als dat nodig is
  ShowStatus;
end;

procedure TDr202Frame.ShowPage(AIndex: Integer);
var
  lI: Integer;
begin
  FActive := AIndex;
  for lI := 0 to DR202_PAGE_COUNT - 1 do
  begin
    FPages[lI].Visible := lI = AIndex;
    FTabs[lI].Selected := lI = AIndex;
  end;
  FPages[AIndex].SessionChanged;
end;

procedure TDr202Frame.TabClick(Sender: TObject);
begin
  ShowPage(TToolButton(Sender).Tag);
end;

function TDr202Frame.SnapCount: Integer;
begin
  Result := DR202_PAGE_COUNT + 1;
end;

procedure TDr202Frame.ShowSnap(AIndex: Integer);
begin
  FChecks.Visible := False;
  if AIndex < DR202_PAGE_COUNT then
    ShowPage(AIndex)
  else
  begin
    ShowPage(0);
    ShowChecks;
  end;
end;

procedure TDr202Frame.ShowChecks;
const
  cWidth = 370;                               // de breedte van het VSR-tabblad
var
  lHeight: Single;
begin
  UpdateChecks(NowMs);
  lHeight := 66 + 62 * Length(FChecks.Checks); // kop, regels en eindmelding (zie uRolandMidiView)
  PlaceControl(FChecks, (DR202_WIDTH - cWidth) / 2, 62 + (DR202_PAGE_HEIGHT - lHeight) / 2,
    cWidth, lHeight);
  FChecks.Visible := True;
  FChecks.BringToFront;
  FSession.Watch.AskSoon(NowMs);              // meteen een verse controle
end;

procedure TDr202Frame.ChecksShow(Sender: TObject);
begin
  ShowChecks;
end;

procedure TDr202Frame.ChecksClose(Sender: TObject);
begin
  FChecks.Visible := False;
end;

{ Poortregel: de volgende poort; de andere: een verse test. }
procedure TDr202Frame.ChecksClick(Sender: TObject; AIndex: Integer);
begin
  if AIndex = 0 then
    FSession.Watch.CyclePort(NowMs)
  else
    FSession.Watch.RunTest(NowMs);
  UpdateChecks(NowMs);
end;

procedure TDr202Frame.UpdateChecks(ANow: Int64);
begin
  FChecks.SetChecks(Dr202MidiChecks(FSession, ANow));
end;

procedure TDr202Frame.DeviceMessage(Sender: TObject; AOutgoing: Boolean; const ABytes: TBytes);
begin
  FPlay.DeviceMessage(ABytes);
end;

procedure TDr202Frame.ShowStatus;
var
  lLine: string;
begin
  if FSession.Connected and FSession.IdentityOk then
    lLine := 'DR-202 CONNECTED'
  else if FSession.Connected then
    lLine := 'PORTS OPEN'
  else
    lLine := 'NOT CONNECTED';
  FLcd.SetLines(lLine, FSession.Status);
end;

procedure TDr202Frame.Tick;
var
  lNow: Int64;
begin
  lNow := NowMs;
  FSession.Poll(lNow);
  // de verbinding alleen bewaken zolang het paneel open is, of in de eerste seconden
  FSession.Watch.Tick(lNow, FChecks.Visible or (FAutoShowChecks and not FChecksAutoShown));
  if FChecks.Visible then
    UpdateChecks(lNow);
  if FAutoShowChecks and not FChecksAutoShown and (lNow - FStartMs >= 1500) then
  begin
    FChecksAutoShown := True;
    UpdateChecks(lNow);
    if not MidiChecksAllOk(FChecks.Checks) then
      ShowChecks;
  end;
  FMidi.Tick;
  ShowStatus;
  if FRevision <> FSession.Revision then
  begin
    FRevision := FSession.Revision;
    FPages[FActive].SessionChanged;
  end;
end;

end.
