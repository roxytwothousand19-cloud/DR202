unit uDr202Page;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De basis van de pagina's van de DR-202 editor. }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils,
{$ELSE}
  System.Classes, System.SysUtils,
{$ENDIF}
  uStylePage, uDr202Session;

const
  DR202_PAGE_WIDTH = 920;
  DR202_PAGE_HEIGHT = 530;

type
  TDr202Page = class(TStylePage)
  private
    FSession: TDr202Session;
  public
    { Zet de besturingen neer; ASession blijft van de aanroeper. }
    procedure Setup(ASession: TDr202Session); virtual;
    { De dump of de status is veranderd. }
    procedure SessionChanged; virtual;
    { Er is een kanaalbericht van het apparaat binnengekomen. }
    procedure DeviceMessage(const AMsg: TBytes); virtual;
    property Session: TDr202Session read FSession;
  end;

implementation

procedure TDr202Page.Setup(ASession: TDr202Session);
begin
  FSession := ASession;
end;

procedure TDr202Page.SessionChanged;
begin
end;

procedure TDr202Page.DeviceMessage(const AMsg: TBytes);
begin
end;

end.
