# Project Map

## Objetivo atual

Manter o MVP de telemedicina com:

1. autenticacao
2. perfis de paciente e profissional
3. agendamento de consultas
4. cancelamento de consultas

## Convencoes locais

- Verificar se ja existe implementacao parecida antes de criar codigo.
- Respeitar convencoes do Rails.
- Evitar refatoracoes grandes sem necessidade.
- Fazer mudancas pequenas e incrementais.
- Sempre considerar impacto em rotas, models, controllers, views e testes.
- Preferir Turbo/Stimulus a JS complexo.

## Modelos centrais

- `User`
  - Devise
  - `role`: `patient` ou `professional`
  - `has_one :patient`
  - `has_one :professional`
- `Patient`
  - perfil do paciente
- `Professional`
  - perfil profissional, especialidades, publico, agenda, valor
- `Appointment`
  - `session_mode`: `video_call`, `phone_call`
  - `status`: `scheduled`, `cancelled`, `pending_acceptance`
  - bloqueia conflito de horario para profissional
- `Conversation` / `Message`
  - mensagens entre paciente e profissional ligadas ao contexto das consultas

## Rotas importantes

- `root` -> `home#index`
- Devise:
  - `new_user_session_path`
  - `new_user_registration_path`
  - `account_users_registration_path`
  - `profile_users_registration_path`
- Paciente:
  - `/app/paciente`
  - profissionais, consultas, mensagens, perfil
- Profissional:
  - `/app/profissional`
  - consultas, mensagens, perfil

## Autenticacao e cadastro

- Login e unico. Nao separar botao de paciente e profissional na tela de entrada.
- `ApplicationController#after_sign_in_path_for` redireciona automaticamente pelo `role`.
- Cadastro usa duas etapas em `Users::RegistrationsController`:
  - `account`: nome, email, senha
  - `profile`: dados especificos de paciente ou profissional

## Consultas

- Paciente agenda a partir do perfil do profissional.
- Profissional pode aceitar ou cancelar.
- Cancelamento deve manter historico visivel na listagem.
- Sala de video existe apenas para consultas de video e nao canceladas.

## Mensagens

- Existe interface para paciente e profissional.
- Priorizar componentes reutilizaveis e Turbo/Stimulus.
- Ao mexer na lista, preservar ordenacao por conversa mais recente e sinais de nao lida, se existirem.

## Video

- View compartilhada em `app/views/shared/video_rooms/_room.html.erb`
- Canal: `app/channels/video_room_channel.rb`
- Controller JS: `app/javascript/controllers/video_room_controller.js`
- Controller Rails:
  - `PatientArea::VideoRoomsController`
  - `ProfessionalArea::VideoRoomsController`

## Seeds e demo

- `db/seeds.rb` cria profissionais demo de forma idempotente.
- Cada profissional seeded recebe agenda padrao de segunda a sexta.
- Em producao demo, isso ajuda a testar agendamento rapidamente.
