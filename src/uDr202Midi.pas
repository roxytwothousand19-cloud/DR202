unit uDr202Midi;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ Wat de DR-202 met gewone MIDI-berichten doet (handleiding p. 80-85): kits kiezen, pads, klank
  aanpassen met NRPN en de controllers. Geen MIDI-toegang en geen UI. }

interface

uses
{$IFDEF FPC}
  SysUtils, uMidiMessages;
{$ELSE}
  System.SysUtils, uMidiMessages;
{$ENDIF}

const
  { Controllers }
  DR202_CC_VOLUME = 7;
  DR202_CC_PAN = 10;
  DR202_CC_ROLL_TYPE = 18;
  DR202_CC_ROLL_SPEED = 19;
  DR202_CC_REVERB = 91;          // reverbniveau of delay-feedback, op het drumkanaal
  DR202_CC_FLANGER = 93;         // flangerniveau, op het drumkanaal

  DR202_ROLL_TYPE_MAX = 67;
  DR202_PRESET_KITS = 128;
  DR202_USER_KITS = 64;
  DR202_PAD_COUNT = 13;

type
  TDr202Modify = (dmCutoff, dmResonance, dmDecay);

{ Naam en nootnummer van drumpad APad (0..12). De rollnoten spelen dezelfde klank als roll. }
function Dr202PadName(APad: Integer): string;
function Dr202PadNote(APad: Integer): Integer;
function Dr202RollNote(APad: Integer): Integer;

{ Bank Select en Program Change voor kit ANumber (preset 0..127, user 0..63). }
function Dr202KitSelect(ADrumChannel: Integer; AUser: Boolean; ANumber: Integer): TMidiMessages;
{ Klank van de hele part (bijvoorbeeld de bas) aanpassen, AValue -50..+50. }
function Dr202ToneModify(AChannel: Integer; AWhat: TDr202Modify; AValue: Integer): TMidiMessages;
{ Klank van een druminstrument (nootnummer) aanpassen, AValue -50..+50. }
function Dr202DrumModify(ADrumChannel, ANote: Integer; AWhat: TDr202Modify;
  AValue: Integer): TMidiMessages;
{ Leest een NRPN terug. ANote is -1 voor de hele part. False als het geen klankaanpassing is. }
function Dr202DecodeModify(ANrpnMsb, ANrpnLsb, AData: Integer; out ANote: Integer;
  out AWhat: TDr202Modify; out AValue: Integer): Boolean;

implementation

const
  cPadNames: array[0..DR202_PAD_COUNT - 1] of string = ('KICK 1', 'KICK 2', 'SNARE 1', 'SNARE 2',
    'CLOSED HH', 'OPEN HH', 'HIT 1', 'RIDE', 'HIT 2', 'CRASH', 'HIT 3', 'PERC 1', 'PERC 2');
  cPadNotes: array[0..DR202_PAD_COUNT - 1] of Integer = (36, 35, 38, 40, 42, 46, 50, 51, 47, 49,
    43, 60, 61);
  cRollBase = 100;
  cToneLsb: array[TDr202Modify] of Integer = ($20, $21, $64);   // met MSB 01
  cDrumMsb: array[TDr202Modify] of Integer = ($15, $16, $17);   // met LSB = nootnummer
  cCentre = 64;
  cRange = 50;

function Dr202PadName(APad: Integer): string;
begin
  Result := cPadNames[APad];
end;

function Dr202PadNote(APad: Integer): Integer;
begin
  Result := cPadNotes[APad];
end;

function Dr202RollNote(APad: Integer): Integer;
begin
  Result := cRollBase + APad;
end;

function Data(AValue: Integer): Integer;
begin
  if AValue < -cRange then
    AValue := -cRange
  else if AValue > cRange then
    AValue := cRange;
  Result := cCentre + AValue;
end;

function Dr202KitSelect(ADrumChannel: Integer; AUser: Boolean; ANumber: Integer): TMidiMessages;
var
  lMax, lBank: Integer;
begin
  if AUser then
  begin
    lBank := 85;
    lMax := DR202_USER_KITS - 1;
  end
  else
  begin
    lBank := 81;
    lMax := DR202_PRESET_KITS - 1;
  end;
  if ANumber < 0 then
    ANumber := 0
  else if ANumber > lMax then
    ANumber := lMax;
  Result := MidiBankProgram(ADrumChannel, lBank, 0, ANumber);
end;

function Dr202ToneModify(AChannel: Integer; AWhat: TDr202Modify; AValue: Integer): TMidiMessages;
begin
  Result := MidiNrpn(AChannel, $01, cToneLsb[AWhat], Data(AValue));
end;

function Dr202DrumModify(ADrumChannel, ANote: Integer; AWhat: TDr202Modify;
  AValue: Integer): TMidiMessages;
begin
  Result := MidiNrpn(ADrumChannel, cDrumMsb[AWhat], ANote, Data(AValue));
end;

function Dr202DecodeModify(ANrpnMsb, ANrpnLsb, AData: Integer; out ANote: Integer;
  out AWhat: TDr202Modify; out AValue: Integer): Boolean;
var
  lWhat: TDr202Modify;
begin
  Result := False;
  ANote := -1;
  AWhat := dmCutoff;
  AValue := AData - cCentre;
  for lWhat := Low(TDr202Modify) to High(TDr202Modify) do
    if (ANrpnMsb = $01) and (ANrpnLsb = cToneLsb[lWhat]) then
    begin
      AWhat := lWhat;
      Exit(True);
    end
    else if ANrpnMsb = cDrumMsb[lWhat] then
    begin
      AWhat := lWhat;
      ANote := ANrpnLsb;
      Exit(True);
    end;
end;

end.
