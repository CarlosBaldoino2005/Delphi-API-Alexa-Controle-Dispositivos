unit Services.MockHomeAssistant;

interface

uses
  System.Generics.Collections,
  Services.HomeAssistant,
  Models.Device;

type
  // Serviço falso usado para testar a interface sem Home Assistant real.
  // Ele implementa a mesma interface do serviço HTTP.
  TMockHomeAssistantService = class(TInterfacedObject, IHomeAssistantService)
  private
    // Guarda o estado atual de cada dispositivo falso.
    FStates: TDictionary<string, TDeviceState>;

    function NewDevice(
      const AEntityId,
      AName,
      ARoom: string;
      AKind: TDeviceKind;
      AState: TDeviceState
    ): TDevice;
  public
    constructor Create;
    destructor Destroy; override;

    function TestConnection: Boolean;
    function GetDevices: TObjectList<TDevice>;
    procedure TurnOn(const AEntityId: string);
    procedure TurnOff(const AEntityId: string);
    procedure SetClimateTemperature(const AEntityId: string; ATemperature: Double);
  end;

implementation

uses
  System.SysUtils;

constructor TMockHomeAssistantService.Create;
begin
  inherited Create;

  // Cria alguns dispositivos de exemplo para aparecerem no dashboard.
  FStates := TDictionary<string, TDeviceState>.Create;
  FStates.AddOrSetValue('light.sala_principal', dsOn);
  FStates.AddOrSetValue('switch.tomada_escritorio', dsOff);
  FStates.AddOrSetValue('climate.ar_quarto', dsOff);
  FStates.AddOrSetValue('media_player.tv_sala', dsOff);
end;

destructor TMockHomeAssistantService.Destroy;
begin
  // Libera o dicionário de estados.
  FStates.Free;
  inherited;
end;

function TMockHomeAssistantService.NewDevice(
  const AEntityId,
  AName,
  ARoom: string;
  AKind: TDeviceKind;
  AState: TDeviceState
): TDevice;
begin
  // Monta um TDevice completo a partir dos dados de demonstração.
  Result := TDevice.Create(AEntityId, AName, AKind);
  Result.Room := ARoom;
  Result.State := AState;
  Result.RawState := LowerCase(Result.DisplayState);

  // Ar-condicionado recebe temperaturas para a tela mostrar detalhes.
  if AKind = dkClimate then
  begin
    Result.CurrentTemperature := 24;
    Result.TargetTemperature := 22;
    Result.HasCurrentTemperature := True;
    Result.HasTargetTemperature := True;
  end;
end;

function TMockHomeAssistantService.TestConnection: Boolean;
begin
  // Em modo mock, a conexão sempre funciona.
  Result := True;
end;

function TMockHomeAssistantService.GetDevices: TObjectList<TDevice>;
begin
  // Cria uma nova lista a cada atualização, simulando a resposta da API.
  Result := TObjectList<TDevice>.Create(True);
  Result.Add(NewDevice('light.sala_principal', 'Luz principal', 'Sala', dkLight, FStates['light.sala_principal']));
  Result.Add(NewDevice('switch.tomada_escritorio', 'Tomada do escritório', 'Escritório', dkSwitch, FStates['switch.tomada_escritorio']));
  Result.Add(NewDevice('climate.ar_quarto', 'Ar-condicionado do quarto', 'Quarto', dkClimate, FStates['climate.ar_quarto']));
  Result.Add(NewDevice('media_player.tv_sala', 'TV da sala', 'Sala', dkMediaPlayer, FStates['media_player.tv_sala']));
end;

procedure TMockHomeAssistantService.TurnOn(const AEntityId: string);
begin
  // Atualiza o estado local para simular o comando de ligar.
  FStates.AddOrSetValue(AEntityId, dsOn);
end;

procedure TMockHomeAssistantService.TurnOff(const AEntityId: string);
begin
  // Atualiza o estado local para simular o comando de desligar.
  FStates.AddOrSetValue(AEntityId, dsOff);
end;

procedure TMockHomeAssistantService.SetClimateTemperature(const AEntityId: string; ATemperature: Double);
begin
  // Ao ajustar temperatura, simulamos que o ar foi ligado.
  FStates.AddOrSetValue(AEntityId, dsOn);
end;

end.
