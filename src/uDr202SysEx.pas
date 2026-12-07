unit uDr202SysEx;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De SysEx van de Boss DR-202 (handleiding p. 85-87). Het apparaat kent alleen bulkgebieden: kits,
  systeeminstellingen en songs met patterns. Losse parameters kunnen niet, en de indeling binnen
  een gebied is niet beschreven. Geen MIDI-toegang en geen UI. }

interface

uses
{$IFDEF FPC}
  SysUtils, uRolandSysEx;
{$ELSE}
  System.SysUtils, uRolandSysEx;
{$ENDIF}

type
  TDr202Area = (daKits, daSystem, daSequence);

const
  { De instelling SYS EXCLUS op het apparaat; in het bericht staat de waarde min 1. }
  DR202_DEVICE_MIN = 17;
  DR202_DEVICE_MAX = 32;

{ Model-ID 00 13, adres en grootte van 4 bytes. }
function Dr202Profile: TRolandProfile;
{ Het device-ID in een bericht bij de instelling 17..32 van het apparaat. }
function Dr202DeviceByte(ASetting: Integer): Byte;
{ Beginadres en grootte van een gebied, zoals in een RQ1. Het apparaat negeert een vraag met een
  ander adres of een andere grootte. }
function Dr202AreaAddress(AArea: TDr202Area): Integer;
function Dr202AreaSize(AArea: TDr202Area): Integer;
function Dr202AreaName(AArea: TDr202Area): string;
{ True als AAddress in een van de gebieden valt; dan staat dat in AArea. }
function Dr202AreaOfAddress(AAddress: Integer; out AArea: TDr202Area): Boolean;
{ True als het antwoord op een Identity Request van een DR-202 komt. }
function Dr202IsIdentity(const AReply: TBytes): Boolean;

implementation

function Dr202Profile: TRolandProfile;
begin
  Result := RolandProfile([$00, $13], 4);
end;

function Dr202DeviceByte(ASetting: Integer): Byte;
begin
  if ASetting < DR202_DEVICE_MIN then
    ASetting := DR202_DEVICE_MIN
  else if ASetting > DR202_DEVICE_MAX then
    ASetting := DR202_DEVICE_MAX;
  Result := Byte(ASetting - 1);
end;

function Dr202AreaAddress(AArea: TDr202Area): Integer;
begin
  case AArea of
    daKits:   Result := RolandAddr([$00, $00, $00, $00]);
    daSystem: Result := RolandAddr([$40, $00, $00, $00]);
  else
    Result := RolandAddr([$50, $00, $00, $00]);
  end;
end;

function Dr202AreaSize(AArea: TDr202Area): Integer;
begin
  case AArea of
    daKits:   Result := RolandAddr([$30, $00, $00, $00]);
    daSystem: Result := RolandAddr([$10, $00, $00, $00]);
  else
    Result := RolandAddr([$20, $00, $00, $00]);
  end;
end;

function Dr202AreaName(AArea: TDr202Area): string;
begin
  case AArea of
    daKits:   Result := 'Kits';
    daSystem: Result := 'System (MIDI/Utility)';
  else
    Result := 'Songs and patterns';
  end;
end;

function Dr202AreaOfAddress(AAddress: Integer; out AArea: TDr202Area): Boolean;
var
  lArea: TDr202Area;
begin
  Result := False;
  AArea := daKits;
  for lArea := Low(TDr202Area) to High(TDr202Area) do
    if (AAddress >= Dr202AreaAddress(lArea)) and
       (AAddress - Dr202AreaAddress(lArea) < Dr202AreaSize(lArea)) then
    begin
      AArea := lArea;
      Exit(True);
    end;
end;

function Dr202IsIdentity(const AReply: TBytes): Boolean;
begin
  // F0 7E dev 06 02 41 <familie 01 13> ... F7; beide volgordes van de familie worden geaccepteerd
  Result := (Length(AReply) >= 9) and (AReply[0] = $F0) and (AReply[1] = $7E) and
    (AReply[3] = $06) and (AReply[4] = $02) and (AReply[5] = ROLAND_MANUFACTURER_ID) and
    (((AReply[6] = $01) and (AReply[7] = $13)) or ((AReply[6] = $13) and (AReply[7] = $01)));
end;

end.
