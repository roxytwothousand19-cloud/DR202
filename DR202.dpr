program DR202;

{ De Delphi FMX-versie van de editor. Zelfde bronnen als de Lazarus-versie (DR202.lpr); de
  verschillen zitten achter compiler-directives. }

uses
  System.StartUpCopy,
  FMX.Forms,
  RtMidi in '..\RolandShared\rtmidi\rtmidi-dll\RtMidi.pas',
  uRolandSysEx in '..\RolandShared\uRolandSysEx.pas',
  uRolandChannel in '..\RolandShared\uRolandChannel.pas',
  uRolandConnection in '..\RolandShared\uRolandConnection.pas',
  uRolandPaths in '..\RolandShared\uRolandPaths.pas',
  uRolandWatch in '..\RolandShared\uRolandWatch.pas',
  uRolandMidiCheck in '..\RolandShared\uRolandMidiCheck.pas',
  uRolandBulk in '..\RolandShared\uRolandBulk.pas',
  uRolandBulkTransfer in '..\RolandShared\uRolandBulkTransfer.pas',
  uRolandMidiSetup in '..\RolandShared\uRolandMidiSetup.pas',
  uMidiMessages in '..\RolandShared\uMidiMessages.pas',
  uSysExFile in '..\RolandShared\uSysExFile.pas',
  uRolandMidiView in '..\RolandShared\controls\uRolandMidiView.pas',
  uKnobModel in '..\RolandShared\controls\uKnobModel.pas',
  uGfxFmx in '..\RolandShared\style\uGfxFmx.pas',
  uTheme in '..\RolandShared\style\uTheme.pas',
  uDraw in '..\RolandShared\style\uDraw.pas',
  uToolButton in '..\RolandShared\style\uToolButton.pas',
  uStylePlatform in '..\RolandShared\style\uStylePlatform.pas',
  uStyleControl in '..\RolandShared\style\uStyleControl.pas',
  uStyleKnob in '..\RolandShared\style\uStyleKnob.pas',
  uStyleStepper in '..\RolandShared\style\uStyleStepper.pas',
  uStylePad in '..\RolandShared\style\uStylePad.pas',
  uStyleList in '..\RolandShared\style\uStyleList.pas',
  uStyleHexView in '..\RolandShared\style\uStyleHexView.pas',
  uStyleLcd in '..\RolandShared\style\uStyleLcd.pas',
  uStylePage in '..\RolandShared\style\uStylePage.pas',
  uDr202SysEx in 'src\uDr202SysEx.pas',
  uDr202Midi in 'src\uDr202Midi.pas',
  uDr202Kits in 'src\uDr202Kits.pas',
  uDr202Settings in 'src\uDr202Settings.pas',
  uDr202Session in 'src\uDr202Session.pas',
  uDr202Theme in 'src\uDr202Theme.pas',
  uDr202Page in 'src\uDr202Page.pas',
  uDr202PageBackup in 'src\uDr202PageBackup.pas',
  uDr202PageData in 'src\uDr202PageData.pas',
  uDr202PagePlay in 'src\uDr202PagePlay.pas',
  uDr202PageMidi in 'src\uDr202PageMidi.pas',
  uDr202Frame in 'src\uDr202Frame.pas',
  uDr202Main in 'src\uDr202Main.pas';

begin
  Application.Initialize;
  Application.CreateForm(TDr202Form, Dr202Form);
  Application.Run;
end.
