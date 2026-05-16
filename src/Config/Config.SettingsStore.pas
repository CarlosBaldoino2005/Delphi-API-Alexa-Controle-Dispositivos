unit Config.SettingsStore;

interface

uses
  Models.AppSettings;

type
  // Contrato para qualquer classe que saiba carregar e salvar configurações.
  // Usar interface facilita trocar JSON por banco de dados no futuro.
  ISettingsStore = interface
    ['{65F2144E-6C81-44E1-8B6E-80F8100F5851}']
    function Load: TAppSettings;
    procedure Save(const ASettings: TAppSettings);
    function SettingsFileName: string;
  end;

  // Implementação atual: grava e lê um arquivo JSON na pasta do usuário.
  TSettingsStore = class(TInterfacedObject, ISettingsStore)
  public
    function Load: TAppSettings;
    procedure Save(const ASettings: TAppSettings);
    function SettingsFileName: string;
  end;

implementation

uses
  System.IOUtils,
  System.JSON,
  System.SysUtils;

const
  // Nome do arquivo local usado para armazenar URL, token e modo demonstração.
  SETTINGS_FILE = 'settings.json';

function TSettingsStore.Load: TAppSettings;
var
  LJsonText: string;
  LJson: TJSONObject;
begin
  // Cria um objeto padrão; se o arquivo não existir, ele será usado como está.
  Result := TAppSettings.Create;

  // Primeira execução: ainda não existe arquivo de configuração.
  if not TFile.Exists(SettingsFileName) then
    Exit;

  // Lê o JSON em UTF-8 para suportar textos com acento.
  LJsonText := TFile.ReadAllText(SettingsFileName, TEncoding.UTF8);
  LJson := TJSONObject.ParseJSONValue(LJsonText) as TJSONObject;
  try
    // Se o arquivo estiver inválido, mantém as configurações padrão.
    if LJson = nil then
      Exit;

    // Copia os valores do arquivo para o objeto usado pelo sistema.
    Result.HomeAssistantUrl := LJson.GetValue<string>('homeAssistantUrl', '');
    Result.AccessToken := LJson.GetValue<string>('accessToken', '');
    Result.UseMockData := LJson.GetValue<Boolean>('useMockData', True);
  finally
    LJson.Free;
  end;
end;

procedure TSettingsStore.Save(const ASettings: TAppSettings);
var
  LJson: TJSONObject;
begin
  // Garante que a pasta exista antes de tentar gravar o arquivo.
  TDirectory.CreateDirectory(TPath.GetDirectoryName(SettingsFileName));

  LJson := TJSONObject.Create;
  try
    // Monta um JSON simples com as configurações do usuário.
    LJson.AddPair('homeAssistantUrl', ASettings.HomeAssistantUrl);
    LJson.AddPair('accessToken', ASettings.AccessToken);
    LJson.AddPair('useMockData', TJSONBool.Create(ASettings.UseMockData));
    TFile.WriteAllText(SettingsFileName, LJson.ToJSON, TEncoding.UTF8);
  finally
    LJson.Free;
  end;
end;

function TSettingsStore.SettingsFileName: string;
begin
  // Salva em uma pasta do perfil do Windows, fora do código-fonte do projeto.
  Result := TPath.Combine(TPath.Combine(TPath.GetHomePath, '.alexa-home-assistant'), SETTINGS_FILE);
end;

end.
