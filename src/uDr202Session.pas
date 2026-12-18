unit uDr202Session;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

{ De verbinding met de DR-202 en alles wat ermee gebeurt: de dump ontvangen, opvragen, bewaren en
  terugsturen, en gewone MIDI-berichten. Geen UI en geen eigen klok: Poll krijgt de tijd (ms) van
  de aanroeper. }

interface

uses
{$IFDEF FPC}
  SysUtils, Classes,
{$ELSE}
  System.SysUtils, System.Classes,
{$ENDIF}
  uRolandSysEx, uRolandChannel, uRolandBulk, uRolandBulkTransfer, uMidiMessages,
  uDr202SysEx, uDr202Settings, uRolandWatch;

type
  TDr202Session = class
  private
    FChannel: TRolandChannel;
    FWatch: TRolandWatch;
    FDump: TRolandBulkDump;
    FReceiver: TRolandBulkReceiver;
    FSender: TRolandBulkSender;
    FRequests: array of TDr202Area;
    FStatus: string;
    FLog: TStringList;
    FRevision: Integer;
    FLogRevision: Integer;
    FNow: Int64;
    FNrpn: TMidiNrpnDecoder;
    FOnDeviceMessage: TRolandMidiEvent;
    procedure ChannelMidi(Sender: TObject; AOutgoing: Boolean; const ABytes: TBytes);
    procedure NextRequest;
    procedure SetStatus(const AValue: string);
    function WatchOpen(Sender: TObject; const AInName, AOutName: string): Boolean;
  protected
    { Stuurt een bericht meteen naar het apparaat. Virtueel, zodat een test kan meelezen. }
    procedure Transmit(const AMsg: TBytes); virtual;
    function IsConnected: Boolean; virtual;
  public
    Settings: TDr202Settings;
    constructor Create;
    destructor Destroy; override;
    { Opent de poorten uit Settings. False als dat niet lukt; Status zegt waarom. }
    function Connect: Boolean;
    procedure Disconnect;
    { Verbindt bij het opstarten: de poorten uit Settings, of anders de eerste poort met 'DR-202' in
      de naam. Daarna kiest Watch (het MIDI-paneel) de poort; die komt dan ook in Settings. }
    procedure Start(ANowMs: Int64);
    function Connected: Boolean;
    { Neemt het device-ID uit Settings over in het kanaal. }
    procedure ApplySettings;
    procedure Poll(ANowMs: Int64);
    { Verwerkt een binnengekomen bericht (ook door tests te gebruiken). }
    procedure Receive(const AMsg: TBytes);

    { Wist de dump en wacht tot de DR-202 er een stuurt (BULK DUMP op het apparaat). }
    procedure Listen;
    { Wist de dump en vraagt de gebieden een voor een op met RQ1. }
    procedure Request(const AAreas: array of TDr202Area);
    { Stuurt de hele dump naar het apparaat. False als er niets te sturen is of geen verbinding. }
    function StartSend: Boolean;
    { Stopt ontvangen, opvragen en terugsturen. }
    procedure Cancel;
    function Receiving: Boolean;
    function Sending: Boolean;
    function SentPackets: Integer;
    { Laadt een .syx in de dump. False als er niets bruikbaars in staat. }
    function LoadDump(const AFileName: string): Boolean;
    procedure SaveDump(const AFileName: string);
    { Meldt dat de dump van buiten gewijzigd is (een byte aangepast). }
    procedure DumpEdited;

    { Gewone MIDI-berichten (noten, controllers, NRPN). }
    procedure Send(const AMsg: TBytes); overload;
    procedure Send(const AMessages: TMidiMessages); overload;
    procedure RequestIdentity;
    { True als de DR-202 op de Identity Request heeft geantwoord. }
    function IdentityOk: Boolean;
    procedure AddLog(const ALine: string);

    property Dump: TRolandBulkDump read FDump;
    property Channel: TRolandChannel read FChannel;
    { De bewaking van de verbinding voor het MIDI-paneel (poort, TX, RX, antwoord). }
    property Watch: TRolandWatch read FWatch;
    property Status: string read FStatus;
    property Log: TStringList read FLog;
    { Telt op als de dump of de status verandert; de UI vergelijkt en tekent dan opnieuw. }
    property Revision: Integer read FRevision;
    property LogRevision: Integer read FLogRevision;
    property Nrpn: TMidiNrpnDecoder read FNrpn;
    { Elk ontvangen kanaalbericht van het apparaat. }
    property OnDeviceMessage: TRolandMidiEvent read FOnDeviceMessage write FOnDeviceMessage;
  end;

implementation

const
  cRequestTimeoutMs = 3000;
  cMaxLog = 500;

constructor TDr202Session.Create;
begin
  inherited Create;
  Settings := Dr202DefaultSettings;
  FChannel := TRolandChannel.Create(Dr202Profile, Dr202DeviceByte(Settings.DeviceId), 40, 'DR202');
  FChannel.OnMidi := ChannelMidi;
  FWatch := TRolandWatch.Create(FChannel);
  FWatch.OnOpen := WatchOpen;
  FDump := TRolandBulkDump.Create(Dr202Profile);
  FReceiver := TRolandBulkReceiver.Create(FDump);
  FSender := TRolandBulkSender.Create;
  FLog := TStringList.Create;
  FNrpn := TMidiNrpnDecoder.Create;
  FStatus := 'Not connected';
end;

destructor TDr202Session.Destroy;
begin
  FChannel.OnMidi := nil;
  FWatch.Free;
  FChannel.Free;
  FNrpn.Free;
  FLog.Free;
  FSender.Free;
  FReceiver.Free;
  FDump.Free;
  inherited Destroy;
end;

procedure TDr202Session.SetStatus(const AValue: string);
begin
  FStatus := AValue;
  Inc(FRevision);
end;

procedure TDr202Session.ApplySettings;
begin
  FChannel.DeviceId := Dr202DeviceByte(Settings.DeviceId);
end;

function TDr202Session.WatchOpen(Sender: TObject; const AInName, AOutName: string): Boolean;
begin
  Settings.InPort := AInName;
  Settings.OutPort := AOutName;
  Result := Connect;
end;

procedure TDr202Session.Start(ANowMs: Int64);
begin
  FWatch.SetPorts(Settings.InPort, Settings.OutPort);
  if FWatch.PreferPort('DR-202') then
    FWatch.Connect(ANowMs);
end;

function TDr202Session.Connect: Boolean;
begin
  Cancel;
  ApplySettings;
  FChannel.ResetAnswer;
  Result := (Settings.InPort <> '') and (Settings.OutPort <> '') and
    FChannel.Open(Settings.InPort, Settings.OutPort);
  if Result then
  begin
    SetStatus('Connected');
    RequestIdentity;
  end
  else if FChannel.LastError <> '' then
    SetStatus(FChannel.LastError)
  else
    SetStatus('Choose a MIDI input and output first');
end;

procedure TDr202Session.Disconnect;
begin
  Cancel;
  FChannel.Close;
  FChannel.ResetAnswer;
  SetStatus('Not connected');
end;

function TDr202Session.Connected: Boolean;
begin
  Result := IsConnected;
end;

function TDr202Session.IsConnected: Boolean;
begin
  Result := FChannel.Connected;
end;

procedure TDr202Session.AddLog(const ALine: string);
begin
  FLog.Add(ALine);
  while FLog.Count > cMaxLog do
    FLog.Delete(0);
  Inc(FLogRevision);
end;

function HexText(const ABytes: TBytes): string;
const
  cShow = 24;
var
  lI: Integer;
begin
  Result := '';
  for lI := 0 to Length(ABytes) - 1 do
  begin
    if lI = cShow then
    begin
      Result := Result + Format('... (%d bytes)', [Length(ABytes)]);
      Break;
    end;
    Result := Result + IntToHex(ABytes[lI], 2) + ' ';
  end;
end;

procedure TDr202Session.ChannelMidi(Sender: TObject; AOutgoing: Boolean; const ABytes: TBytes);
begin
  if AOutgoing then
    AddLog('TX ' + HexText(ABytes))
  else
    Receive(ABytes);
end;

function IsDumpMessage(const AMsg: TBytes): Boolean;
var
  lDevice: Byte;
  lAddress: Integer;
  lData: TBytes;
begin
  Result := ParseDT1(Dr202Profile, AMsg, lDevice, lAddress, lData);
end;

procedure TDr202Session.Receive(const AMsg: TBytes);
begin
  if (Length(AMsg) = 0) or (AMsg[0] = $F8) or (AMsg[0] = $FE) then
    Exit;                                      // klok en active sensing niet in het logboek
  AddLog('RX ' + HexText(AMsg));
  if AMsg[0] = $F0 then
  begin
    // een dump die op het apparaat is gestart zonder LISTEN: alleen vanzelf opvangen als er
    // niets verloren kan gaan
    if (not Receiving) and (not Sending) and IsDumpMessage(AMsg) then
    begin
      if FDump.PacketCount = 0 then
        FReceiver.Start(FNow)
      else
        SetStatus('A dump is coming in. Click LISTEN (replaces the current one) and send again');
    end;
    if FReceiver.Feed(AMsg, FNow) then
      SetStatus(Format('Received: %d messages, %d bytes', [FDump.PacketCount, FDump.ByteCount]));
  end
  else if Assigned(FOnDeviceMessage) then
    FOnDeviceMessage(Self, False, AMsg);
end;

procedure TDr202Session.Listen;
begin
  Cancel;
  FDump.Clear;
  FReceiver.Start(FNow);
  SetStatus('Waiting for a dump: MIDI > BULK DUMP > TAP/ENTER on the DR-202');
end;

procedure TDr202Session.Request(const AAreas: array of TDr202Area);
var
  lI: Integer;
begin
  Cancel;
  if not Connected then
  begin
    SetStatus('Not connected');
    Exit;
  end;
  FDump.Clear;
  SetLength(FRequests, Length(AAreas));
  for lI := 0 to High(AAreas) do
    FRequests[lI] := AAreas[lI];
  NextRequest;
end;

procedure TDr202Session.NextRequest;
var
  lArea: TDr202Area;
  lI: Integer;
begin
  if Length(FRequests) = 0 then
    Exit;
  lArea := FRequests[0];
  for lI := 1 to High(FRequests) do
    FRequests[lI - 1] := FRequests[lI];
  SetLength(FRequests, Length(FRequests) - 1);
  FReceiver.Start(FNow, cRequestTimeoutMs);
  SetStatus('Requested: ' + Dr202AreaName(lArea));
  Transmit(BuildRQ1(FChannel.Profile, FChannel.DeviceId, Dr202AreaAddress(lArea),
    Dr202AreaSize(lArea)));
end;

function TDr202Session.StartSend: Boolean;
begin
  Cancel;
  Result := Connected and (FDump.PacketCount > 0);
  if not Result then
  begin
    if not Connected then
      SetStatus('Not connected')
    else
      SetStatus('There is no dump to send');
    Exit;
  end;
  FSender.Start(FDump, FChannel.DeviceId, Settings.IntervalMs);
  SetStatus('Sending started');
end;

procedure TDr202Session.Cancel;
begin
  if Sending then
    SetStatus(Format('Stopped after %d of %d messages', [FSender.Sent, FDump.PacketCount]))
  else if Receiving then
    SetStatus('Receiving stopped');
  FRequests := nil;
  FReceiver.Stop;
  FSender.Cancel;
end;

function TDr202Session.Receiving: Boolean;
begin
  Result := FReceiver.Busy;
end;

function TDr202Session.Sending: Boolean;
begin
  Result := FSender.Active;
end;

function TDr202Session.SentPackets: Integer;
begin
  Result := FSender.Sent;
end;

procedure TDr202Session.Poll(ANowMs: Int64);
var
  lMsg: TBytes;
begin
  FNow := ANowMs;
  FChannel.Poll(ANowMs);
  if FReceiver.Poll(ANowMs) then
  begin
    if FReceiver.State = rrNoAnswer then
    begin
      FRequests := nil;
      SetStatus('No answer. Start the dump on the DR-202: MIDI > BULK DUMP (LISTEN first)');
    end
    else if Length(FRequests) > 0 then
      NextRequest
    else
      SetStatus(Format('Dump complete: %d messages, %d bytes', [FDump.PacketCount,
        FDump.ByteCount]));
  end;
  if FSender.Next(ANowMs, lMsg) then
  begin
    Transmit(lMsg);
    if FSender.Active then
      SetStatus(Format('Sending: %d of %d', [FSender.Sent, FDump.PacketCount]))
    else
      SetStatus(Format('Sent: %d messages', [FSender.Sent]));
  end;
end;

procedure TDr202Session.Transmit(const AMsg: TBytes);
begin
  FChannel.SendNow(AMsg);
end;

function TDr202Session.LoadDump(const AFileName: string): Boolean;
var
  lIgnored: Integer;
begin
  Cancel;
  FDump.LoadFromFile(AFileName, lIgnored);
  Result := FDump.PacketCount > 0;
  if lIgnored > 0 then
    SetStatus(Format('Loaded: %d messages, %d skipped (not from a DR-202 or damaged)',
      [FDump.PacketCount, lIgnored]))
  else
    SetStatus(Format('Loaded: %d messages, %d bytes', [FDump.PacketCount, FDump.ByteCount]));
end;

procedure TDr202Session.SaveDump(const AFileName: string);
begin
  FDump.SaveToFile(AFileName);
  SetStatus('Saved: ' + ExtractFileName(AFileName));
end;

procedure TDr202Session.DumpEdited;
begin
  Inc(FRevision);
end;

procedure TDr202Session.Send(const AMsg: TBytes);
begin
  Transmit(AMsg);
end;

procedure TDr202Session.Send(const AMessages: TMidiMessages);
var
  lI: Integer;
begin
  for lI := 0 to Length(AMessages) - 1 do
    Transmit(AMessages[lI]);
end;

procedure TDr202Session.RequestIdentity;
begin
  FChannel.ResetAnswer;
  FChannel.RequestIdentity;
end;

function TDr202Session.IdentityOk: Boolean;
begin
  Result := Dr202IsIdentity(FChannel.IdentityReply);
end;

end.
