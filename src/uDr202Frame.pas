unit uDr202Frame;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ Het hele scherm van de editor: kop met titel, display en tabbladen, en de pagina's. Los van het
  venster, zodat een ander programma het kan inbouwen. De host roept Tick aan (elke 10-20 ms). }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils, uGfxLcl,
{$ELSE}
  System.Classes, System.SysUtils, System.UITypes, FMX.Types,
{$ENDIF}
  uTheme, uStylePage, uStyleLcd, uToolButton, uStylePlatform, uDr202Session, uDr202Page,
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
    FRevision: Integer;
    FActive: Integer;
    procedure TabClick(Sender: TObject);
    procedure MidiClose(Sender: TObject);
    procedure DeviceMessage(Sender: TObject; AOutgoing: Boolean; const ABytes: TBytes);
    procedure ShowStatus;
  public
    procedure Setup(ASession: TDr202Session);
    procedure ShowPage(AIndex: Integer);
    procedure Tick;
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
  FMidi.OnClose := MidiClose;
  for lI := 0 to DR202_PAGE_COUNT - 1 do
  begin
    FPages[lI].Visible := False;
    AddControl(FPages[lI], 0, 62, DR202_PAGE_WIDTH, DR202_PAGE_HEIGHT);
    FPages[lI].Setup(FSession);
  end;

  FSession.OnDeviceMessage := DeviceMessage;
  FRevision := -1;
  FActive := -1;
  ShowPage(DR202_PAGE_COUNT - 1);             // begin bij MIDI: eerst verbinden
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

procedure TDr202Frame.MidiClose(Sender: TObject);
begin
  ShowPage(0);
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
begin
  FSession.Poll(NowMs);
  FMidi.Tick;
  ShowStatus;
  if FRevision <> FSession.Revision then
  begin
    FRevision := FSession.Revision;
    FPages[FActive].SessionChanged;
  end;
end;

end.
