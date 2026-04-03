# Especificacao de Requisitos de Software

## Sistema Web para Agendamento e Teleconsulta em Saude Mental

## 1. Introducao

### 1.1 Finalidade

Este documento descreve os requisitos funcionais e nao funcionais do sistema de telepsicologia em desenvolvimento neste repositorio. Ele foi atualizado para refletir o estado atual da aplicacao implementada em Ruby on Rails.

### 1.2 Escopo

O sistema permite que pacientes encontrem profissionais de saude mental, realizem cadastro e autenticacao, solicitem consultas, acompanhem o status dessas solicitacoes, reagendem ou cancelem consultas, e que profissionais aceitem ou cancelem solicitacoes recebidas.

Recursos de chat e videoconferencia ainda fazem parte do escopo do produto, mas nao estao implementados nesta fase.

### 1.3 Definicoes

- Paciente: usuario que busca atendimento
- Profissional: psicologo, terapeuta ou psicoterapeuta que atende na plataforma
- Consulta: sessao agendada entre paciente e profissional
- Solicitacao de consulta: consulta criada pelo paciente e aguardando aceite do profissional
- Historico de consultas: consultas ativas e canceladas registradas no sistema

### 1.4 Stack real do projeto

O documento original mencionava Node.js, React e Firebase. O sistema real deste repositorio utiliza:

- Ruby 3.3
- Rails 8
- PostgreSQL
- Devise para autenticacao
- Turbo e Stimulus para interacoes web
- Tailwind CSS para interface
- Pundit como dependencia prevista para autorizacao
- Interactor para orquestracao de regras de negocio de consulta

## 2. Descricao Geral

### 2.1 Perspectiva do produto

O sistema e um web app acessivel via navegador, com areas separadas para paciente e profissional.

### 2.2 Funcoes do produto

- cadastro e login de usuarios
- criacao de perfil de paciente
- criacao de perfil de profissional
- busca e filtro de profissionais
- visualizacao de perfil profissional
- solicitacao de consulta
- aceite ou cancelamento da solicitacao pelo profissional
- reagendamento de consulta
- cancelamento de consulta
- historico de consultas

### 2.3 Caracteristicas dos usuarios

- Pacientes:
  - cadastram conta
  - pesquisam profissionais
  - solicitam consultas
  - acompanham status das consultas
  - reagendam e cancelam consultas

- Profissionais:
  - cadastram conta com dados profissionais
  - configuram agenda recorrente e bloqueios de horario
  - recebem solicitacoes
  - aceitam ou cancelam consultas
  - acompanham a propria agenda

### 2.4 Restricoes atuais

- apenas usuarios autenticados acessam areas privadas
- apenas pacientes acessam a area do paciente
- apenas profissionais acessam a area do profissional
- consultas usam disponibilidade baseada em agenda e bloqueios reais
- horarios em conflito nao podem ser reservados

## 3. Requisitos Funcionais

### RF-01 Cadastro de usuario

Descricao:
O sistema deve permitir cadastro de paciente e profissional.

Status atual:
Implementado parcialmente.

Ja existe:
- cadastro com Devise
- fluxo multi-etapas
- separacao por papel `patient` e `professional`
- criacao de perfil associado

Ainda falta:
- confirmacao por e-mail
- politica explicita de senha com regra de letras e numeros
- validacao operacional externa do profissional

### RF-02 Login de usuario

Descricao:
O sistema deve permitir autenticacao para acesso as funcionalidades privadas.

Status atual:
Implementado parcialmente.

Ja existe:
- login com Devise
- logout
- recuperacao de senha via Devise
- redirecionamento por area do usuario

Ainda falta:
- endurecimento de mensagens e fluxos de seguranca adicionais

### RF-03 Agendamento de consulta

Descricao:
O sistema deve permitir que pacientes solicitem consultas com profissionais.

Status atual:
Implementado.

Ja existe:
- busca de profissionais
- visualizacao do perfil profissional
- selecao de data, horario e modalidade
- validacao de disponibilidade
- criacao da consulta
- bloqueio de conflitos
- visualizacao no painel do paciente
- visualizacao no painel do profissional

Observacao importante:
Hoje a consulta nasce como `pending_acceptance`, ou seja, como solicitacao aguardando confirmacao do profissional.

### RF-04 Aprovacao ou recusa de consulta pelo profissional

Descricao:
O profissional deve poder aceitar ou cancelar uma solicitacao.

Status atual:
Implementado.

Ja existe:
- listagem de consultas do profissional
- detalhe da consulta na area profissional
- acao de aceitar
- acao de cancelar
- atualizacao do status para o paciente

### RF-05 Historico de consultas

Descricao:
Pacientes e profissionais devem visualizar consultas passadas, ativas e canceladas.

Status atual:
Implementado parcialmente.

Ja existe:
- historico na area do paciente
- separacao entre consultas aguardando confirmacao, confirmadas e canceladas
- detalhe da consulta
- historico na area do profissional

Ainda falta:
- filtros por periodo
- filtros por paciente ou profissional
- politica formal de retencao por 1 ano

### RF-06 Reagendamento de consulta

Descricao:
Pacientes devem conseguir reagendar uma consulta.

Status atual:
Implementado.

Ja existe:
- tela de reagendamento
- recalculo de disponibilidade
- reaproveitamento do fluxo de agendamento
- solicitacao de reagendamento volta para `pending_acceptance`

### RF-07 Cancelamento de consulta

Descricao:
Pacientes e profissionais devem conseguir cancelar consultas.

Status atual:
Implementado.

Ja existe:
- cancelamento pelo paciente
- cancelamento pelo profissional
- manutencao no historico
- marcacao de `cancelled_at`

### RF-08 Busca e filtro de profissionais

Descricao:
Pacientes devem conseguir localizar profissionais por criterios relevantes.

Status atual:
Implementado.

Ja existe:
- busca textual
- filtro por especialidade
- filtro por publico atendido
- filtro por genero
- filtro por faixa de preco
- atualizacao da listagem com Turbo

### RF-09 Agenda recorrente do profissional

Descricao:
O sistema deve permitir definir disponibilidade recorrente.

Status atual:
Implementado no dominio, ainda nao implementado em tela de configuracao.

Ja existe:
- `ProfessionalSchedule`
- `ProfessionalTimeOff`
- geracao dinamica de slots
- intervalo entre sessoes
- pausa de almoco
- bloqueio por folga ou indisponibilidade

Ainda falta:
- interface para o profissional editar a propria agenda pela aplicacao

### RF-10 Chat entre paciente e profissional

Descricao:
O sistema deve permitir troca de mensagens entre paciente e profissional.

Status atual:
Nao implementado.

Planejado:
- conversa vinculada a consulta ou relacao paciente-profissional
- mensagens persistidas
- atualizacao em tempo real
- restricao por permissao

### RF-11 Videoconferencia

Descricao:
O sistema deve permitir consulta por video.

Status atual:
Nao implementado.

Planejado:
- geracao de link seguro
- liberacao por horario da consulta
- acesso para paciente e profissional
- controles basicos de sessao

## 4. Requisitos Nao Funcionais

### RNF-01 Desempenho

Objetivo:
- paginas principais com boa resposta
- listagens filtradas com atualizacao rapida

Status:
Parcialmente atendido.

Ja existe:
- filtros com Turbo
- consultas SQL objetivas
- cobertura de testes para comportamentos centrais

Ainda falta:
- metas mensuradas de performance em ambiente produtivo
- observabilidade e monitoramento

### RNF-02 Seguranca

Status:
Parcialmente atendido.

Ja existe:
- autenticacao com Devise
- senha criptografada
- isolamento por area de usuario
- validacao de acesso por namespace
- validacao de conflito de agenda

Ainda falta:
- confirmacao por e-mail
- 2FA, se for requisito obrigatorio
- politica LGPD documentada
- auditoria de acessos sensiveis

### RNF-03 Disponibilidade

Status:
Nao fechado neste repositorio.

Ainda falta:
- estrategia de deploy
- monitoramento
- redundancia
- SLO e SLA

### RNF-04 Escalabilidade

Status:
Parcial.

Ja existe:
- modelagem relacional consistente
- separacao de regras de negocio em interactors onde necessario

Ainda falta:
- estrategia de fila, cache, particionamento e observabilidade

### RNF-05 Compatibilidade com dispositivos moveis

Status:
Parcialmente atendido.

Ja existe:
- layout responsivo nas principais telas implementadas

Ainda falta:
- bateria formal de testes mobile

### RNF-06 Compatibilidade com navegadores

Status:
Nao validado formalmente.

Ja existe:
- interface web padrao em Rails + Hotwire

Ainda falta:
- testes cross-browser

## 5. Modelagem Atual do Dominio

### Entidades implementadas

- `User`
- `Patient`
- `Professional`
- `Appointment`
- `ProfessionalSchedule`
- `ProfessionalTimeOff`

### Regras de negocio ja implementadas

- usuario possui papel `patient` ou `professional`
- paciente e profissional possuem areas separadas
- horario precisa estar dentro da agenda do profissional
- horario nao pode cair em pausa de almoco
- horario nao pode cair em bloqueio
- horario nao pode conflitar com outra consulta ativa
- consultas podem estar:
  - `pending_acceptance`
  - `scheduled`
  - `cancelled`

## 6. Estado Atual por Modulo

### Modulo Paciente

Implementado:
- autenticacao
- dashboard
- listagem e filtro de profissionais
- visualizacao de perfil profissional
- solicitacao de consulta
- reagendamento
- cancelamento
- historico e detalhe de consulta

Pendente:
- chat
- videoconferencia
- notificacoes reais por e-mail ou SMS

### Modulo Profissional

Implementado:
- autenticacao
- dashboard
- agenda com consultas
- detalhe da consulta
- aceite de solicitacoes
- cancelamento de consultas

Pendente:
- tela de configuracao da agenda semanal
- tela de bloqueios e folgas
- chat
- videoconferencia

## 7. Roadmap Imediato

### Proximo bloco recomendado

1. Configuracao da agenda pelo profissional
2. Chat entre paciente e profissional
3. Sala de videoconferencia
4. Notificacoes
5. Politicas de autorizacao com Pundit nas regras finais

## 8. Observacoes

- O sistema atual esta alinhado com os requisitos centrais de MVP evoluido do produto: autenticacao, perfis, agendamento, aceite do profissional, reagendamento, cancelamento e historico.
- O documento original precisava ser ajustado para a stack real do projeto.
- Chat e videoconferencia continuam no escopo e devem ser adicionados nas proximas iteracoes.
