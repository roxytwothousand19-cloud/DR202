unit uDr202PageData;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De pagina DATA: de bytes van de dump bekijken en aanpassen, en de dump vergelijken met een
  bewaarde. Omdat Roland de indeling niet beschrijft, is vergelijken de manier om te vinden waar
  een instelling staat. }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils, uGfxLcl,
{$ELSE}
  System.Classes, System.SysUtils, System.UITypes, FMX.Types,
{$ENDIF}
  uStylePage, uStyleList, uStyleHexView, uStylePlatform, uRolandBulk, uDr202SysEx,
  uDr202Session, uDr202Page;

type
  TDr202DataPage = class(TDr202Page)
  private
    FHex: TStyleHexView;
    FList: TStyleList;
    FCompare: TRolandBulkDump;
    FDiffs: TRolandBulkDiffs;
    FMarked: array of Boolean;
    FCompareName: string;
    FByteText: Integer;
    FAreaText: Integer;
    FDiffText: Integer;
    procedure GetByte(Sender: TObject; AIndex: Integer; out AAddress: Integer; out AValue: Byte;
      out AMarked: Boolean);
    function GetDiffLine(Sender: TObject; AIndex: Integer): string;
    procedure DiffSelect(Sender: TObject; AIndex: Integer);
    procedure ByteSelect(Sender: TObject);
    procedure Change(ADelta: Integer);
    procedure Minus16Click(Sender: TObject);
    procedure Minus1Click(Sender: TObject);
    procedure Plus1Click(Sender: TObject);
    procedure Plus16Click(Sender: TObject);
    procedure KitsClick(Sender: TObject);
    procedure SystemClick(Sender: TObject);
    procedure SequenceClick(Sender: TObject);
    procedure JumpTo(AArea: TDr202Area);
    procedure CompareClick(Sender: TObject);
    procedure ClearClick(Sender: TObject);
    procedure Recompare;
    procedure ShowByte;
  public
    destructor Destroy; override;
    procedure Setup(ASession: TDr202Session); override;
    procedure SessionChanged; override;
    { Vergelijkt met een bestand, zonder bestandsvenster (ook voor tests). }
    procedure CompareWith(const AFileName: string);
  end;

implementation

destructor TDr202DataPage.Destroy;
begin
  FCompare.Free;
  inherited Destroy;
end;

procedure TDr202DataPage.Setup(ASession: TDr202Session);
begin
  inherited Setup(ASession);
  FCompare := TRolandBulkDump.Create(Dr202Profile);

  AddPanel(10, 10, 620, 510, 'DUMP BYTES');
  AddButton(24, 36, 90, 24, 'KITS', KitsClick);
  AddButton(120, 36, 90, 24, 'SYSTEM', SystemClick);
  AddButton(216, 36, 90, 24, 'SONGS', SequenceClick);
  FAreaText := AddText(320, 40, 300, 16, '', 8);
  FHex := TStyleHexView.Create(Self);
  FHex.OnGetByte := GetByte;
  FHex.OnSelect := ByteSelect;
  AddControl(FHex, 20, 70, 600, 400);
  FByteText := AddText(24, 484, 380, 20, '', 9, TTextAlign.Leading, True);
  AddButton(408, 480, 48, 28, '-16', Minus16Click);
  AddButton(460, 480, 48, 28, '-1', Minus1Click);
  AddButton(512, 480, 48, 28, '+1', Plus1Click);
  AddButton(564, 480, 48, 28, '+16', Plus16Click);

  AddPanel(645, 10, 265, 510, 'COMPARE');
  AddButton(657, 36, 241, 28, 'COMPARE WITH .SYX', CompareClick);
  AddButton(657, 70, 241, 28, 'CLEAR COMPARE', ClearClick);
  FDiffText := AddText(657, 104, 241, 16, '', 8);
  AddText(657, 120, 241, 16, 'address      file > now', 8);
  FList := TStyleList.Create(Self);
  FList.OnGetLine := GetDiffLine;
  FList.OnSelect := DiffSelect;
  AddControl(FList, 655, 140, 245, 370);
  SessionChanged;
end;

procedure TDr202DataPage.Recompare;
var
  lI, lIndex: Integer;
begin
  FMarked := nil;
  FDiffs := nil;
  if (FCompare.PacketCount > 0) and (Session.Dump.PacketCount > 0) then
    FDiffs := Session.Dump.Diff(FCompare);
  SetLength(FMarked, Session.Dump.ByteCount);
  for lI := 0 to High(FDiffs) do
    if FDiffs[lI].NewValue >= 0 then
    begin
      lIndex := Session.Dump.IndexOfAddress(FDiffs[lI].Address);
      if lIndex >= 0 then
        FMarked[lIndex] := True;
    end;
  FList.SetCount(Length(FDiffs));
  if FCompare.PacketCount = 0 then
    SetText(FDiffText, '')
  else
    SetText(FDiffText, Format('%d differences with %s', [Length(FDiffs), FCompareName]));
end;

procedure TDr202DataPage.SessionChanged;
begin
  // tijdens ontvangen niet na elk bericht vergelijken: dat gebeurt als de dump compleet is
  if not Session.Receiving then
    Recompare
  else
    SetLength(FMarked, Session.Dump.ByteCount);
  FHex.SetCount(Session.Dump.ByteCount);
  ShowByte;
end;

procedure TDr202DataPage.ShowByte;
var
  lIndex, lAddress, lValue: Integer;
  lArea: TDr202Area;
begin
  lIndex := FHex.Selected;
  if (lIndex < 0) or (lIndex >= Session.Dump.ByteCount) then
  begin
    SetText(FByteText, 'Click a byte to select it');
    SetText(FAreaText, '');
    Exit;
  end;
  lAddress := Session.Dump.ByteAddress(lIndex);
  lValue := Session.Dump.ByteValue(lIndex);
  SetText(FByteText, Format('%s  =  %.2x  (%d)', [SevenBitAddressText(lAddress), lValue, lValue]));
  if Dr202AreaOfAddress(lAddress, lArea) then
    SetText(FAreaText, Dr202AreaName(lArea));
end;

procedure TDr202DataPage.GetByte(Sender: TObject; AIndex: Integer; out AAddress: Integer;
  out AValue: Byte; out AMarked: Boolean);
begin
  AAddress := Session.Dump.ByteAddress(AIndex);
  AValue := Session.Dump.ByteValue(AIndex);
  AMarked := (AIndex < Length(FMarked)) and FMarked[AIndex];
end;

function TDr202DataPage.GetDiffLine(Sender: TObject; AIndex: Integer): string;

  function Value(AValue: Integer): string;
  begin
    if AValue < 0 then
      Result := '--'
    else
      Result := IntToHex(AValue, 2);
  end;

begin
  Result := Format('%s  %s > %s', [SevenBitAddressText(FDiffs[AIndex].Address),
    Value(FDiffs[AIndex].OldValue), Value(FDiffs[AIndex].NewValue)]);
end;

procedure TDr202DataPage.DiffSelect(Sender: TObject; AIndex: Integer);
begin
  FHex.Select(Session.Dump.IndexOfAddress(FDiffs[AIndex].Address));
  ShowByte;
end;

procedure TDr202DataPage.ByteSelect(Sender: TObject);
begin
  ShowByte;
end;

procedure TDr202DataPage.Change(ADelta: Integer);
var
  lIndex, lValue: Integer;
begin
  lIndex := FHex.Selected;
  if (lIndex < 0) or Session.Receiving or Session.Sending then
    Exit;
  lValue := Session.Dump.ByteValue(lIndex) + ADelta;
  if lValue < 0 then
    lValue := 0
  else if lValue > $7F then
    lValue := $7F;
  Session.Dump.SetByteValue(lIndex, lValue);
  Session.DumpEdited;
  SessionChanged;
  FHex.Repaint;
end;

procedure TDr202DataPage.Minus16Click(Sender: TObject);
begin
  Change(-16);
end;

procedure TDr202DataPage.Minus1Click(Sender: TObject);
begin
  Change(-1);
end;

procedure TDr202DataPage.Plus1Click(Sender: TObject);
begin
  Change(1);
end;

procedure TDr202DataPage.Plus16Click(Sender: TObject);
begin
  Change(16);
end;

procedure TDr202DataPage.JumpTo(AArea: TDr202Area);
var
  lI: Integer;
  lFound: TDr202Area;
begin
  lI := 0;
  while lI < Session.Dump.ByteCount do
  begin
    if Dr202AreaOfAddress(Session.Dump.ByteAddress(lI), lFound) and (lFound = AArea) then
    begin
      FHex.Select(lI);
      ShowByte;
      Exit;
    end;
    Inc(lI);
  end;
  SetText(FAreaText, Dr202AreaName(AArea) + ': not in the dump');
end;

procedure TDr202DataPage.KitsClick(Sender: TObject);
begin
  JumpTo(daKits);
end;

procedure TDr202DataPage.SystemClick(Sender: TObject);
begin
  JumpTo(daSystem);
end;

procedure TDr202DataPage.SequenceClick(Sender: TObject);
begin
  JumpTo(daSequence);
end;

procedure TDr202DataPage.CompareWith(const AFileName: string);
var
  lIgnored: Integer;
begin
  FCompare.LoadFromFile(AFileName, lIgnored);
  FCompareName := ExtractFileName(AFileName);
  SessionChanged;
  FHex.Repaint;
  FList.Repaint;
end;

procedure TDr202DataPage.CompareClick(Sender: TObject);
var
  lName: string;
begin
  lName := '';
  if not AskOpenFile('Compare with', 'syx', lName) then
    Exit;
  try
    CompareWith(lName);
  except
    on E: Exception do
      SetText(FDiffText, E.Message);
  end;
end;

procedure TDr202DataPage.ClearClick(Sender: TObject);
begin
  FCompare.Clear;
  SessionChanged;
  FHex.Repaint;
end;

end.
