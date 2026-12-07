program TestDr202;

{$MODE Delphi}
{$APPTYPE CONSOLE}

{ Controleert de DR-202-lagen zonder UI en zonder apparaat: SysEx, MIDI-toewijzingen,
  instellingen en de sessie (opvragen, ontvangen, terugsturen) met een nagebootste verbinding.

  Met een mapargument (TestDr202 <map>) schrijft het twee voorbeelddumps voor de schermcontrole. }

uses
  SysUtils, Classes, uRolandSysEx, uMidiMessages, uRolandBulk, uDr202SysEx, uDr202Midi,
  uDr202Kits, uDr202Settings, uDr202Session;

type
  { De sessie met een verbinding die alleen onthoudt wat er verstuurd wordt. }
  TFakeSession = class(TDr202Session)
  protected
    procedure Transmit(const AMsg: TBytes); override;
    function IsConnected: Boolean; override;
  public
    Sent: array of TBytes;
    Online: Boolean;
  end;

var
  Passed: Integer = 0;
  Failed: Integer = 0;

procedure TFakeSession.Transmit(const AMsg: TBytes);
begin
  SetLength(Sent, Length(Sent) + 1);
  Sent[High(Sent)] := Copy(AMsg);
end;

function TFakeSession.IsConnected: Boolean;
begin
  Result := Online;
end;

procedure Check(ACondition: Boolean; const AName: string);
begin
  if ACondition then
    Inc(Passed)
  else
  begin
    Inc(Failed);
    WriteLn('MISLUKT: ', AName);
  end;
end;

function Hex(const ABytes: TBytes): string;
var
  lI: Integer;
begin
  Result := '';
  for lI := 0 to Length(ABytes) - 1 do
    Result := Result + IntToHex(ABytes[lI], 2) + ' ';
  Result := Trim(Result);
end;

procedure TestSysEx;
var
  lArea: TDr202Area;
  lReply: TBytes;
  lData: array[0..14] of Byte = ($F0, $7E, $10, $06, $02, $41, $01, $13, $00, $00, $00, $03, $00,
    $00, $F7);
  lI: Integer;
begin
  // het voorbeeld van p. 87: de kits opvragen, checksum 50
  Check(Hex(BuildRQ1(Dr202Profile, $10, Dr202AreaAddress(daKits), Dr202AreaSize(daKits))) =
    'F0 41 10 00 13 11 00 00 00 00 30 00 00 00 50 F7', 'RQ1 voor de kits als in de handleiding');
  Check(Hex(BuildRQ1(Dr202Profile, $10, Dr202AreaAddress(daSystem), Dr202AreaSize(daSystem))) =
    'F0 41 10 00 13 11 40 00 00 00 10 00 00 00 30 F7', 'RQ1 voor het systeem');
  Check(Hex(BuildRQ1(Dr202Profile, $10, Dr202AreaAddress(daSequence), Dr202AreaSize(daSequence))) =
    'F0 41 10 00 13 11 50 00 00 00 20 00 00 00 10 F7', 'RQ1 voor songs en patterns');
  Check((Dr202DeviceByte(17) = $10) and (Dr202DeviceByte(32) = $1F), 'device-ID min een');
  Check(Dr202AreaOfAddress(RolandAddr([$41, 0, 0, 0]), lArea) and (lArea = daSystem), 'gebied');
  Check(not Dr202AreaOfAddress(RolandAddr([$7F, 0, 0, 0]), lArea), 'buiten de gebieden');
  SetLength(lReply, Length(lData));
  for lI := 0 to High(lData) do
    lReply[lI] := lData[lI];
  Check(Dr202IsIdentity(lReply), 'identity reply');
  lReply[7] := $14;
  Check(not Dr202IsIdentity(lReply), 'ander apparaat');
end;

procedure TestMidiMapping;
var
  lMsgs: TMidiMessages;
  lNote, lValue: Integer;
  lWhat: TDr202Modify;
begin
  lMsgs := Dr202KitSelect(10, False, 37);
  Check((Hex(lMsgs[0]) = 'B9 00 51') and (Hex(lMsgs[2]) = 'C9 25'), 'preset kit: bank 81');
  lMsgs := Dr202KitSelect(10, True, 90);
  Check((Hex(lMsgs[0]) = 'B9 00 55') and (Hex(lMsgs[2]) = 'C9 3F'), 'user kit: bank 85, max 63');
  lMsgs := Dr202ToneModify(2, dmCutoff, -50);
  Check((Hex(lMsgs[0]) = 'B1 63 01') and (Hex(lMsgs[1]) = 'B1 62 20') and
    (Hex(lMsgs[2]) = 'B1 06 0E'), 'cutoff van de part');
  lMsgs := Dr202DrumModify(10, 38, dmDecay, 50);
  Check((Hex(lMsgs[0]) = 'B9 63 17') and (Hex(lMsgs[1]) = 'B9 62 26') and
    (Hex(lMsgs[2]) = 'B9 06 72'), 'decay van een druminstrument');
  Check(Dr202DecodeModify($16, 42, 64, lNote, lWhat, lValue) and (lNote = 42) and
    (lWhat = dmResonance) and (lValue = 0), 'NRPN van een instrument lezen');
  Check(Dr202DecodeModify($01, $64, 90, lNote, lWhat, lValue) and (lNote = -1) and
    (lWhat = dmDecay) and (lValue = 26), 'NRPN van de part lezen');
  Check(not Dr202DecodeModify($02, 0, 0, lNote, lWhat, lValue), 'onbekende NRPN');
  Check((Dr202PadNote(0) = 36) and (Dr202PadNote(12) = 61) and (Dr202RollNote(12) = 112), 'pads');
  Check((Dr202PresetKitName(0) = 'HipHop 1') and (Dr202PresetKitName(37) = 'TR-909') and
    (Dr202PresetKitName(127) = 'Percussion') and (Dr202PresetKitName(128) = ''), 'kitnamen');
end;

procedure TestSettings;
var
  lFile: string;
  lA, lB: TDr202Settings;
begin
  lFile := GetTempDir(False) + 'testdr202.ini';
  SysUtils.DeleteFile(lFile);
  lA := LoadDr202Settings(lFile);
  Check((lA.DeviceId = 17) and (lA.DrumChannel = 10) and (lA.IntervalMs = 40), 'standaard');
  lA.InPort := 'Poort A';
  lA.DeviceId := 20;
  lA.BassChannel := 5;
  SaveDr202Settings(lFile, lA);
  lB := LoadDr202Settings(lFile);
  Check((lB.InPort = 'Poort A') and (lB.DeviceId = 20) and (lB.BassChannel = 5), 'bewaard');
  SysUtils.DeleteFile(lFile);
end;

procedure TestSession;
var
  lS: TFakeSession;
  lKit, lSys: TBytes;
  lRevision: Integer;
begin
  lS := TFakeSession.Create;
  try
    lKit := BuildDT1(Dr202Profile, $10, Dr202AreaAddress(daKits), [1, 2, 3]);
    lSys := BuildDT1(Dr202Profile, $10, Dr202AreaAddress(daSystem), [4]);

    lS.Request([daKits]);
    Check(Length(lS.Sent) = 0, 'zonder verbinding niets vragen');
    Check(not lS.StartSend, 'zonder verbinding niets sturen');

    lS.Online := True;
    lS.Poll(1000);
    lS.Request([daKits, daSystem]);
    Check((Length(lS.Sent) = 1) and (lS.Sent[0][5] = $11) and (lS.Sent[0][6] = $00),
      'eerst alleen de kits vragen');
    lS.Receive(lKit);
    lS.Poll(2000);
    Check(Length(lS.Sent) = 1, 'wacht tot het stil is');
    lS.Poll(3100);
    Check((Length(lS.Sent) = 2) and (lS.Sent[1][6] = $40), 'dan het systeem');
    lS.Receive(lSys);
    lS.Poll(6000);
    Check(not lS.Receiving and (lS.Dump.PacketCount = 2) and (Pos('complete', lS.Status) > 0),
      'dump compleet');

    // een dump die vanzelf binnenkomt mag de huidige niet vervangen
    lRevision := lS.Revision;
    lS.Receive(lKit);
    Check((lS.Dump.PacketCount = 2) and (lS.Revision > lRevision), 'ongevraagde dump: melding');

    lS.Sent := nil;
    lS.Settings.DeviceId := 19;
    lS.ApplySettings;
    lS.Settings.IntervalMs := 40;
    Check(lS.StartSend, 'terugsturen');
    lS.Poll(7000);
    lS.Poll(7010);
    Check((Length(lS.Sent) = 1) and lS.Sending, 'met tussenpozen');
    lS.Poll(7040);
    Check((Length(lS.Sent) = 2) and not lS.Sending, 'alles gestuurd');
    Check((lS.Sent[0][2] = $12) and (lS.Sent[1][2] = $12), 'met het ingestelde device-ID');

    lS.Poll(8000);
    lS.Request([daSequence]);
    lS.Poll(11000);
    Check(not lS.Receiving and (Pos('No answer', lS.Status) = 1), 'geen antwoord gemeld');

    lS.Dump.Clear;
    lS.Receive(lSys);
    Check(lS.Receiving and (lS.Dump.PacketCount = 1), 'lege dump vangt vanzelf op');
    lS.Cancel;
    Check(not lS.Receiving, 'stoppen');

    lS.Sent := nil;
    lS.Send(Dr202KitSelect(10, False, 1));
    Check(Length(lS.Sent) = 3, 'berichten doorsturen');
  finally
    lS.Free;
  end;
end;

{ Voorbeelddumps met herkenbare tekst, alleen voor de schermcontrole. }
procedure WriteSamples(const ADir: string);
var
  lDump: TRolandBulkDump;
  lData: array[0..63] of Byte;
  lI, lP: Integer;
  lName: string;
begin
  lDump := TRolandBulkDump.Create(Dr202Profile);
  try
    for lP := 0 to 11 do
    begin
      lName := Format('Test Kit %d', [lP]);
      for lI := 0 to 63 do
        if lI < Length(lName) then
          lData[lI] := Ord(lName[lI + 1])
        else
          lData[lI] := (lP * 7 + lI) mod 128;
      lDump.AddMessage(BuildDT1(Dr202Profile, $10, Dr202AreaAddress(daKits) + lP * 64, lData));
    end;
    lDump.SaveToFile(IncludeTrailingPathDelimiter(ADir) + 'voorbeeld-oud.syx');
    lDump.SetByteValue(20, 99);
    lDump.SetByteValue(70, 5);
    lDump.SaveToFile(IncludeTrailingPathDelimiter(ADir) + 'voorbeeld-nieuw.syx');
  finally
    lDump.Free;
  end;
end;

begin
  if ParamCount >= 1 then
    WriteSamples(ParamStr(1));
  TestSysEx;
  TestMidiMapping;
  TestSettings;
  TestSession;
  WriteLn(Passed, ' geslaagd, ', Failed, ' mislukt');
  if Failed > 0 then
    Halt(1);
end.
