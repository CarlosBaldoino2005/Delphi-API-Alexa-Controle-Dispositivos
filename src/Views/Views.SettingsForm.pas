unit Views.SettingsForm;

interface

uses
  System.Classes,
  FMX.Controls,
  FMX.Edit,
  FMX.Forms,
  FMX.Layouts,
  FMX.StdCtrls,
  FMX.Types,
  Models.AppSettings;

type
  // Janela usada para configurar URL, token e modo demonstração.
  // Ela altera um TAppSettings recebido de fora e não salva diretamente no disco.
  TSettingsForm = class(TForm)
  private
    // Campos visuais que o usuário preenche.
    FUrlEdit: TEdit;
    FTokenEdit: TEdit;
    FMockCheckBox: TCheckBox;
    FSaveButton: TButton;
    FCancelButton: TButton;

    procedure BuildLayout;
  public
    constructor Create(AOwner: TComponent); override;
    function EditSettings(ASettings: TAppSettings): Boolean;
  end;

var
  SettingsForm: TSettingsForm;

implementation

{$R *.fmx}

uses
  System.SysUtils,
  System.Types,
  System.UITypes,
  FMX.Dialogs;

constructor TSettingsForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);

  // A tela é montada por código para evitar dependência de desenho manual no .fmx.
  BuildLayout;
end;

procedure TSettingsForm.BuildLayout;
var
  LRoot: TLayout;
  LTitle: TLabel;
  LInfo: TLabel;
  LUrlLabel: TLabel;
  LTokenLabel: TLabel;
  LButtons: TLayout;
begin
  // Define tamanho e título da janela.
  Caption := 'Configurações';
  Width := 620;
  Height := 420;

  // Layout raiz: organiza todos os controles com margens.
  LRoot := TLayout.Create(Self);
  LRoot.Parent := Self;
  LRoot.Align := TAlignLayout.Client;
  LRoot.Padding.Rect := TRectF.Create(24, 24, 24, 24);

  // Título principal da janela.
  LTitle := TLabel.Create(Self);
  LTitle.Parent := LRoot;
  LTitle.Align := TAlignLayout.Top;
  LTitle.Height := 38;
  LTitle.Text := 'Conexão com Home Assistant';
  LTitle.StyledSettings := LTitle.StyledSettings - [TStyledSetting.Size, TStyledSetting.Style];
  LTitle.TextSettings.Font.Size := 22;
  LTitle.TextSettings.Font.Style := [TFontStyle.fsBold];

  // Texto explicativo para orientar usuários não técnicos.
  LInfo := TLabel.Create(Self);
  LInfo.Parent := LRoot;
  LInfo.Align := TAlignLayout.Top;
  LInfo.Height := 56;
  LInfo.WordWrap := True;
  LInfo.Text := 'Informe a URL da sua instância e um Long-Lived Access Token. Deixe o modo demonstração ativo para testar sem conectar.';

  // Campo da URL da instância Home Assistant.
  LUrlLabel := TLabel.Create(Self);
  LUrlLabel.Parent := LRoot;
  LUrlLabel.Align := TAlignLayout.Top;
  LUrlLabel.Height := 24;
  LUrlLabel.Text := 'URL do Home Assistant';

  FUrlEdit := TEdit.Create(Self);
  FUrlEdit.Parent := LRoot;
  FUrlEdit.Align := TAlignLayout.Top;
  FUrlEdit.Height := 42;
  FUrlEdit.TextPrompt := 'http://homeassistant.local:8123';

  LTokenLabel := TLabel.Create(Self);
  LTokenLabel.Parent := LRoot;
  LTokenLabel.Align := TAlignLayout.Top;
  LTokenLabel.Height := 24;
  LTokenLabel.Margins.Top := 14;
  LTokenLabel.Text := 'Long-Lived Access Token';

  // Campo de token; Password=True esconde o conteúdo digitado.
  FTokenEdit := TEdit.Create(Self);
  FTokenEdit.Parent := LRoot;
  FTokenEdit.Align := TAlignLayout.Top;
  FTokenEdit.Height := 42;
  FTokenEdit.Password := True;

  // Checkbox permite usar a versão de demonstração sem API real.
  FMockCheckBox := TCheckBox.Create(Self);
  FMockCheckBox.Parent := LRoot;
  FMockCheckBox.Align := TAlignLayout.Top;
  FMockCheckBox.Height := 44;
  FMockCheckBox.Margins.Top := 16;
  FMockCheckBox.Text := 'Usar dados de demonstração';

  // Área inferior para botões de Salvar e Cancelar.
  LButtons := TLayout.Create(Self);
  LButtons.Parent := LRoot;
  LButtons.Align := TAlignLayout.Bottom;
  LButtons.Height := 48;

  // mrOk fecha a janela informando que o usuário confirmou.
  FSaveButton := TButton.Create(Self);
  FSaveButton.Parent := LButtons;
  FSaveButton.Align := TAlignLayout.Right;
  FSaveButton.Width := 140;
  FSaveButton.Text := 'Salvar';
  FSaveButton.ModalResult := mrOk;

  // mrCancel fecha sem aplicar alterações.
  FCancelButton := TButton.Create(Self);
  FCancelButton.Parent := LButtons;
  FCancelButton.Align := TAlignLayout.Right;
  FCancelButton.Width := 120;
  FCancelButton.Margins.Right := 10;
  FCancelButton.Text := 'Cancelar';
  FCancelButton.ModalResult := mrCancel;
end;

function TSettingsForm.EditSettings(ASettings: TAppSettings): Boolean;
begin
  // Preenche a tela com os valores atuais antes de mostrar ao usuário.
  FUrlEdit.Text := ASettings.HomeAssistantUrl;
  FTokenEdit.Text := ASettings.AccessToken;
  FMockCheckBox.IsChecked := ASettings.UseMockData;

  // ShowModal pausa a tela principal até o usuário salvar ou cancelar.
  Result := ShowModal = mrOk;
  // Se cancelou, não altera o objeto de configuração.
  if not Result then
    Exit;

  // Copia os valores digitados de volta para o Model.
  ASettings.HomeAssistantUrl := Trim(FUrlEdit.Text);
  ASettings.AccessToken := Trim(FTokenEdit.Text);
  ASettings.UseMockData := FMockCheckBox.IsChecked;
end;

end.
