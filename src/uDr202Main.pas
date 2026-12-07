unit uDr202Main;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ Het venster van de editor (Lazarus en FMX), in code gemaakt: sessie, instellingen, de timer en
  het frame.

  Voor controle van het uiterlijk (alleen Lazarus):  DR202 -snap <map\voorvoegsel> [dump.syx
  [vergelijk.syx]]  schrijft elke pagina als PNG en stopt. }

interface

uses
{$IFDEF FPC}
  Classes, SysUtils, Forms, Controls, Graphics, ExtCtrls, uGfxLcl,
{$ELSE}
  System.Classes, System.SysUtils, System.UITypes, FMX.Types, FMX.Forms, FMX.Graphics,
{$ENDIF}
  uTheme, uStylePlatform, uDr202Theme, uDr202Settings, uDr202Session, uDr202Frame;

type
  TDr202Form = class(TForm)
  private
    FSession: TDr202Session;
    FFrame: TDr202Frame;
    FTimer: TTimer;
    FSettingsFile: string;
    FSnapPrefix: string;
    FSnapPage: Integer;
    procedure TimerTick(Sender: TObject);
{$IFDEF FPC}
    procedure SnapStep;
{$ENDIF}
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  Dr202Form: TDr202Form;

implementation

constructor TDr202Form.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  ApplyColorScheme(Dr202ColorScheme);          // voordat er iets gemaakt wordt
  Caption := 'DR-202 editor';
{$IFDEF FPC}
  Color := ToColor(clBackground);
  BorderStyle := bsSingle;
  BorderIcons := [biSystemMenu, biMinimize];
  ClientWidth := Px(DR202_WIDTH);
  ClientHeight := Px(DR202_HEIGHT);
  Position := poScreenCenter;
{$ELSE}
  Fill.Kind := TBrushKind.Solid;
  Fill.Color := clBackground;
  BorderStyle := TFmxFormBorderStyle.Single;
  ClientWidth := DR202_WIDTH;
  ClientHeight := DR202_HEIGHT;
  Position := TFormPosition.ScreenCenter;
{$ENDIF}

  FSettingsFile := ChangeFileExt(ParamStr(0), '.ini');
  FSession := TDr202Session.Create;
  FSession.Settings := LoadDr202Settings(FSettingsFile);
  FFrame := TDr202Frame.Create(Self);
  FFrame.Parent := Self;
  PlaceControl(FFrame, 0, 0, DR202_WIDTH, DR202_HEIGHT);
  FFrame.Setup(FSession);

  if (ParamCount >= 2) and (ParamStr(1) = '-snap') then
  begin
    FSnapPrefix := ParamStr(2);
    if ParamCount >= 3 then
      FSession.LoadDump(ParamStr(3));
    if ParamCount >= 4 then
      FFrame.DataPage.CompareWith(ParamStr(4));
    FFrame.ShowPage(0);
  end
  else if (FSession.Settings.InPort <> '') and (FSession.Settings.OutPort <> '') then
    FSession.Connect;

  FTimer := TTimer.Create(Self);
  if FSnapPrefix <> '' then
    FTimer.Interval := 400
  else
    FTimer.Interval := 10;
  FTimer.OnTimer := TimerTick;
  FTimer.Enabled := True;
end;

destructor TDr202Form.Destroy;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  if (FSession <> nil) and (FSnapPrefix = '') then
  try
    SaveDr202Settings(FSettingsFile, FSession.Settings);
  except
    // een map zonder schrijfrecht mag het afsluiten niet verstoren
  end;
  FreeAndNil(FFrame);
  FreeAndNil(FSession);
  inherited Destroy;
end;

procedure TDr202Form.TimerTick(Sender: TObject);
begin
{$IFDEF FPC}
  if FSnapPrefix <> '' then
  begin
    SnapStep;
    Exit;
  end;
{$ENDIF}
  FFrame.Tick;
end;

{$IFDEF FPC}
procedure TDr202Form.SnapStep;
var
  lImage: TBitmap;
  lPng: TPortableNetworkGraphic;
begin
  FFrame.Tick;
  Update;
  lImage := GetFormImage;
  lPng := TPortableNetworkGraphic.Create;
  try
    lPng.Assign(lImage);
    lPng.SaveToFile(Format('%s%d.png', [FSnapPrefix, FSnapPage]));
  finally
    lPng.Free;
    lImage.Free;
  end;
  Inc(FSnapPage);
  if FSnapPage < DR202_PAGE_COUNT then
    FFrame.ShowPage(FSnapPage)
  else
    Close;
end;
{$ENDIF}

end.
