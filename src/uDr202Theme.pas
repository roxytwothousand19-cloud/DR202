unit uDr202Theme;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ Het kleurenschema van de DR-202 (naar docs\dr_202_top_main.jpg): antraciet paneel, zwarte
  knoppen en pads, zalmoranje opschriften, de rode draaiknop, lichtblauwe knoppen en het
  grijsgroene display. }

interface

uses
  uTheme;

function Dr202ColorScheme: TColorScheme;

implementation

function Dr202ColorScheme: TColorScheme;
begin
  Result.Background := $FF232224;
  Result.Panel := $FF2F2E31;
  Result.PanelBorder := $FF4E4B50;
  Result.ButtonFill := $FF161517;
  Result.HoverFill := $FF403C42;
  Result.Accent := $FFF2936F;
  Result.Hot := $FFD9564A;
  Result.Indicator := $FFFF8A4C;
  Result.LightFill := $FFA9C8E8;
  Result.Ink := $FF111012;
  Result.KnobEdge := $FF45424A;
  Result.Text := $FFF2EFEC;
  Result.TextDim := $FFA9A2A0;
  Result.Lcd := $FF8E9B8A;
  Result.LcdText := $FF16201A;
end;

end.
