unit uDr202PagePlay;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De pagina PLAY: kit kiezen, klank en effecten regelen, transport en de pads. Dit gaat met
  gewone MIDI-berichten (geen SysEx). Het apparaat meldt zijn standen niet op verzoek, dus de
  knoppen beginnen in het midden en volgen wat de DR-202 zelf stuurt. }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils,
{$ELSE}
  System.Classes, System.SysUtils,
{$ENDIF}
  uStylePage, uStyleKnob, uStyleStepper, uStylePad, uToolButton, uMidiMessages, uDr202Midi,
  uDr202Kits, uDr202Session, uDr202Page;

type
  TDr202PlayPage = class(TDr202Page)
  private
    FBank, FKit, FSong, FInstrument: TStyleStepper;
    FModify: array[TDr202Modify] of TStyleKnob;
    // klankstanden per instrument: 0 = de baspart, 1..13 = de drumpads
    FValues: array[0..DR202_PAD_COUNT, TDr202Modify] of Integer;
    FReverb, FFlanger, FRollType, FRollSpeed: TStyleKnob;
    FVolDrum, FVolBass, FVolExt, FPan: TStyleKnob;
    FVelocity: TStyleKnob;
    FOctave: TStyleStepper;
    FPads: array[0..DR202_PAD_COUNT - 1] of TStylePad;
    FPlaying: array[0..DR202_PAD_COUNT - 1] of Integer;    // klinkende noot en kanaal
    FPlayingChannel: array[0..DR202_PAD_COUNT - 1] of Integer;
    FBassButton, FRollButton: TToolButton;
    procedure FillKits;
    procedure LabelPads;
    procedure BankChange(Sender: TObject);
    procedure KitChange(Sender: TObject);
    procedure SongChange(Sender: TObject);
    procedure InstrumentChange(Sender: TObject);
    procedure ModifyChange(Sender: TObject);
    procedure ControlChange(Sender: TObject);
    procedure StartClick(Sender: TObject);
    procedure ContinueClick(Sender: TObject);
    procedure StopClick(Sender: TObject);
    procedure QuietClick(Sender: TObject);
    procedure BassClick(Sender: TObject);
    procedure RollClick(Sender: TObject);
    procedure OctaveChange(Sender: TObject);
    procedure PadPress(Sender: TObject);
    procedure PadRelease(Sender: TObject);
    function PanChannel: Integer;
  public
    procedure Setup(ASession: TDr202Session); override;
    procedure DeviceMessage(const AMsg: TBytes); override;
  end;

implementation

const
  cModifyNames: array[TDr202Modify] of string = ('CUTOFF', 'RESONANCE', 'DECAY');
  cNoteNames: array[0..11] of string = ('C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A',
    'A#', 'B');

procedure TDr202PlayPage.Setup(ASession: TDr202Session);
var
  lWhat: TDr202Modify;
  lI: Integer;
begin
  inherited Setup(ASession);

  AddPanel(10, 10, 440, 130, 'KIT AND SONG');
  FBank := AddStepper(24, 36, 200, 24, 'BANK', 44, BankChange);
  FBank.Items.Add('PRESET');
  FBank.Items.Add('USER');
  FKit := AddStepper(24, 68, 412, 24, 'KIT', 44, KitChange);
  FillKits;
  FSong := AddStepper(24, 100, 200, 24, 'SONG', 44, SongChange);
  FSong.SetNumbers(1, 19);

  AddPanel(465, 10, 445, 130, 'TRANSPORT');
  AddButton(479, 40, 100, 34, 'START', StartClick);
  AddButton(585, 40, 100, 34, 'CONTINUE', ContinueClick);
  AddButton(691, 40, 100, 34, 'STOP', StopClick);
  AddButton(797, 40, 100, 34, 'QUIET', QuietClick);
  AddText(479, 86, 420, 16, 'Start/stop only works if SYNC MODE is not INT.', 8);
  AddText(479, 104, 420, 16, 'Song select only works in Song mode.', 8);

  AddPanel(10, 155, 360, 170, 'REALTIME MODIFY');
  FInstrument := AddStepper(24, 182, 332, 24, 'SOUND', 50, InstrumentChange);
  FInstrument.Items.Add('BASS');
  for lI := 0 to DR202_PAD_COUNT - 1 do
    FInstrument.Items.Add(Dr202PadName(lI));
  for lWhat := Low(TDr202Modify) to High(TDr202Modify) do
    FModify[lWhat] := AddKnob(40 + Ord(lWhat) * 104, 218, 92, 96, cModifyNames[lWhat], -50, 50, 0,
      ModifyChange);

  AddPanel(385, 155, 180, 170, 'EFFECTS');
  FReverb := AddKnob(395, 190, 76, 96, 'REV/DLY', 0, 127, 0, ControlChange);
  FFlanger := AddKnob(479, 190, 76, 96, 'FLANGER', 0, 127, 0, ControlChange);

  AddPanel(580, 155, 330, 170, 'VOLUME AND PAN');
  FVolDrum := AddKnob(590, 190, 74, 96, 'DRUM', 0, 127, 127, ControlChange);
  FVolBass := AddKnob(670, 190, 74, 96, 'BASS', 0, 127, 127, ControlChange);
  FVolExt := AddKnob(750, 190, 74, 96, 'EXT', 0, 127, 127, ControlChange);
  FPan := AddKnob(830, 190, 74, 96, 'PAN', 0, 127, 64, ControlChange);
  AddText(590, 298, 310, 16, 'PAN applies to the part of SOUND.', 8);

  AddPanel(10, 340, 180, 180, 'ROLL');
  FRollType := AddKnob(18, 380, 76, 96, 'TYPE', 0, DR202_ROLL_TYPE_MAX, 0, ControlChange);
  FRollSpeed := AddKnob(104, 380, 76, 96, 'SPEED', 0, 127, 64, ControlChange);

  AddPanel(205, 340, 705, 180, 'PADS');
  FBassButton := AddButton(219, 368, 80, 26, 'BASS', BassClick);
  FRollButton := AddButton(305, 368, 80, 26, 'ROLL', RollClick);
  FOctave := AddStepper(400, 369, 170, 24, 'OCTAVE', 56, OctaveChange);
  FOctave.SetNumbers(0, 7);
  FOctave.SetIndexSilent(2);
  FVelocity := AddKnob(820, 360, 76, 70, 'VELOCITY', 1, 127, 100, nil);
  // twee rijen zoals op het apparaat: 6 boven, 7 onder
  for lI := 0 to DR202_PAD_COUNT - 1 do
  begin
    if lI < 6 then
      FPads[lI] := AddPad(250 + lI * 92, 420, 84, 44)
    else
      FPads[lI] := AddPad(219 + (lI - 6) * 98, 470, 90, 44);
    FPads[lI].Number := lI;
    FPads[lI].OnPress := PadPress;
    FPads[lI].OnRelease := PadRelease;
  end;
  LabelPads;
end;

procedure TDr202PlayPage.FillKits;
var
  lI: Integer;
begin
  FKit.Items.BeginUpdate;
  try
    FKit.Items.Clear;
    if FBank.ItemIndex = 0 then
      for lI := 0 to DR202_PRESET_KITS - 1 do
        FKit.Items.Add(Format('P%.3d  %s', [lI, Dr202PresetKitName(lI)]))
    else
      for lI := 0 to DR202_USER_KITS - 1 do
        FKit.Items.Add(Format('U%.3d', [lI]));
  finally
    FKit.Items.EndUpdate;
  end;
end;

procedure TDr202PlayPage.LabelPads;
var
  lI, lNote: Integer;
begin
  for lI := 0 to DR202_PAD_COUNT - 1 do
    if FBassButton.Selected then
    begin
      lNote := 12 * (FOctave.ItemIndex + 1) + lI;
      FPads[lI].SetCaptions(cNoteNames[lI mod 12], IntToStr(lNote));
    end
    else if FRollButton.Selected then
      FPads[lI].SetCaptions(Dr202PadName(lI), 'roll')
    else
      FPads[lI].SetCaptions(Dr202PadName(lI), '');
end;

procedure TDr202PlayPage.BankChange(Sender: TObject);
begin
  FillKits;
  FKit.SetIndexSilent(0);
  KitChange(Sender);
end;

procedure TDr202PlayPage.KitChange(Sender: TObject);
begin
  Session.Send(Dr202KitSelect(Session.Settings.DrumChannel, FBank.ItemIndex = 1, FKit.ItemIndex));
end;

procedure TDr202PlayPage.SongChange(Sender: TObject);
begin
  Session.Send(MidiSongSelect(FSong.ItemIndex));
end;

procedure TDr202PlayPage.InstrumentChange(Sender: TObject);
var
  lWhat: TDr202Modify;
begin
  for lWhat := Low(TDr202Modify) to High(TDr202Modify) do
    FModify[lWhat].SetValueSilent(FValues[FInstrument.ItemIndex, lWhat]);
end;

procedure TDr202PlayPage.ModifyChange(Sender: TObject);
var
  lWhat: TDr202Modify;
  lKnob: TStyleKnob;
  lInstrument: Integer;
begin
  lKnob := TStyleKnob(Sender);
  lInstrument := FInstrument.ItemIndex;
  for lWhat := Low(TDr202Modify) to High(TDr202Modify) do
    if lKnob = FModify[lWhat] then
    begin
      FValues[lInstrument, lWhat] := lKnob.Value;
      if lInstrument = 0 then
        Session.Send(Dr202ToneModify(Session.Settings.BassChannel, lWhat, lKnob.Value))
      else
        Session.Send(Dr202DrumModify(Session.Settings.DrumChannel, Dr202PadNote(lInstrument - 1),
          lWhat, lKnob.Value));
    end;
end;

function TDr202PlayPage.PanChannel: Integer;
begin
  if FInstrument.ItemIndex = 0 then
    Result := Session.Settings.BassChannel
  else
    Result := Session.Settings.DrumChannel;
end;

procedure TDr202PlayPage.ControlChange(Sender: TObject);
var
  lChannel, lController: Integer;
begin
  lChannel := Session.Settings.DrumChannel;
  if Sender = FReverb then
    lController := DR202_CC_REVERB
  else if Sender = FFlanger then
    lController := DR202_CC_FLANGER
  else if Sender = FRollType then
    lController := DR202_CC_ROLL_TYPE
  else if Sender = FRollSpeed then
    lController := DR202_CC_ROLL_SPEED
  else if Sender = FPan then
  begin
    lController := DR202_CC_PAN;
    lChannel := PanChannel;
  end
  else
  begin
    lController := DR202_CC_VOLUME;
    if Sender = FVolBass then
      lChannel := Session.Settings.BassChannel
    else if Sender = FVolExt then
      lChannel := Session.Settings.ExtChannel;
  end;
  Session.Send(MidiControlChange(lChannel, lController, TStyleKnob(Sender).Value));
end;

procedure TDr202PlayPage.StartClick(Sender: TObject);
begin
  Session.Send(MidiStart);
end;

procedure TDr202PlayPage.ContinueClick(Sender: TObject);
begin
  Session.Send(MidiContinue);
end;

procedure TDr202PlayPage.StopClick(Sender: TObject);
begin
  Session.Send(MidiStop);
end;

procedure TDr202PlayPage.QuietClick(Sender: TObject);
begin
  Session.Send(MidiAllSoundOff(Session.Settings.DrumChannel));
  Session.Send(MidiAllSoundOff(Session.Settings.BassChannel));
  Session.Send(MidiAllSoundOff(Session.Settings.ExtChannel));
end;

procedure TDr202PlayPage.BassClick(Sender: TObject);
begin
  FBassButton.Selected := not FBassButton.Selected;
  LabelPads;
end;

procedure TDr202PlayPage.RollClick(Sender: TObject);
begin
  FRollButton.Selected := not FRollButton.Selected;
  LabelPads;
end;

procedure TDr202PlayPage.OctaveChange(Sender: TObject);
begin
  LabelPads;
end;

procedure TDr202PlayPage.PadPress(Sender: TObject);
var
  lPad: Integer;
begin
  lPad := TStylePad(Sender).Number;
  if FBassButton.Selected then
  begin
    FPlayingChannel[lPad] := Session.Settings.BassChannel;
    FPlaying[lPad] := 12 * (FOctave.ItemIndex + 1) + lPad;
  end
  else
  begin
    FPlayingChannel[lPad] := Session.Settings.DrumChannel;
    if FRollButton.Selected then
      FPlaying[lPad] := Dr202RollNote(lPad)
    else
      FPlaying[lPad] := Dr202PadNote(lPad);
  end;
  Session.Send(MidiNoteOn(FPlayingChannel[lPad], FPlaying[lPad], FVelocity.Value));
end;

procedure TDr202PlayPage.PadRelease(Sender: TObject);
var
  lPad: Integer;
begin
  // de noot van het indrukken, ook als BASS, ROLL of het kanaal intussen is veranderd
  lPad := TStylePad(Sender).Number;
  Session.Send(MidiNoteOff(FPlayingChannel[lPad], FPlaying[lPad]));
end;

procedure TDr202PlayPage.DeviceMessage(const AMsg: TBytes);
var
  lChannel, lMsb, lLsb, lData, lNote, lValue, lInstrument, lI: Integer;
  lWhat: TDr202Modify;
begin
  if Session.Nrpn.Feed(AMsg, lChannel, lMsb, lLsb, lData) then
  begin
    if not Dr202DecodeModify(lMsb, lLsb, lData, lNote, lWhat, lValue) then
      Exit;
    lInstrument := -1;
    if lNote < 0 then
    begin
      if lChannel = Session.Settings.BassChannel then
        lInstrument := 0;
    end
    else
      for lI := 0 to DR202_PAD_COUNT - 1 do
        if Dr202PadNote(lI) = lNote then
          lInstrument := lI + 1;
    if lInstrument < 0 then
      Exit;
    FValues[lInstrument, lWhat] := lValue;
    if lInstrument = FInstrument.ItemIndex then
      FModify[lWhat].SetValueSilent(lValue);
    Exit;
  end;
  if (Length(AMsg) <> 3) or ((AMsg[0] and $F0) <> $B0) then
    Exit;
  lChannel := (AMsg[0] and $0F) + 1;
  case AMsg[1] of
    DR202_CC_REVERB: FReverb.SetValueSilent(AMsg[2]);
    DR202_CC_FLANGER: FFlanger.SetValueSilent(AMsg[2]);
    DR202_CC_ROLL_TYPE: FRollType.SetValueSilent(AMsg[2]);
    DR202_CC_ROLL_SPEED: FRollSpeed.SetValueSilent(AMsg[2]);
    DR202_CC_VOLUME:
      if lChannel = Session.Settings.DrumChannel then
        FVolDrum.SetValueSilent(AMsg[2])
      else if lChannel = Session.Settings.BassChannel then
        FVolBass.SetValueSilent(AMsg[2])
      else if lChannel = Session.Settings.ExtChannel then
        FVolExt.SetValueSilent(AMsg[2]);
  end;
end;

end.
