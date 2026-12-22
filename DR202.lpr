program DR202;

{$MODE Delphi}

uses
{$IFDEF UNIX}
  cthreads,
{$ENDIF}
  Interfaces, Forms, uDr202Main, uRolandWatch,
  uKnobModel, uRolandMidiView, RtMidi, uDraw, uGfxLcl, uStyleControl, uStyleHexView, uStyleKnob,
  uStyleLcd, uStyleList, uStylePad, uStylePage, uStylePlatform, uStyleStepper, uTheme, uToolButton,
  uMidiMessages, uRolandBulk, uRolandBulkTransfer, uRolandChannel, uRolandConnection, uRolandPaths,
  uRolandMidiCheck, uRolandSysEx, uSysExFile, uDr202Frame, uDr202Kits, uDr202Midi,
  uDr202PageBackup, uDr202PageData, uDr202PageMidi, uDr202Page, uDr202PagePlay, uDr202Session,
  uDr202Settings, uDr202SysEx, uDr202Theme;

{$R *.res}

begin
  RequireDerivedFormResource := False;
  Application.Initialize;
  Application.CreateForm(TDr202Form, Dr202Form);
  Application.Run;
end.
