unit Views.MainForm;

interface

uses
  System.Classes,
  System.Generics.Collections,
  System.Types,
  System.UITypes,
  FMX.Controls,
  FMX.Forms,
  FMX.Layouts,
  FMX.ListBox,
  FMX.Objects,
  FMX.StdCtrls,
  FMX.Types,
  Controllers.DeviceController,
  Controllers.SettingsController,
  Models.Device;

type
  // Tela principal do sistema.
  // A View cuida da aparência e delega regras/ações para os controllers.
  TMainForm = class(TForm)
  private
    // Controllers usados pela tela.
    FSettingsController: TSettingsController;
    FDeviceController: TDeviceController;

    // Lista atual de dispositivos exibidos.
    FDevices: TObjectList<TDevice>;

    // Componentes visuais criados por código.
    FRootLayout: TLayout;
    FHeaderLayout: TLayout;
    FContentLayout: TLayout;
    FSideLayout: TLayout;
    FDetailsLayout: TLayout;
    FTitleLabel: TLabel;
    FSubtitleLabel: TLabel;
    FStatusLabel: TLabel;
    FFilterCombo: TComboBox;
    FDeviceList: TListBox;
    FRefreshButton: TButton;
    FSettingsButton: TButton;
    FToggleButton: TButton;
    FTemperatureButton: TButton;
    FDeviceNameLabel: TLabel;
    FDeviceStateLabel: TLabel;
    FDeviceMetaLabel: TLabel;

    procedure BuildLayout;
    procedure ConfigureLabel(ALabel: TLabel; const AText: string; AFontSize: Single; AStyle: TFontStyles);
    procedure LoadApplication;
    procedure RenderDevices;
    procedure RenderSelectedDevice;
    function CurrentDevice: TDevice;
    function FilterMatches(ADevice: TDevice): Boolean;
    procedure RefreshDevices;
    procedure ShowSettings;

    procedure FilterChanged(Sender: TObject);
    procedure DeviceListChanged(Sender: TObject);
    procedure RefreshClicked(Sender: TObject);
    procedure SettingsClicked(Sender: TObject);
    procedure ToggleClicked(Sender: TObject);
    procedure TemperatureClicked(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  MainForm: TMainForm;

implementation

{$R *.fmx}

uses
  System.SysUtils,
  Config.SettingsStore,
  FMX.Dialogs,
  FMX.Graphics,
  Views.SettingsForm;

constructor TMainForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  // Primeiro cria a interface, depois carrega dados e configurações.
  BuildLayout;
  LoadApplication;
end;

destructor TMainForm.Destroy;
begin
  // Libera objetos criados pela tela.
  FDevices.Free;
  FDeviceController.Free;
  FSettingsController.Free;
  inherited;
end;

procedure TMainForm.BuildLayout;
var
  LHeaderBackground: TRectangle;
  LDetailsBackground: TRectangle;
begin
  // Configura a janela principal.
  Caption := 'Casa Inteligente';
  Width := 1100;
  Height := 720;

  // Layout raiz com margem para deixar a interface mais confortável.
  FRootLayout := TLayout.Create(Self);
  FRootLayout.Parent := Self;
  FRootLayout.Align := TAlignLayout.Client;
  FRootLayout.Padding.Rect := TRectF.Create(24, 24, 24, 24);

  // Cabeçalho azul com título, subtítulo e status.
  LHeaderBackground := TRectangle.Create(Self);
  LHeaderBackground.Parent := FRootLayout;
  LHeaderBackground.Align := TAlignLayout.Top;
  LHeaderBackground.Height := 116;
  LHeaderBackground.Fill.Color := $FF18233A;
  LHeaderBackground.Stroke.Kind := TBrushKind.None;
  LHeaderBackground.XRadius := 20;
  LHeaderBackground.YRadius := 20;

  FHeaderLayout := TLayout.Create(Self);
  FHeaderLayout.Parent := LHeaderBackground;
  FHeaderLayout.Align := TAlignLayout.Client;
  FHeaderLayout.Padding.Rect := TRectF.Create(24, 16, 24, 16);

  FTitleLabel := TLabel.Create(Self);
  FTitleLabel.Parent := FHeaderLayout;
  FTitleLabel.Align := TAlignLayout.Top;
  FTitleLabel.Height := 38;
  ConfigureLabel(FTitleLabel, 'Casa Inteligente', 28, [TFontStyle.fsBold]);
  FTitleLabel.TextSettings.FontColor := $FFFFFFFF;

  FSubtitleLabel := TLabel.Create(Self);
  FSubtitleLabel.Parent := FHeaderLayout;
  FSubtitleLabel.Align := TAlignLayout.Top;
  FSubtitleLabel.Height := 28;
  ConfigureLabel(FSubtitleLabel, 'Controle luzes, tomadas, ar-condicionado e TV pelo Home Assistant.', 15, []);
  FSubtitleLabel.TextSettings.FontColor := $FFD7E3FF;

  FStatusLabel := TLabel.Create(Self);
  FStatusLabel.Parent := FHeaderLayout;
  FStatusLabel.Align := TAlignLayout.Bottom;
  FStatusLabel.Height := 26;
  ConfigureLabel(FStatusLabel, 'Pronto', 13, []);
  FStatusLabel.TextSettings.FontColor := $FFBBD0FF;

  // Área principal: lista à esquerda e detalhes à direita.
  FContentLayout := TLayout.Create(Self);
  FContentLayout.Parent := FRootLayout;
  FContentLayout.Align := TAlignLayout.Client;
  FContentLayout.Margins.Top := 18;

  FSideLayout := TLayout.Create(Self);
  FSideLayout.Parent := FContentLayout;
  FSideLayout.Align := TAlignLayout.Left;
  FSideLayout.Width := 430;

  // Filtro por tipo de dispositivo.
  FFilterCombo := TComboBox.Create(Self);
  FFilterCombo.Parent := FSideLayout;
  FFilterCombo.Align := TAlignLayout.Top;
  FFilterCombo.Height := 42;
  FFilterCombo.Items.Add('Todos');
  FFilterCombo.Items.Add(TDevice.KindToText(dkLight));
  FFilterCombo.Items.Add(TDevice.KindToText(dkSwitch));
  FFilterCombo.Items.Add(TDevice.KindToText(dkClimate));
  FFilterCombo.Items.Add(TDevice.KindToText(dkMediaPlayer));
  FFilterCombo.ItemIndex := 0;
  FFilterCombo.OnChange := FilterChanged;

  // Lista que mostra os dispositivos carregados.
  FDeviceList := TListBox.Create(Self);
  FDeviceList.Parent := FSideLayout;
  FDeviceList.Align := TAlignLayout.Client;
  FDeviceList.Margins.Top := 12;
  FDeviceList.OnChange := DeviceListChanged;

  // Botão para buscar novamente os estados no Home Assistant.
  FRefreshButton := TButton.Create(Self);
  FRefreshButton.Parent := FSideLayout;
  FRefreshButton.Align := TAlignLayout.Bottom;
  FRefreshButton.Height := 44;
  FRefreshButton.Margins.Top := 12;
  FRefreshButton.Text := 'Atualizar dispositivos';
  FRefreshButton.OnClick := RefreshClicked;

  // Botão que abre a tela de configurações.
  FSettingsButton := TButton.Create(Self);
  FSettingsButton.Parent := FSideLayout;
  FSettingsButton.Align := TAlignLayout.Bottom;
  FSettingsButton.Height := 44;
  FSettingsButton.Margins.Top := 8;
  FSettingsButton.Text := 'Configurações';
  FSettingsButton.OnClick := SettingsClicked;

  // Painel de detalhes do dispositivo selecionado.
  LDetailsBackground := TRectangle.Create(Self);
  LDetailsBackground.Parent := FContentLayout;
  LDetailsBackground.Align := TAlignLayout.Client;
  LDetailsBackground.Margins.Left := 18;
  LDetailsBackground.Fill.Color := $FFF8FAFF;
  LDetailsBackground.Stroke.Color := $FFE2E8F5;
  LDetailsBackground.XRadius := 22;
  LDetailsBackground.YRadius := 22;

  FDetailsLayout := TLayout.Create(Self);
  FDetailsLayout.Parent := LDetailsBackground;
  FDetailsLayout.Align := TAlignLayout.Client;
  FDetailsLayout.Padding.Rect := TRectF.Create(28, 28, 28, 28);

  FDeviceNameLabel := TLabel.Create(Self);
  FDeviceNameLabel.Parent := FDetailsLayout;
  FDeviceNameLabel.Align := TAlignLayout.Top;
  FDeviceNameLabel.Height := 46;
  ConfigureLabel(FDeviceNameLabel, 'Selecione um dispositivo', 26, [TFontStyle.fsBold]);

  FDeviceStateLabel := TLabel.Create(Self);
  FDeviceStateLabel.Parent := FDetailsLayout;
  FDeviceStateLabel.Align := TAlignLayout.Top;
  FDeviceStateLabel.Height := 34;
  ConfigureLabel(FDeviceStateLabel, 'Escolha um item da lista para controlar.', 17, []);

  FDeviceMetaLabel := TLabel.Create(Self);
  FDeviceMetaLabel.Parent := FDetailsLayout;
  FDeviceMetaLabel.Align := TAlignLayout.Top;
  FDeviceMetaLabel.Height := 70;
  FDeviceMetaLabel.WordWrap := True;
  ConfigureLabel(FDeviceMetaLabel, '', 14, []);

  // Botão principal para ligar/desligar o dispositivo selecionado.
  FToggleButton := TButton.Create(Self);
  FToggleButton.Parent := FDetailsLayout;
  FToggleButton.Align := TAlignLayout.Bottom;
  FToggleButton.Height := 50;
  FToggleButton.Text := 'Ligar / desligar';
  FToggleButton.Enabled := False;
  FToggleButton.OnClick := ToggleClicked;

  // Botão específico para ar-condicionado nesta primeira versão.
  FTemperatureButton := TButton.Create(Self);
  FTemperatureButton.Parent := FDetailsLayout;
  FTemperatureButton.Align := TAlignLayout.Bottom;
  FTemperatureButton.Height := 50;
  FTemperatureButton.Margins.Bottom := 12;
  FTemperatureButton.Text := 'Ajustar ar para 22 graus';
  FTemperatureButton.Enabled := False;
  FTemperatureButton.OnClick := TemperatureClicked;
end;

procedure TMainForm.ConfigureLabel(ALabel: TLabel; const AText: string; AFontSize: Single; AStyle: TFontStyles);
begin
  // Padroniza fonte, tamanho e cor dos labels criados na tela.
  ALabel.Text := AText;
  ALabel.StyledSettings := ALabel.StyledSettings - [TStyledSetting.Size, TStyledSetting.Style, TStyledSetting.FontColor];
  ALabel.TextSettings.Font.Size := AFontSize;
  ALabel.TextSettings.Font.Style := AStyle;
  ALabel.TextSettings.FontColor := $FF1F2937;
end;

procedure TMainForm.LoadApplication;
begin
  // Carrega configurações do disco e cria controller de dispositivos.
  FSettingsController := TSettingsController.Create(TSettingsStore.Create);
  FSettingsController.Load;
  FDeviceController := TDeviceController.Create(FSettingsController.Settings);
  RefreshDevices;
end;

function TMainForm.FilterMatches(ADevice: TDevice): Boolean;
begin
  // O índice do ComboBox define qual tipo deve aparecer.
  case FFilterCombo.ItemIndex of
    1:
      Result := ADevice.Kind = dkLight;
    2:
      Result := ADevice.Kind = dkSwitch;
    3:
      Result := ADevice.Kind = dkClimate;
    4:
      Result := ADevice.Kind = dkMediaPlayer;
  else
    Result := True;
  end;
end;

procedure TMainForm.RefreshDevices;
begin
  // Tenta carregar dispositivos e mostra erro amigável se algo falhar.
  try
    FDevices.Free;
    FDevices := FDeviceController.LoadDevices;
    RenderDevices;
    FStatusLabel.Text := Format('%d dispositivo(s) carregado(s).', [FDevices.Count]);
  except
    on E: Exception do
    begin
      FStatusLabel.Text := 'Erro ao carregar dispositivos.';
      ShowMessage(E.Message);
    end;
  end;
end;

procedure TMainForm.RenderDevices;
var
  LIndex: Integer;
  LItem: TListBoxItem;
  LDevice: TDevice;
begin
  // Limpa a lista visual antes de redesenhar.
  FDeviceList.Clear;

  if not Assigned(FDevices) then
    Exit;

  // Percorre todos os dispositivos carregados e adiciona os que passam no filtro.
  for LIndex := 0 to FDevices.Count - 1 do
  begin
    LDevice := FDevices[LIndex];
    if not FilterMatches(LDevice) then
      Continue;

    LItem := TListBoxItem.Create(FDeviceList);
    LItem.Text := Format('%s  %s - %s', [LDevice.IconText, LDevice.Name, LDevice.DisplayState]);
    LItem.Height := 52;
    // Tag guarda o índice real no TObjectList para recuperar depois.
    LItem.Tag := LIndex;
    FDeviceList.AddObject(LItem);
  end;

  if FDeviceList.Count > 0 then
    FDeviceList.ItemIndex := 0;

  RenderSelectedDevice;
end;

function TMainForm.CurrentDevice: TDevice;
var
  LItem: TListBoxItem;
begin
  // Sem item selecionado, não há dispositivo atual.
  Result := nil;
  if (FDeviceList.ItemIndex < 0) or not Assigned(FDevices) then
    Exit;

  // Recupera o índice salvo em Tag e devolve o TDevice correspondente.
  LItem := FDeviceList.ListItems[FDeviceList.ItemIndex];
  if Assigned(LItem) and (LItem.Tag >= 0) and (LItem.Tag < FDevices.Count) then
    Result := FDevices[LItem.Tag];
end;

procedure TMainForm.RenderSelectedDevice;
var
  LDevice: TDevice;
  LMeta: string;
begin
  // Atualiza o painel direito de acordo com o item escolhido na lista.
  LDevice := CurrentDevice;
  FToggleButton.Enabled := Assigned(LDevice);
  FTemperatureButton.Enabled := Assigned(LDevice) and (LDevice.Kind = dkClimate);

  // Se nada está selecionado, mostra instrução padrão.
  if not Assigned(LDevice) then
  begin
    FDeviceNameLabel.Text := 'Selecione um dispositivo';
    FDeviceStateLabel.Text := 'Escolha um item da lista para controlar.';
    FDeviceMetaLabel.Text := '';
    Exit;
  end;

  // Monta um texto técnico simples para o usuário entender o dispositivo.
  LMeta := Format('Tipo: %s'#13#10'Comodo: %s'#13#10'Entidade: %s',
    [TDevice.KindToText(LDevice.Kind), LDevice.Room, LDevice.EntityId]);

  if LDevice.HasCurrentTemperature then
    LMeta := LMeta + Format(#13#10'Temperatura atual: %.1f graus', [LDevice.CurrentTemperature]);

  if LDevice.HasTargetTemperature then
    LMeta := LMeta + Format(#13#10'Temperatura alvo: %.1f graus', [LDevice.TargetTemperature]);

  FDeviceNameLabel.Text := LDevice.Name;
  FDeviceStateLabel.Text := 'Status: ' + LDevice.DisplayState;
  FDeviceMetaLabel.Text := LMeta;
end;

procedure TMainForm.ShowSettings;
var
  LForm: TSettingsForm;
begin
  // Abre a tela de configurações e aplica mudanças se o usuário clicar em Salvar.
  LForm := TSettingsForm.Create(Self);
  try
    if LForm.EditSettings(FSettingsController.Settings) then
    begin
      FSettingsController.Save;
      // Recria o serviço porque URL/token/mock podem ter mudado.
      FDeviceController.RebuildService;
      RefreshDevices;
    end;
  finally
    LForm.Free;
  end;
end;

procedure TMainForm.FilterChanged(Sender: TObject);
begin
  // Evento chamado quando o usuário muda o filtro.
  RenderDevices;
end;

procedure TMainForm.DeviceListChanged(Sender: TObject);
begin
  // Evento chamado quando o usuário seleciona outro dispositivo.
  RenderSelectedDevice;
end;

procedure TMainForm.RefreshClicked(Sender: TObject);
begin
  // Evento chamado pelo botão "Atualizar dispositivos".
  RefreshDevices;
end;

procedure TMainForm.SettingsClicked(Sender: TObject);
begin
  // Evento chamado pelo botão "Configurações".
  ShowSettings;
end;

procedure TMainForm.ToggleClicked(Sender: TObject);
begin
  // Liga ou desliga o dispositivo selecionado e depois recarrega a lista.
  try
    FDeviceController.ToggleDevice(CurrentDevice);
    RefreshDevices;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
end;

procedure TMainForm.TemperatureClicked(Sender: TObject);
begin
  // Ajusta o ar selecionado para 22 graus e depois atualiza a tela.
  try
    FDeviceController.SetTemperature(CurrentDevice, 22);
    RefreshDevices;
  except
    on E: Exception do
      ShowMessage(E.Message);
  end;
end;

end.
