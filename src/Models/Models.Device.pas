unit Models.Device;

interface

uses
  System.SysUtils;

type
  // Tipos de dispositivos que o sistema conhece.
  // Cada valor corresponde a um domínio comum do Home Assistant.
  TDeviceKind = (dkLight, dkSwitch, dkClimate, dkMediaPlayer, dkOther);

  // Estados normalizados para exibir na interface em português.
  TDeviceState = (dsOn, dsOff, dsUnavailable, dsUnknown);

  // Representa um dispositivo da casa, como uma luz, tomada, ar ou TV.
  // Esta classe isola os nomes técnicos do Home Assistant da interface visual.
  TDevice = class
  private
    // Identificador técnico no Home Assistant, por exemplo: light.sala_principal.
    FEntityId: string;

    // Nome amigável mostrado ao usuário.
    FName: string;

    // Categoria do dispositivo.
    FKind: TDeviceKind;

    // Estado atual normalizado.
    FState: TDeviceState;

    // Cômodo ou área onde o dispositivo está.
    FRoom: string;

    // Temperaturas usadas por dispositivos de ar-condicionado.
    FCurrentTemperature: Double;
    FTargetTemperature: Double;

    // Indicam se as temperaturas realmente vieram da API.
    FHasCurrentTemperature: Boolean;
    FHasTargetTemperature: Boolean;

    // Estado original vindo do Home Assistant, preservado para diagnóstico.
    FRawState: string;
  public
    constructor Create(const AEntityId, AName: string; AKind: TDeviceKind);

    function Domain: string;
    function DisplayState: string;
    function IconText: string;
    function IsControllable: Boolean;

    class function KindFromEntityId(const AEntityId: string): TDeviceKind; static;
    class function StateFromText(const AState: string): TDeviceState; static;
    class function KindToText(AKind: TDeviceKind): string; static;

    property EntityId: string read FEntityId write FEntityId;
    property Name: string read FName write FName;
    property Kind: TDeviceKind read FKind write FKind;
    property State: TDeviceState read FState write FState;
    property Room: string read FRoom write FRoom;
    property CurrentTemperature: Double read FCurrentTemperature write FCurrentTemperature;
    property TargetTemperature: Double read FTargetTemperature write FTargetTemperature;
    property HasCurrentTemperature: Boolean read FHasCurrentTemperature write FHasCurrentTemperature;
    property HasTargetTemperature: Boolean read FHasTargetTemperature write FHasTargetTemperature;
    property RawState: string read FRawState write FRawState;
  end;

implementation

constructor TDevice.Create(const AEntityId, AName: string; AKind: TDeviceKind);
begin
  inherited Create;
  FEntityId := AEntityId;
  FName := AName;
  FKind := AKind;
  FState := dsUnknown;
  FRoom := 'Casa';
end;

function TDevice.DisplayState: string;
begin
  // Converte o estado interno para uma palavra simples em português.
  case FState of
    dsOn:
      Result := 'Ligado';
    dsOff:
      Result := 'Desligado';
    dsUnavailable:
      Result := 'Indisponível';
  else
    Result := 'Desconhecido';
  end;
end;

function TDevice.Domain: string;
var
  LSeparatorPos: Integer;
begin
  // No Home Assistant, tudo antes do ponto é o domínio: light, switch, climate etc.
  LSeparatorPos := Pos('.', FEntityId);
  if LSeparatorPos > 0 then
    Result := Copy(FEntityId, 1, LSeparatorPos - 1)
  else
    Result := '';
end;

function TDevice.IconText: string;
begin
  // Texto curto usado na lista para o usuário identificar rapidamente o tipo.
  case FKind of
    dkLight:
      Result := 'Luz';
    dkSwitch:
      Result := 'Tomada';
    dkClimate:
      Result := 'Ar';
    dkMediaPlayer:
      Result := 'TV';
  else
    Result := 'Dispositivo';
  end;
end;

function TDevice.IsControllable: Boolean;
begin
  // Só mostramos na tela os tipos que esta versão sabe controlar.
  Result := FKind in [dkLight, dkSwitch, dkClimate, dkMediaPlayer];
end;

class function TDevice.KindFromEntityId(const AEntityId: string): TDeviceKind;
var
  LEntityId: string;
begin
  // O Home Assistant usa o prefixo da entity_id para indicar o tipo do dispositivo.
  LEntityId := LowerCase(AEntityId);

  if Pos('light.', LEntityId) = 1 then
    Exit(dkLight);

  if Pos('switch.', LEntityId) = 1 then
    Exit(dkSwitch);

  if Pos('climate.', LEntityId) = 1 then
    Exit(dkClimate);

  if Pos('media_player.', LEntityId) = 1 then
    Exit(dkMediaPlayer);

  Result := dkOther;
end;

class function TDevice.KindToText(AKind: TDeviceKind): string;
begin
  // Texto usado nos filtros da tela principal.
  case AKind of
    dkLight:
      Result := 'Luzes';
    dkSwitch:
      Result := 'Tomadas';
    dkClimate:
      Result := 'Ar-condicionado';
    dkMediaPlayer:
      Result := 'TV e mídia';
  else
    Result := 'Outros';
  end;
end;

class function TDevice.StateFromText(const AState: string): TDeviceState;
var
  LState: string;
begin
  // Normaliza os textos técnicos da API para o enum usado no restante do código.
  LState := LowerCase(Trim(AState));

  if LState = 'on' then
    Exit(dsOn);

  if LState = 'off' then
    Exit(dsOff);

  if (LState = 'unavailable') or (LState = 'unknown') then
    Exit(dsUnavailable);

  Result := dsUnknown;
end;

end.
