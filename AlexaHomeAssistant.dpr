program AlexaHomeAssistant;

uses
  // Unidades base do FireMonkey, framework visual usado pela aplicação.
  System.StartUpCopy,
  FMX.Forms,

  // Telas do sistema.
  Views.MainForm in 'src\Views\Views.MainForm.pas' {MainForm},
  Views.SettingsForm in 'src\Views\Views.SettingsForm.pas' {SettingsForm},

  // Modelos: representam os dados usados pelo sistema.
  Models.Device in 'src\Models\Models.Device.pas',
  Models.AppSettings in 'src\Models\Models.AppSettings.pas',

  // Serviços: fazem a comunicação com Home Assistant ou com dados de demonstração.
  Services.HomeAssistant in 'src\Services\Services.HomeAssistant.pas',
  Services.MockHomeAssistant in 'src\Services\Services.MockHomeAssistant.pas',

  // Configuração local e controllers do padrão MVC.
  Config.SettingsStore in 'src\Config\Config.SettingsStore.pas',
  Controllers.DeviceController in 'src\Controllers\Controllers.DeviceController.pas',
  Controllers.SettingsController in 'src\Controllers\Controllers.SettingsController.pas';

begin
  // Inicializa a aplicação FireMonkey.
  Application.Initialize;

  // Cria a janela principal que o usuário vê ao abrir o programa.
  Application.CreateForm(TMainForm, MainForm);

  // Mantém o aplicativo rodando até o usuário fechar a janela.
  Application.Run;
end.
