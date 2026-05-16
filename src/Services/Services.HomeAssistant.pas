unit Services.HomeAssistant;

interface

uses
  System.Generics.Collections,
  System.JSON,
  System.Net.HttpClient,
  System.Net.URLClient,
  System.SysUtils,
  Models.AppSettings,
  Models.Device;

type
  // Exceção específica para erros ao conversar com o Home Assistant.
  // Assim a interface pode mostrar mensagens claras ao usuário.
  EHomeAssistantError = class(Exception);

  // Contrato do serviço de automação residencial.
  // Tanto o serviço real quanto o mock implementam esta mesma interface.
  IHomeAssistantService = interface
    ['{EF32D6F7-F3E3-48CA-8D45-0D0D9E621F48}']
    function TestConnection: Boolean;
    function GetDevices: TObjectList<TDevice>;
    procedure TurnOn(const AEntityId: string);
    procedure TurnOff(const AEntityId: string);
    procedure SetClimateTemperature(const AEntityId: string; ATemperature: Double);
  end;

  // Serviço real que usa HTTP REST para conversar com a API do Home Assistant.
  THomeAssistantService = class(TInterfacedObject, IHomeAssistantService)
  private
    // Cliente HTTP padrão do Delphi.
    FHttp: THTTPClient;

    // Configurações com URL e token.
    FSettings: TAppSettings;

    function ApiUrl(const APath: string): string;
    function AuthHeaders: TNetHeaders;
    procedure EnsureConfigured;
    procedure CheckResponse(const AResponse: IHTTPResponse; const AAction: string);
    procedure CallService(const ADomain, AServiceName, AEntityId: string; AData: TJSONObject = nil);
    function BuildDevice(AStateJson: TJSONObject): TDevice;
  public
    constructor Create(const ASettings: TAppSettings);
    destructor Destroy; override;

    function TestConnection: Boolean;
    function GetDevices: TObjectList<TDevice>;
    procedure TurnOn(const AEntityId: string);
    procedure TurnOff(const AEntityId: string);
    procedure SetClimateTemperature(const AEntityId: string; ATemperature: Double);
  end;

implementation

uses
  System.Classes;

constructor THomeAssistantService.Create(const ASettings: TAppSettings);
begin
  inherited Create;
  // Guarda a referência das configurações atuais.
  FSettings := ASettings;

  // Cria o cliente HTTP usado em todas as chamadas REST.
  FHttp := THTTPClient.Create;

  // Timeouts evitam que o aplicativo fique travado caso o Home Assistant não responda.
  FHttp.ConnectionTimeout := 8000;
  FHttp.ResponseTimeout := 12000;
end;

destructor THomeAssistantService.Destroy;
begin
  // Libera o cliente HTTP quando o serviço termina.
  FHttp.Free;
  inherited;
end;

function THomeAssistantService.ApiUrl(const APath: string): string;
var
  LBaseUrl: string;
begin
  // Remove espaços e barras finais para montar URLs sem duplicar "/".
  LBaseUrl := Trim(FSettings.HomeAssistantUrl);
  while (Length(LBaseUrl) > 0) and (LBaseUrl[Length(LBaseUrl)] = '/') do
    Delete(LBaseUrl, Length(LBaseUrl), 1);

  if Pos('/', APath) = 1 then
    Result := LBaseUrl + APath
  else
    Result := LBaseUrl + '/' + APath;
end;

function THomeAssistantService.AuthHeaders: TNetHeaders;
begin
  // O Home Assistant exige o token no cabeçalho Authorization.
  SetLength(Result, 2);
  Result[0].Name := 'Authorization';
  Result[0].Value := 'Bearer ' + FSettings.AccessToken;
  Result[1].Name := 'Content-Type';
  Result[1].Value := 'application/json';
end;

procedure THomeAssistantService.EnsureConfigured;
begin
  // Impede chamadas reais sem URL ou token configurados.
  if not Assigned(FSettings) or not FSettings.HasConnectionSettings then
    raise EHomeAssistantError.Create('Configure a URL e o token do Home Assistant antes de conectar.');
end;

procedure THomeAssistantService.CheckResponse(const AResponse: IHTTPResponse; const AAction: string);
begin
  // Resposta nula indica falha de comunicação antes de receber HTTP.
  if not Assigned(AResponse) then
    raise EHomeAssistantError.Create('Sem resposta do Home Assistant ao tentar ' + AAction + '.');

  // Códigos fora da faixa 2xx significam erro na API.
  if (AResponse.StatusCode < 200) or (AResponse.StatusCode >= 300) then
    raise EHomeAssistantError.CreateFmt(
      'Falha ao %s. HTTP %d: %s',
      [AAction, AResponse.StatusCode, AResponse.StatusText]
    );
end;

function THomeAssistantService.TestConnection: Boolean;
var
  LResponse: IHTTPResponse;
begin
  // Endpoint simples do Home Assistant usado para validar autenticação/conexão.
  EnsureConfigured;
  LResponse := FHttp.Get(ApiUrl('/api/'), nil, AuthHeaders);
  Result := (LResponse.StatusCode >= 200) and (LResponse.StatusCode < 300);
end;

function THomeAssistantService.GetDevices: TObjectList<TDevice>;
var
  LResponse: IHTTPResponse;
  LJson: TJSONValue;
  LArray: TJSONArray;
  LIndex: Integer;
  LDevice: TDevice;
begin
  // Lista pertence ao chamador; TObjectList com OwnsObjects=True libera os TDevice.
  EnsureConfigured;
  Result := TObjectList<TDevice>.Create(True);

  // /api/states devolve o estado atual de todas as entidades.
  LResponse := FHttp.Get(ApiUrl('/api/states'), nil, AuthHeaders);
  CheckResponse(LResponse, 'carregar dispositivos');

  LJson := TJSONObject.ParseJSONValue(LResponse.ContentAsString(TEncoding.UTF8));
  try
    // A resposta esperada é um array JSON.
    if not (LJson is TJSONArray) then
      raise EHomeAssistantError.Create('Resposta inesperada do Home Assistant ao carregar dispositivos.');

    LArray := TJSONArray(LJson);
    for LIndex := 0 to LArray.Count - 1 do
    begin
      // Cada item do array representa uma entidade do Home Assistant.
      if not (LArray.Items[LIndex] is TJSONObject) then
        Continue;

      // Converte o JSON técnico em um TDevice mais fácil de usar na UI.
      LDevice := BuildDevice(TJSONObject(LArray.Items[LIndex]));
      if Assigned(LDevice) and LDevice.IsControllable then
        Result.Add(LDevice)
      else
        LDevice.Free;
    end;
  finally
    LJson.Free;
  end;
end;

procedure THomeAssistantService.CallService(
  const ADomain,
  AServiceName,
  AEntityId: string;
  AData: TJSONObject
);
var
  LPayload: TJSONObject;
  LRequestBody: TStringStream;
  LResponse: IHTTPResponse;
begin
  // Garante configuração antes de tentar executar uma ação.
  EnsureConfigured;

  // Payload é o corpo JSON enviado ao Home Assistant.
  LPayload := TJSONObject.Create;
  try
    // Todo serviço do Home Assistant precisa receber a entity_id.
    LPayload.AddPair('entity_id', AEntityId);

    // AData permite enviar campos extras, como temperatura no ar-condicionado.
    if Assigned(AData) then
      for var LPair in AData do
        LPayload.AddPair(LPair.JsonString.Clone as TJSONString, LPair.JsonValue.Clone as TJSONValue);

    LRequestBody := TStringStream.Create(LPayload.ToJSON, TEncoding.UTF8);
    try
      LResponse := FHttp.Post(ApiUrl(Format('/api/services/%s/%s', [ADomain, AServiceName])), LRequestBody, nil, AuthHeaders);
      CheckResponse(LResponse, Format('executar %s.%s', [ADomain, AServiceName]));
    finally
      LRequestBody.Free;
    end;
  finally
    AData.Free;
    LPayload.Free;
  end;
end;

function THomeAssistantService.BuildDevice(AStateJson: TJSONObject): TDevice;
var
  LEntityId: string;
  LName: string;
  LState: string;
  LAttributes: TJSONObject;
  LKind: TDeviceKind;
  LValue: TJSONValue;
begin
  // Começa como nil; se a entidade não interessar, a função retorna nil.
  Result := nil;
  // Identificador técnico da entidade, como switch.tomada_escritorio.
  LEntityId := AStateJson.GetValue<string>('entity_id', '');
  if LEntityId = '' then
    Exit;

  // Ignora entidades que esta versão ainda não controla.
  LKind := TDevice.KindFromEntityId(LEntityId);
  if LKind = dkOther then
    Exit;

  // Estado bruto vem como texto: on, off, unavailable etc.
  LState := AStateJson.GetValue<string>('state', 'unknown');
  LName := LEntityId;
  // Attributes guarda nome amigável, temperaturas e outras informações extras.
  LAttributes := nil;
  LValue := AStateJson.GetValue('attributes');
  if LValue is TJSONObject then
    LAttributes := TJSONObject(LValue);

  // friendly_name é o nome bonito configurado no Home Assistant.
  if Assigned(LAttributes) then
    LName := LAttributes.GetValue<string>('friendly_name', LName);

  // Cria o objeto de domínio que será usado pela tela.
  Result := TDevice.Create(LEntityId, LName, LKind);
  Result.RawState := LState;
  Result.State := TDevice.StateFromText(LState);

  if Assigned(LAttributes) then
  begin
    // area_id pode indicar o cômodo; se não vier, usamos "Casa".
    Result.Room := LAttributes.GetValue<string>('area_id', 'Casa');

    // Temperatura atual, quando existir na entidade climate.
    LValue := LAttributes.GetValue('current_temperature');
    if Assigned(LValue) and (LValue is TJSONNumber) then
    begin
      Result.CurrentTemperature := TJSONNumber(LValue).AsDouble;
      Result.HasCurrentTemperature := True;
    end;

    // Temperatura alvo/configurada, quando existir.
    LValue := LAttributes.GetValue('temperature');
    if Assigned(LValue) and (LValue is TJSONNumber) then
    begin
      Result.TargetTemperature := TJSONNumber(LValue).AsDouble;
      Result.HasTargetTemperature := True;
    end;
  end;
end;

procedure THomeAssistantService.TurnOn(const AEntityId: string);
var
  LDomain: string;
  LSeparatorPos: Integer;
begin
  // Extrai o domínio antes do ponto para montar a rota do serviço.
  LSeparatorPos := Pos('.', AEntityId);
  LDomain := Copy(AEntityId, 1, LSeparatorPos - 1);
  CallService(LDomain, 'turn_on', AEntityId);
end;

procedure THomeAssistantService.TurnOff(const AEntityId: string);
var
  LDomain: string;
  LSeparatorPos: Integer;
begin
  // Mesma lógica do TurnOn, mas chamando o serviço turn_off.
  LSeparatorPos := Pos('.', AEntityId);
  LDomain := Copy(AEntityId, 1, LSeparatorPos - 1);
  CallService(LDomain, 'turn_off', AEntityId);
end;

procedure THomeAssistantService.SetClimateTemperature(const AEntityId: string; ATemperature: Double);
var
  LData: TJSONObject;
begin
  // Para ar-condicionado, o Home Assistant espera um JSON com "temperature".
  LData := TJSONObject.Create;
  LData.AddPair('temperature', TJSONNumber.Create(ATemperature));
  CallService('climate', 'set_temperature', AEntityId, LData);
end;

end.
