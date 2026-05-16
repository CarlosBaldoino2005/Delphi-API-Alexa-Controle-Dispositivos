# Documentação Técnica - Alexa Home Assistant

## Objetivo

Este projeto é um aplicativo Delphi FireMonkey para controlar dispositivos de casa inteligente por meio do Home Assistant. Ele foi criado para controlar luzes, tomadas, ar-condicionado e TV a partir de uma interface desktop.

O aplicativo não acessa diretamente a conta da Alexa. O caminho usado é:

```text
Dispositivos inteligentes -> Home Assistant -> Aplicativo Delphi
```

O Home Assistant funciona como central da casa. O Delphi conversa com ele pela API REST.

## Tecnologias

- Linguagem: Delphi/Object Pascal.
- Interface: FireMonkey (FMX).
- Arquitetura: MVC simplificado.
- Comunicação externa: HTTP REST.
- Formato de dados: JSON.
- Hub de automação: Home Assistant.

## Estrutura de Pastas

```text
AlexaHomeAssistant/
  AlexaHomeAssistant.dpr
  AlexaHomeAssistant.dproj
  README.md
  assets/
  docs/
    DOCUMENTACAO_TECNICA.md
  src/
    Config/
    Controllers/
    Models/
    Services/
    Views/
```

## Função de Cada Camada

### Models

Os Models representam os dados do sistema.

Arquivos principais:

- `src/Models/Models.AppSettings.pas`: guarda URL do Home Assistant, token e modo demonstração.
- `src/Models/Models.Device.pas`: representa um dispositivo da casa.

Exemplo de dispositivo:

```text
EntityId: light.sala_principal
Name: Luz principal
Kind: Luz
State: Ligado
Room: Sala
```

### Views

As Views são as telas do sistema.

Arquivos principais:

- `src/Views/Views.MainForm.pas`: tela principal com lista, filtros e ações.
- `src/Views/Views.SettingsForm.pas`: tela de configuração da URL, token e modo demonstração.

As telas são montadas por código Delphi. Isso significa que os componentes visuais, como botões e labels, são criados no método `BuildLayout`.

### Controllers

Os Controllers ficam entre a tela e as regras técnicas.

Arquivos principais:

- `src/Controllers/Controllers.DeviceController.pas`: carrega dispositivos e executa comandos.
- `src/Controllers/Controllers.SettingsController.pas`: carrega e salva configurações.

A View não chama diretamente a API do Home Assistant. Ela chama o Controller, e o Controller chama o Service.

### Services

Os Services fazem a comunicação com fontes externas ou simuladas.

Arquivos principais:

- `src/Services/Services.HomeAssistant.pas`: serviço real, usando HTTP.
- `src/Services/Services.MockHomeAssistant.pas`: serviço falso para demonstração.

Ambos implementam a interface `IHomeAssistantService`. Isso permite trocar o serviço real pelo mock sem alterar a tela.

### Config

A camada Config salva e carrega preferências locais.

Arquivo principal:

- `src/Config/Config.SettingsStore.pas`

As configurações são salvas em:

```text
%USERPROFILE%\.alexa-home-assistant\settings.json
```

## Fluxo do Sistema

```text
Usuário clica na tela
  -> View recebe o evento
  -> Controller decide o que fazer
  -> Service chama Home Assistant ou mock
  -> Model recebe os dados
  -> View redesenha a lista e os detalhes
```

## Fluxo de Inicialização

1. `AlexaHomeAssistant.dpr` inicia a aplicação.
2. `TMainForm` é criado.
3. `TMainForm.BuildLayout` monta a interface.
4. `TSettingsController.Load` carrega configurações do JSON local.
5. `TDeviceController` escolhe serviço real ou mock.
6. `RefreshDevices` carrega dispositivos e mostra na tela.

## Integração com Home Assistant

O arquivo `Services.HomeAssistant.pas` usa a API REST do Home Assistant.

Endpoints usados:

```text
GET /api/
GET /api/states
POST /api/services/{domain}/{service}
```

### Autenticação

Todas as chamadas reais enviam o cabeçalho:

```text
Authorization: Bearer SEU_TOKEN
Content-Type: application/json
```

O token deve ser criado no Home Assistant em:

```text
Perfil do usuário -> Long-Lived Access Tokens -> Create Token
```

## Como os Dispositivos São Identificados

O Home Assistant usa `entity_id`.

Exemplos:

```text
light.sala_principal
switch.tomada_escritorio
climate.ar_quarto
media_player.tv_sala
```

O texto antes do ponto define o tipo:

```text
light        -> Luz
switch       -> Tomada
climate      -> Ar-condicionado
media_player -> TV ou mídia
```

## Comandos Implementados

### Ligar

Usa:

```text
POST /api/services/{domain}/turn_on
```

Exemplo:

```json
{
  "entity_id": "light.sala_principal"
}
```

### Desligar

Usa:

```text
POST /api/services/{domain}/turn_off
```

Exemplo:

```json
{
  "entity_id": "switch.tomada_escritorio"
}
```

### Ajustar Temperatura

Usa:

```text
POST /api/services/climate/set_temperature
```

Exemplo:

```json
{
  "entity_id": "climate.ar_quarto",
  "temperature": 22
}
```

## Modo Demonstração

O modo demonstração usa `TMockHomeAssistantService`.

Ele cria dispositivos falsos:

```text
Luz principal
Tomada do escritório
Ar-condicionado do quarto
TV da sala
```

Esse modo é útil para:

- Testar a interface sem Home Assistant.
- Validar botões e filtros.
- Apresentar o sistema para outra pessoa.

## Arquivos Mais Importantes

### `AlexaHomeAssistant.dpr`

Entrada do sistema. Ele inicializa o FireMonkey e abre a tela principal.

### `Views.MainForm.pas`

Tela principal. Responsável por:

- Criar layout.
- Mostrar filtros.
- Listar dispositivos.
- Mostrar detalhes.
- Abrir configurações.
- Chamar ações de ligar, desligar e ajustar temperatura.

### `Views.SettingsForm.pas`

Tela de configuração. Responsável por:

- Receber URL do Home Assistant.
- Receber token.
- Ativar/desativar modo demonstração.

### `Services.HomeAssistant.pas`

Camada de integração real. Responsável por:

- Montar URLs.
- Enviar token.
- Ler JSON.
- Transformar JSON em `TDevice`.
- Executar comandos no Home Assistant.

### `Models.Device.pas`

Modelo de dispositivo. Responsável por:

- Guardar nome, estado, tipo e cômodo.
- Converter estado técnico para texto em português.
- Identificar o tipo do dispositivo pelo `entity_id`.

## Como Configurar para Uso Real

1. Abra o aplicativo.
2. Clique em `Configurações`.
3. Informe a URL do Home Assistant.
4. Informe o Long-Lived Access Token.
5. Desmarque `Usar dados de demonstração`.
6. Clique em `Salvar`.
7. Clique em `Atualizar dispositivos`.

## Cuidados de Segurança

- Não coloque token diretamente no código-fonte.
- Não envie o arquivo `settings.json` para outras pessoas.
- Se o token vazar, revogue no Home Assistant e crie outro.
- Use HTTPS se acessar o Home Assistant fora da rede local.

## Pontos de Evolução

Ideias para próximas versões:

- Agrupar por cômodo real vindo do Home Assistant.
- Controlar brilho e cor de luzes.
- Ajustar temperatura por campo editável, não apenas 22 graus fixos.
- Criar tela de favoritos.
- Adicionar WebSocket para atualização em tempo real.
- Criar logs de erro.
- Melhorar suporte a TVs com volume, play, pause e seleção de fonte.

## Resumo Para Leigos

O programa é dividido assim:

```text
Tela: mostra botões e informações.
Controller: decide o que fazer quando o usuário clica.
Service: conversa com o Home Assistant.
Model: guarda os dados dos dispositivos.
Config: salva URL e token.
```

Essa separação deixa o sistema mais fácil de entender, testar e modificar.
