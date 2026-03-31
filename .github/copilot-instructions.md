# Telemedicina Rails - Instruções do repositório

Este projeto é uma aplicação Ruby on Rails para telemedicina.

## Objetivo atual do MVP
Focar primeiro em:
- cadastro e autenticação de usuários
- perfil de paciente
- perfil de profissional
- agendamento de consultas
- cancelamento/desmarcação de consultas

Não implementar videochamada agora, a menos que seja solicitado explicitamente.

## Stack
- Ruby on Rails
- PostgreSQL
- Tailwind CSS
- Turbo / Stimulus
- Devise para autenticação
- Pundit para autorização

## Convenções
- Preferir simplicidade e padrão Rails
- Usar `bin/rails` em vez de `rails`
- Evitar abstrações prematuras
- Controllers enxutos
- Regras de negócio em models, services ou policies quando fizer sentido
- Seguir REST sempre que possível
- Priorizar nomes claros em inglês no código
- Textos de interface podem ficar em pt-BR

## Modelagem atual esperada
- User
- PatientProfile
- ProfessionalProfile
- Appointment

## Regras de negócio
- Não permitir agendamento no passado
- Não permitir dois agendamentos para o mesmo profissional no mesmo horário
- Permitir cancelamento apenas de consultas agendadas
- Registrar `cancelled_at` e `cancellation_reason` ao cancelar

## Ao sugerir código
- Sempre considerar o contexto do projeto antes de criar novos arquivos
- Preferir editar arquivos existentes quando fizer sentido
- Não trocar a stack sem necessidade
- Não adicionar gems sem explicar o motivo
- Não gerar código morto ou não usado

## Testes
- Sempre que alterar regra de negócio, sugerir ou criar teste
- Priorizar testes de model e request/system conforme o caso

## Estilo
- Código direto e legível
- Métodos curtos
- Evitar comentários óbvios
- Manter consistência com padrões Rails