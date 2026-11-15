# Telemedicina

Aplicação Ruby on Rails para gestão de Tele psicologia.

## Escopo atual
- autenticação de usuários
- cadastro de pacientes
- cadastro de profissionais
- agendamento de consultas
- cancelamento de consultas

## Stack
- Ruby
- Rails
- PostgreSQL
- Tailwind CSS
- Turbo / Stimulus
- Devise
- Pundit

## Setup

```bash
bundle install
bin/rails db:create
bin/rails db:migrate
bin/rails server
```

### Video em redes restritas

Em producao, configure credenciais do Cloudflare Realtime TURN no ambiente do
servidor. O token permanente nunca e enviado ao navegador; Rails troca esse
token por credenciais temporarias para cada entrada na sala.

```bash
CLOUDFLARE_TURN_KEY_ID=...
CLOUDFLARE_TURN_API_TOKEN=...
# Opcional; padrao de 2 horas, limitado entre 5 minutos e 48 horas.
TURN_CREDENTIAL_TTL_SECONDS=7200
```

Sem essas variaveis, a sala continua funcionando com STUN publico, mas exibe
um aviso de conectividade limitada para redes com CGNAT/NAT restritivo.

Os testes JavaScript da negociacao rodam sem dependencias npm:

```bash
node --test test/javascript/*.mjs
```

Depois de configurar o TURN, valide credenciais, candidato relay e transporte
de video sintético em duas pontas Chrome:

```bash
bin/check-video-relay
```

## Documentacao

- [Deploy na DigitalOcean e Render](docs/deploy-digitalocean.md)
- [Especificacao de requisitos atualizada](docs/especificacao-requisitos.md)
- [Decisao sobre TURN gerenciado](docs/adr/0003-turn-gerenciado-como-fallback.md)
- [Regras de codigo, rotas, i18n, componentes e testes](AGENTS.md)
