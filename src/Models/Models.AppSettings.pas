unit Models.AppSettings;

interface

type
  // Guarda as configurações que o usuário informa na tela de Configurações.
  // Esta classe é um Model: ela só representa dados, sem conhecer a tela.
  TAppSettings = class
  private
    // Endereço do Home Assistant, por exemplo: http://homeassistant.local:8123.
    FHomeAssistantUrl: string;

    // Token criado no perfil do Home Assistant para autorizar a API.
    FAccessToken: string;

    // Quando True, o sistema usa dispositivos falsos para demonstração.
    FUseMockData: Boolean;
  public
    constructor Create;

    // Retorna True somente quando URL e token foram preenchidos.
    function HasConnectionSettings: Boolean;

    // Propriedades públicas usadas pelas telas, controllers e serviços.
    property HomeAssistantUrl: string read FHomeAssistantUrl write FHomeAssistantUrl;
    property AccessToken: string read FAccessToken write FAccessToken;
    property UseMockData: Boolean read FUseMockData write FUseMockData;
  end;

implementation

uses
  System.SysUtils;

constructor TAppSettings.Create;
begin
  inherited Create;

  // Começa em modo demonstração para o usuário testar a interface sem configurar nada.
  FUseMockData := True;
end;

function TAppSettings.HasConnectionSettings: Boolean;
begin
  // Trim remove espaços antes/depois; campos vazios não servem para conectar.
  Result := (Trim(FHomeAssistantUrl) <> '') and (Trim(FAccessToken) <> '');
end;

end.
