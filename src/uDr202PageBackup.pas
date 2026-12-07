unit uDr202PageBackup;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De pagina BACKUP: een bulk dump van de DR-202 ontvangen of opvragen, als .syx bewaren en laden,
  en terugsturen. }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils, uGfxLcl,
{$ELSE}
  System.Classes, System.SysUtils, System.UITypes, FMX.Types,
{$ENDIF}
  uStylePage, uStyleStepper, uStylePlatform, uDr202SysEx, uDr202Session, uDr202Page;

type
  TDr202BackupPage = class(TDr202Page)
  private
    FFileName: string;
    FCounts: array[TDr202Area] of Integer;
    FTotal: Integer;
    FStatusText: Integer;
    FFileText: Integer;
    FInterval: TStyleStepper;
    procedure ListenClick(Sender: TObject);
    procedure RequestAllClick(Sender: TObject);
    procedure RequestKitsClick(Sender: TObject);
    procedure RequestSystemClick(Sender: TObject);
    procedure RequestSequenceClick(Sender: TObject);
    procedure OpenClick(Sender: TObject);
    procedure SaveClick(Sender: TObject);
    procedure SendClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure IntervalChange(Sender: TObject);
  public
    procedure Setup(ASession: TDr202Session); override;
    procedure SessionChanged; override;
  end;

implementation

const
  cIntervals: array[0..5] of Integer = (20, 40, 60, 100, 200, 500);

procedure TDr202BackupPage.Setup(ASession: TDr202Session);
var
  lArea: TDr202Area;
  lI, lY: Integer;
begin
  inherited Setup(ASession);

  AddPanel(10, 10, 290, 250, 'FROM THE DR-202');
  AddButton(24, 40, 262, 30, 'LISTEN FOR DUMP', ListenClick);
  AddText(24, 76, 262, 16, 'Or request it:', 8);
  AddButton(24, 96, 262, 30, 'ALL', RequestAllClick);
  AddButton(24, 132, 262, 30, 'KITS', RequestKitsClick);
  AddButton(24, 168, 262, 30, 'SYSTEM', RequestSystemClick);
  AddButton(24, 204, 262, 30, 'SONGS AND PATTERNS', RequestSequenceClick);

  AddPanel(315, 10, 290, 250, 'FILE');
  AddButton(329, 40, 262, 30, 'OPEN .SYX', OpenClick);
  AddButton(329, 76, 262, 30, 'SAVE AS .SYX', SaveClick);
  FFileText := AddText(329, 112, 262, 16, '', 8);

  AddPanel(620, 10, 290, 250, 'SEND BACK');
  AddButton(634, 40, 262, 30, 'SEND TO DR-202', SendClick);
  AddButton(634, 76, 262, 30, 'STOP', StopClick);
  FInterval := AddStepper(634, 114, 262, 24, 'DELAY', 60, IntervalChange);
  for lI := 0 to High(cIntervals) do
  begin
    FInterval.Items.Add(IntToStr(cIntervals[lI]) + ' ms');
    if cIntervals[lI] = Session.Settings.IntervalMs then
      FInterval.SetIndexSilent(lI);
  end;
  AddText(634, 150, 262, 16, 'First put the DR-202 in MIDI mode', 8);
  AddText(634, 166, 262, 16, '([MIDI] button) and stop playback.', 8);
  AddText(634, 190, 262, 16, 'Sending overwrites what is', 8);
  AddText(634, 206, 262, 16, 'in the unit now.', 8);

  AddPanel(10, 275, 440, 150, 'DUMP CONTENTS');
  lY := 305;
  for lArea := Low(TDr202Area) to High(TDr202Area) do
  begin
    AddText(24, lY, 220, 18, Dr202AreaName(lArea));
    FCounts[lArea] := AddText(250, lY, 180, 18, '');
    Inc(lY, 22);
  end;
  FTotal := AddText(24, lY + 8, 400, 18, '', 9);

  AddPanel(465, 275, 445, 150, 'STARTING A DUMP ON THE DR-202');
  AddText(479, 305, 420, 18, '1. Click LISTEN FOR DUMP here');
  AddText(479, 327, 420, 18, '2. Press [MIDI] on the DR-202');
  AddText(479, 349, 420, 18, '3. Cursor to BULK DUMP, choose with VALUE');
  AddText(479, 371, 420, 18, '4. Press [TAP/ENTER]');

  AddPanel(10, 440, 900, 80, 'STATUS');
  FStatusText := AddText(24, 470, 870, 22, '', 11, TTextAlign.Leading, True);
  SessionChanged;
end;

procedure TDr202BackupPage.SessionChanged;
var
  lArea: TDr202Area;
  lBytes: Integer;
  lText: string;
begin
  for lArea := Low(TDr202Area) to High(TDr202Area) do
  begin
    lBytes := Session.Dump.BytesInRange(Dr202AreaAddress(lArea), Dr202AreaSize(lArea));
    if lBytes = 0 then
      SetText(FCounts[lArea], '-')
    else
      SetText(FCounts[lArea], Format('%d bytes', [lBytes]));
  end;
  lText := Format('Total %d messages, %d bytes', [Session.Dump.PacketCount,
    Session.Dump.ByteCount]);
  if Session.Dump.Modified then
    lText := lText + ' (modified)';
  SetText(FTotal, lText);
  SetText(FStatusText, Session.Status);
  SetText(FFileText, ExtractFileName(FFileName));
end;

procedure TDr202BackupPage.ListenClick(Sender: TObject);
begin
  FFileName := '';
  Session.Listen;
end;

procedure TDr202BackupPage.RequestAllClick(Sender: TObject);
begin
  FFileName := '';
  Session.Request([daKits, daSystem, daSequence]);
end;

procedure TDr202BackupPage.RequestKitsClick(Sender: TObject);
begin
  FFileName := '';
  Session.Request([daKits]);
end;

procedure TDr202BackupPage.RequestSystemClick(Sender: TObject);
begin
  FFileName := '';
  Session.Request([daSystem]);
end;

procedure TDr202BackupPage.RequestSequenceClick(Sender: TObject);
begin
  FFileName := '';
  Session.Request([daSequence]);
end;

procedure TDr202BackupPage.OpenClick(Sender: TObject);
var
  lName: string;
begin
  lName := '';
  if not AskOpenFile('Open dump', 'syx', lName) then
    Exit;
  try
    Session.LoadDump(lName);
    FFileName := lName;
  except
    on E: Exception do
      Session.AddLog('Open failed: ' + E.Message);
  end;
  SessionChanged;
end;

procedure TDr202BackupPage.SaveClick(Sender: TObject);
var
  lName: string;
begin
  if Session.Dump.PacketCount = 0 then
    Exit;
  lName := FFileName;
  if lName = '' then
    lName := 'DR202-' + FormatDateTime('yyyymmdd-hhnn', Now) + '.syx';
  if not AskSaveFile('Save dump', 'syx', lName) then
    Exit;
  Session.SaveDump(lName);
  FFileName := lName;
  SessionChanged;
end;

procedure TDr202BackupPage.SendClick(Sender: TObject);
var
  lText: string;
begin
  if Session.Dump.PacketCount = 0 then
  begin
    Session.StartSend;                          // zet de melding
    Exit;
  end;
  lText := Format('Send the dump (%d messages) to the DR-202? What is in the unit now will be ' +
    'overwritten.', [Session.Dump.PacketCount]);
  if Session.Dump.Modified then
    lText := lText + ' Bytes have been edited and the data layout is not documented, ' +
      'so save an unmodified backup first.';
  if AskYesNo(lText) then
    Session.StartSend;
end;

procedure TDr202BackupPage.StopClick(Sender: TObject);
begin
  Session.Cancel;
end;

procedure TDr202BackupPage.IntervalChange(Sender: TObject);
begin
  Session.Settings.IntervalMs := cIntervals[FInterval.ItemIndex];
end;

end.
