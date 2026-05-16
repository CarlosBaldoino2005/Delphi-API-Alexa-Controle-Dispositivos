# Alexa Home Assistant

Aplicativo Delphi FireMonkey para controlar dispositivos residenciais expostos pelo Home Assistant.

## Recursos

- Interface desktop em FMX com dashboard, filtros e painel de detalhes.
- Estrutura MVC com Models, Controllers, Services, Views e Config separados.
- Integração REST com Home Assistant usando Long-Lived Access Token.
- Modo de demonstração para testar a interface sem conexão real.
- Suporte inicial para `light`, `switch`, `climate` e `media_player`.

## Configuração

1. Abra `AlexaHomeAssistant.dproj` no Delphi.
2. Execute o projeto.
3. Clique em `Configurações`.
4. Informe a URL do Home Assistant, por exemplo `http://homeassistant.local:8123`.
5. Informe um Long-Lived Access Token criado no perfil do usuário do Home Assistant.
6. Desmarque `Usar dados de demonstração` para usar a integração real.

As configurações são salvas em `%USERPROFILE%\.alexa-home-assistant\settings.json`.

## Arquitetura

- `src/Models`: tipos de domínio e configurações.
- `src/Services`: cliente Home Assistant real e serviço mock.
- `src/Controllers`: coordenação entre UI, configurações e serviços.
- `src/Views`: telas FireMonkey.
- `src/Config`: persistência local de configurações.
