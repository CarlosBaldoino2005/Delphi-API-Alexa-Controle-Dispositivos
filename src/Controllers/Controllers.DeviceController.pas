unit Controllers.DeviceController;

interface

uses
  System.Generics.Collections,
  Models.AppSettings,
  Models.Device,
  Services.HomeAssistant;

type
  // Controller responsável por comandar dispositivos.
  // Ele fica entre a tela e o serviço, evitando que a View conheça detalhes da API.
  TDeviceController = class
  private
    // Configurações atuais do sistema, incluindo URL, token e modo demonstração.
    FSettings: TAppSettings;

    // Interface permite trocar o serviço real pelo mock sem mudar a tela.
    FService: IHomeAssistantService;

    function CreateService: IHomeAssistantService;
  public
    constructor Create(const ASettings: TAppSettings);

    procedure RebuildService;
    function TestConnection: Boolean;
    function LoadDevices: TObjectList<TDevice>;
    procedure ToggleDevice(const ADevice: TDevice);
    procedure SetTemperature(const ADevice: TDevice; ATemperature: Double);
  end;

implementation

uses
  Services.MockHomeAssistant;

constructor TDeviceController.Create(const ASettings: TAppSettings);
begin
  inherited Create;
  FSettings := ASettings;
  RebuildService;
end;

function TDeviceController.CreateService: IHomeAssistantService;
begin
  // Se o usuário marcou demonstração, usa dados falsos.
  // Caso contrário, usa a API real do Home Assistant.
  if FSettings.UseMockData then
    Result := TMockHomeAssistantService.Create
  else
    Result := THomeAssistantService.Create(FSettings);
end;

function TDeviceController.LoadDevices: TObjectList<TDevice>;
begin
  // Busca a lista de dispositivos no serviço ativo.
  Result := FService.GetDevices;
end;

procedure TDeviceController.RebuildService;
begin
  // Recria o serviço quando as configurações mudam.
  FService := CreateService;
end;

procedure TDeviceController.SetTemperature(const ADevice: TDevice; ATemperature: Double);
begin
  // Temperatura só faz sentido para ar-condicionado.
  if Assigned(ADevice) and (ADevice.Kind = dkClimate) then
    FService.SetClimateTemperature(ADevice.EntityId, ATemperature);
end;

function TDeviceController.TestConnection: Boolean;
begin
  // Delega o teste de conexão ao serviço ativo.
  Result := FService.TestConnection;
end;

procedure TDeviceController.ToggleDevice(const ADevice: TDevice);
begin
  // Proteção para evitar erro caso nenhum dispositivo esteja selecionado.
  if not Assigned(ADevice) then
    Exit;

  // Se estiver ligado, desliga; se estiver desligado/desconhecido, liga.
  if ADevice.State = dsOn then
    FService.TurnOff(ADevice.EntityId)
  else
    FService.TurnOn(ADevice.EntityId);
end;

end.
