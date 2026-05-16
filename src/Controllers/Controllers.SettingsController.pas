unit Controllers.SettingsController;

interface

uses
  Config.SettingsStore,
  Models.AppSettings;

type
  // Controller responsável por carregar e salvar as configurações.
  // A tela usa este controller e não precisa saber onde o arquivo fica salvo.
  TSettingsController = class
  private
    // Interface de persistência; hoje grava em JSON local.
    FStore: ISettingsStore;

    // Objeto em memória com URL, token e modo demonstração.
    FSettings: TAppSettings;
  public
    constructor Create(const AStore: ISettingsStore);
    destructor Destroy; override;

    procedure Load;
    procedure Save;

    property Settings: TAppSettings read FSettings;
  end;

implementation

constructor TSettingsController.Create(const AStore: ISettingsStore);
begin
  inherited Create;

  // Recebe o mecanismo de armazenamento por injeção de dependência.
  FStore := AStore;
end;

destructor TSettingsController.Destroy;
begin
  // Libera as configurações quando o controller deixa de existir.
  FSettings.Free;
  inherited;
end;

procedure TSettingsController.Load;
begin
  // Recarrega do disco e substitui qualquer configuração antiga em memória.
  FSettings.Free;
  FSettings := FStore.Load;
end;

procedure TSettingsController.Save;
begin
  // Persiste no arquivo local as configurações atuais.
  FStore.Save(FSettings);
end;

end.
