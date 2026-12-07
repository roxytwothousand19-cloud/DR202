program DR202;

{$MODE Delphi}

uses
{$IFDEF UNIX}
  cthreads,
{$ENDIF}
  Interfaces, Forms, uDr202Main;

{$R *.res}

begin
  RequireDerivedFormResource := False;
  Application.Initialize;
  Application.CreateForm(TDr202Form, Dr202Form);
  Application.Run;
end.
