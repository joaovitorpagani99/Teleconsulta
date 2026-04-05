# Especificacao de Requisitos de Software

## Desenvolvimento de Sistema Web para Agendamento e Teleconsulta em Saude Mental

## 1. Introducao

### 1.1 Finalidade

Este documento tem como objetivo descrever detalhadamente os requisitos do sistema web de teleconsulta em saude mental, garantindo que o produto atenda as necessidades de pacientes e profissionais e sirva como referencia para desenvolvimento, validacao e testes.

O documento foi atualizado para refletir o sistema real atualmente implementado neste repositorio.

### 1.2 Escopo

O sistema permite que pacientes:

- realizem cadastro e autenticacao
- pesquisem profissionais da saude mental
- filtrem profissionais por criterios clinicos e comerciais
- visualizem perfis profissionais
- solicitem consultas
- acompanhem o status das consultas
- reagendem consultas
- cancelem consultas
- enviem e recebam mensagens em tempo real
- entrem em sala de video com o profissional

O sistema permite que profissionais:

- realizem cadastro e autenticacao
- mantenham perfil profissional
- acompanhem sua agenda
- aceitem ou cancelem solicitacoes de consulta
- visualizem historico de atendimentos
- enviem e recebam mensagens em tempo real
- entrem em sala de video associada a cada consulta

### 1.3 Definicoes, Acronomos e Abreviacoes

- Paciente: usuario que busca atendimento psicologico ou terapeutico
- Profissional: psicologo, terapeuta, psicoterapeuta ou profissional equivalente que atende na plataforma
- Consulta: encontro agendado entre paciente e profissional
- Solicitacao de consulta: consulta criada pelo paciente e aguardando aceite do profissional
- Historico de consultas: registro de consultas agendadas, canceladas e encerradas
- Mensagens: comunicacao textual entre paciente e profissional
- Sala de video: ambiente de videoconferencia associado a uma consulta
- CRP: Conselho Regional de Psicologia
- LGPD: Lei Geral de Protecao de Dados

### 1.4 Referencias

- Ruby on Rails 8
- Devise
- Turbo
- Stimulus
- PostgreSQL
- Solid Cable
- Solid Queue
- Solid Cache
- WebRTC

### 1.5 Visao Geral

Este documento esta organizado em:

- descricao geral do produto
- requisitos funcionais
- requisitos nao funcionais
- requisitos de performance
- atributos do sistema
- outros requisitos complementares

## 2. Descricao Geral

### 2.1 Perspectiva do Produto

O sistema e um aplicativo web acessivel via navegador, com modulos separados para paciente e profissional.

Observacao importante sobre a arquitetura real:

O documento original mencionava Node.js, React e Firebase. O sistema efetivamente implementado neste repositorio utiliza:

- Ruby 3.3
- Rails 8.1
- PostgreSQL
- Devise para autenticacao
- Turbo e Stimulus para interacoes dinamicas
- Tailwind CSS para interface
- Action Cable e Solid Cable para atualizacao em tempo real
- WebRTC para sala de video

### 2.2 Funcoes do Produto

- cadastro e login de usuarios
- gestao de perfil de paciente
- gestao de perfil de profissional
- busca e filtro de profissionais
- visualizacao de perfil profissional
- agendamento de consultas
- aceite ou cancelamento da consulta pelo profissional
- reagendamento e cancelamento
- historico de consultas
- chat em tempo real entre paciente e profissional
- sala de video vinculada a consulta
- disponibilidade baseada em agenda recorrente do profissional e bloqueios de horario

### 2.3 Caracteristicas do Usuario

#### Pacientes

- devem conseguir localizar profissionais adequados ao seu contexto
- devem conseguir solicitar consultas apenas em horarios disponiveis
- devem acompanhar o status da consulta
- devem conseguir reagendar ou cancelar consultas
- devem conseguir conversar com o profissional via chat
- devem conseguir acessar a sala de video vinculada a consulta

#### Profissionais

- devem conseguir manter dados profissionais e valor da sessao
- devem receber solicitacoes de consulta
- devem aceitar ou cancelar consultas
- devem acompanhar sua agenda e historico
- devem conversar com pacientes via chat
- devem acessar a sala de video da consulta

### 2.4 Restricoes

- apenas usuarios autenticados acessam areas privadas
- apenas profissionais cadastrados como tais podem acessar a area profissional
- apenas pacientes cadastrados como tais podem acessar a area do paciente
- consultas nao podem conflitar com outra consulta ativa do mesmo profissional
- consultas nao podem ser criadas em horario bloqueado ou indisponivel
- conversas so podem existir entre paciente e profissional que possuam relacao de consulta
- a sala de video deve ser exclusiva por consulta

## 3. Requisitos Especificos

### 3.1 Requisitos Funcionais

#### ID: RF-01
Nome: Cadastro de Usuario

Descricao:
O sistema deve permitir que pacientes e profissionais realizem cadastro.

Entradas:
Nome, e-mail, senha, tipo de usuario.

Processamento:
O sistema valida e-mail unico, cria a conta e cria o perfil correspondente.

Saidas:
Mensagem de sucesso ou erro de validacao.

Critérios de Aceitacao:

- o usuario consegue criar conta como paciente ou profissional
- o sistema impede e-mail duplicado
- o perfil associado e criado corretamente

Status atual:
Implementado parcialmente.

Ja existe:

- cadastro com Devise
- fluxo separado por papel
- criacao de perfil associado

Ainda falta:

- confirmacao por e-mail
- validacao externa de documento profissional

Prioridade: Alta
Dependencias: Nenhuma

#### ID: RF-02
Nome: Login de Usuario

Descricao:
O sistema deve permitir login para acesso as funcionalidades privadas.

Entradas:
E-mail e senha.

Processamento:
O sistema valida as credenciais e redireciona conforme o papel do usuario.

Saidas:
Autenticacao concluida ou mensagem de erro.

Critérios de Aceitacao:

- o usuario autenticado acessa sua area correta
- usuarios nao autenticados sao redirecionados para login
- existe recuperacao de senha via Devise

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-01

#### ID: RF-03
Nome: Gestao de Perfil do Paciente

Descricao:
O sistema deve permitir que o paciente visualize e edite seus dados de perfil.

Entradas:
Nome, e-mail, telefone, bio, localizacao e necessidades relacionadas ao cuidado.

Processamento:
O sistema persiste os dados no usuario e no perfil do paciente.

Saidas:
Mensagem de sucesso ou erro de validacao.

Critérios de Aceitacao:

- o paciente consegue visualizar seu perfil
- o paciente consegue editar seus dados
- os dados persistem corretamente

Status atual:
Implementado.

Prioridade: Media
Dependencias: RF-01, RF-02

#### ID: RF-04
Nome: Gestao de Perfil do Profissional

Descricao:
O sistema deve permitir que o profissional visualize e edite seus dados de perfil.

Entradas:
Nome, e-mail, telefone, bio, localizacao, CRP, genero, especialidades, publicos atendidos e valor da consulta.

Processamento:
O sistema persiste os dados do usuario e do perfil profissional.

Saidas:
Mensagem de sucesso ou erro de validacao.

Critérios de Aceitacao:

- o profissional consegue visualizar seu perfil
- o profissional consegue editar seus dados
- os dados ficam disponiveis para busca e visualizacao publica

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-01, RF-02

#### ID: RF-05
Nome: Busca e Filtro de Profissionais

Descricao:
O sistema deve permitir que pacientes encontrem profissionais por busca textual e filtros.

Entradas:
Nome, especialidade, bio, publico atendido, genero e faixa de preco.

Processamento:
O sistema executa busca e filtros dinamicos sobre os profissionais publicados.

Saidas:
Lista filtrada de profissionais.

Critérios de Aceitacao:

- o paciente consegue pesquisar profissionais
- os filtros sao aplicados sem recarregar a pagina inteira
- o sistema informa quando nao ha resultados

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-02

#### ID: RF-06
Nome: Visualizacao de Perfil Profissional

Descricao:
O sistema deve permitir que o paciente visualize uma pagina detalhada do profissional.

Entradas:
Selecao de um profissional listado.

Processamento:
O sistema apresenta dados profissionais, especialidades, valor e CTA para agendamento.

Saidas:
Tela de perfil profissional.

Critérios de Aceitacao:

- o paciente consegue abrir o perfil a partir da listagem
- o perfil mostra dados clinicos e comerciais relevantes
- o paciente consegue iniciar o fluxo de agendamento

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-05

#### ID: RF-07
Nome: Agendamento de Consulta

Descricao:
O sistema deve permitir que pacientes solicitem consultas com profissionais.

Entradas:
Profissional, data, horario e modalidade.

Processamento:
O sistema verifica disponibilidade com base nas regras de agenda do profissional, bloqueios e conflitos de horario.

Saidas:
Solicitacao de consulta criada.

Critérios de Aceitacao:

- o paciente so consegue agendar em horario disponivel
- o sistema bloqueia conflito de horario
- a consulta e criada com status de aguardando confirmacao
- paciente e profissional visualizam a consulta em seus paineis

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-01, RF-02, RF-05, RF-06

#### ID: RF-08
Nome: Aceite ou Cancelamento da Consulta pelo Profissional

Descricao:
O profissional deve poder aceitar ou cancelar uma solicitacao recebida.

Entradas:
Acao do profissional sobre a consulta.

Processamento:
O sistema altera o status da consulta e atualiza a visualizacao para ambos os lados.

Saidas:
Consulta marcada como confirmada ou cancelada.

Critérios de Aceitacao:

- o profissional consegue aceitar consulta pendente
- o profissional consegue cancelar consulta
- o paciente visualiza a mudanca de status

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-07

#### ID: RF-09
Nome: Reagendamento de Consulta

Descricao:
O paciente deve conseguir solicitar reagendamento de consulta.

Entradas:
Nova data, novo horario e modalidade.

Processamento:
O sistema recalcula a disponibilidade e atualiza a consulta.

Saidas:
Consulta atualizada e devolvida para aguardando confirmacao.

Critérios de Aceitacao:

- o paciente consegue reagendar consulta nao cancelada
- a nova data respeita disponibilidade real
- o reagendamento volta a depender do aceite do profissional

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-07

#### ID: RF-10
Nome: Cancelamento de Consulta

Descricao:
Paciente e profissional devem conseguir cancelar consultas.

Entradas:
Acao de cancelamento.

Processamento:
O sistema registra status cancelado e data do cancelamento.

Saidas:
Consulta cancelada e mantida no historico.

Critérios de Aceitacao:

- o paciente consegue cancelar consulta
- o profissional consegue cancelar consulta
- consultas canceladas continuam visiveis no historico

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-07

#### ID: RF-11
Nome: Historico de Consultas

Descricao:
O sistema deve permitir visualizacao de consultas ativas, recorrencia futura e historico.

Entradas:
Acesso a area de consultas.

Processamento:
O sistema organiza consultas por abas e status.

Saidas:
Listagens de proximas sessoes, recorrencia e historico.

Critérios de Aceitacao:

- paciente visualiza proximas sessoes, recorrencia e historico
- profissional visualiza proximas sessoes, recorrencia e historico
- consultas canceladas continuam acessiveis

Status atual:
Implementado parcialmente.

Ja existe:

- abas de proximas sessoes, recorrencia e historico
- detalhe da consulta
- historico cancelado

Ainda falta:

- implementacao completa da recorrencia
- filtros por periodo

Prioridade: Media
Dependencias: RF-07, RF-08, RF-10

#### ID: RF-12
Nome: Chat entre Paciente e Profissional

Descricao:
O sistema deve permitir troca de mensagens entre paciente e profissional.

Entradas:
Mensagem textual enviada por um dos participantes.

Processamento:
O sistema persiste a mensagem, atualiza a conversa em tempo real e controla leitura.

Saidas:
Mensagem exibida na thread e atualizacao da lista de conversas.

Critérios de Aceitacao:

- apenas pares com relacao de consulta podem conversar
- mensagens sao persistidas
- a conversa atualiza em tempo real
- mensagens nao lidas aparecem com indicador visual
- conversas mais recentes sobem para o topo da lista

Status atual:
Implementado.

Prioridade: Alta
Dependencias: RF-07

#### ID: RF-13
Nome: Sala de Videoconferencia

Descricao:
O sistema deve permitir que paciente e profissional entrem em uma sala de video vinculada a consulta.

Entradas:
Acao de entrar na sala de video.

Processamento:
O sistema valida se o usuario participa da consulta, isola a sala por consulta e estabelece conexao de video usando WebRTC e Action Cable para sinalizacao.

Saidas:
Sala de video com preview local, video remoto e controles de audio e video.

Critérios de Aceitacao:

- cada consulta possui sua propria sala
- somente os dois participantes da consulta podem entrar
- paciente e profissional conseguem acessar a sala a partir da consulta
- a sala permite ativar ou desativar camera e microfone
- os participantes podem entrar mesmo fora do horario da consulta para teste

Status atual:
Implementado parcialmente.

Ja existe:

- sala vinculada por consulta
- controle de participante
- sinalizacao em tempo real
- UI completa da sala
- acesso por paciente e profissional

Ainda falta para producao robusta:

- servidor TURN
- observabilidade da conexao
- endurecimento para redes restritas

Prioridade: Alta
Dependencias: RF-07

#### ID: RF-14
Nome: Agenda Recorrente do Profissional

Descricao:
O sistema deve permitir configurar regras de disponibilidade do profissional.

Entradas:
Dia da semana, horario inicial, horario final, duracao da sessao, intervalo, almoco e bloqueios.

Processamento:
O sistema calcula dinamicamente os slots livres.

Saidas:
Disponibilidade para agendamento.

Critérios de Aceitacao:

- o sistema gera horarios com base em regra recorrente
- o sistema remove almoco, bloqueios e conflitos
- o sistema impede sobreposicao de consultas

Status atual:
Implementado parcialmente.

Ja existe:

- modelagem de agenda recorrente
- bloqueios de horario
- calculo de disponibilidade

Ainda falta:

- tela administrativa para o profissional configurar sua agenda

Prioridade: Alta
Dependencias: RF-07

### 3.2 Requisitos de Performance

#### ID: RP-01
Nome: Tempo de Resposta das Paginas Principais

Descricao:
Paginas principais devem responder rapidamente para manter boa experiencia de uso.

Meta:

- resposta do servidor preferencialmente abaixo de 500 ms em operacoes comuns
- carregamento percebido das principais telas abaixo de 2 segundos em conexao adequada

Observacao:
Esta meta depende de infraestrutura, cache, banco e otimizacoes futuras de producao.

#### ID: RP-02
Nome: Atualizacao em Tempo Real

Descricao:
Mensagens e sinalizacao da sala de video devem propagar eventos em tempo real.

Meta:

- eventos de chat e sala devem aparecer em poucos segundos
- a lista de conversas deve atualizar sem recarregar a pagina

### 3.3 Atributos do Sistema de Software

#### 3.3.1 Restricoes do Design

- o sistema deve seguir convencoes do Ruby on Rails
- interacoes dinamicas devem priorizar Turbo e Stimulus
- a modelagem deve permanecer simples e incremental
- regras de negocio mais densas podem ser organizadas com Interactor

#### 3.3.2 Interfaces

##### Interface de Usuario

- area do paciente
- area do profissional
- telas responsivas para desktop e mobile
- sidebar de navegacao
- tabs reutilizaveis
- drawers reutilizaveis para filtros

##### Interfaces de Hardware

- camera e microfone para sala de video

##### Interfaces de Software

- Devise para autenticacao
- Ransack para busca e filtros
- Action Cable e Solid Cable para realtime
- WebRTC para videoconferencia

##### Interfaces de Comunicacao

- HTTP/HTTPS para aplicacao web
- WebSocket para recursos em tempo real

#### 3.3.3 Componentes Comprados

- bibliotecas open source do ecossistema Rails
- Figma como referencia de design das telas

#### 3.3.4 Observacoes Legais, de Direitos Autorais etc

- dados de saude e comunicacao devem seguir LGPD
- o sistema deve limitar acesso a informacoes apenas aos participantes autorizados

#### 3.3.5 Padroes Aplicaveis

- boas praticas de acessibilidade web
- boas praticas de seguranca para autenticacao e transporte de dados
- conformidade com protecao de dados pessoais

### 3.4 Outros Requisitos

#### 3.4.1 Requisitos de Usabilidade

- o fluxo de agendamento deve ser simples e intuitivo
- o sistema deve deixar claro o status da consulta
- o paciente deve conseguir localizar rapidamente profissionais adequados
- a sala de video deve ter controles evidentes de camera, microfone e saida

#### 3.4.2 Requisitos de Confiabilidade

- o sistema deve impedir conflito de agendamento para o mesmo profissional
- o sistema deve manter historico de consultas canceladas
- mensagens devem ser persistidas sem perder a ordenacao da conversa
- a sala de video deve ser isolada por consulta

#### 3.4.3 Suportabilidade

- nomes de entidades devem permanecer consistentes com o dominio
- alteracoes devem considerar rotas, models, controllers, views e testes
- toda mudanca relevante deve ser coberta por teste automatizado

#### 3.4.4 Requisitos de Sistema de Ajuda e de Documentacao de Usuario On-line

- mensagens de interface devem orientar paciente e profissional sobre status da consulta
- estados vazios devem explicar proximo passo

#### 3.4.5 Requisitos de Licenciamento

- dependencias externas utilizadas devem respeitar suas respectivas licencas open source

## 4. Requisitos Nao Funcionais

#### ID: RNF-01
Nome: Seguranca de Dados

Descricao:
O sistema deve armazenar dados de autenticacao e dados sensiveis com mecanismos adequados de seguranca.

Critérios de Aceitacao:

- senhas armazenadas de forma criptografada
- areas privadas protegidas por autenticacao
- usuarios sem permissao nao acessam consultas, mensagens ou sala de video de terceiros

Status atual:
Implementado parcialmente.

#### ID: RNF-02
Nome: Compatibilidade com Dispositivos Moveis

Descricao:
O sistema deve ser responsivo em diferentes resolucoes.

Critérios de Aceitacao:

- telas principais funcionam em desktop e mobile
- navegacao lateral possui comportamento adaptado

Status atual:
Implementado parcialmente.

#### ID: RNF-03
Nome: Compatibilidade com Navegadores

Descricao:
O sistema deve funcionar nos principais navegadores modernos.

Critérios de Aceitacao:

- suporte minimo a Chrome, Firefox, Edge e Safari modernos
- sala de video deve utilizar APIs compativeis com navegadores modernos

Status atual:
Parcialmente implementado, ainda dependente de testes cross-browser reais.

#### ID: RNF-04
Nome: Escalabilidade

Descricao:
O sistema deve suportar crescimento do numero de usuarios e eventos em tempo real.

Critérios de Aceitacao:

- arquitetura deve permitir escalar aplicacao web, banco e componentes realtime
- canais de mensagens e video devem suportar separacao por sala

Status atual:
Implementado parcialmente, com base preparada em Solid Cable e PostgreSQL.

#### ID: RNF-05
Nome: Disponibilidade

Descricao:
O sistema deve estar disponivel com alta confiabilidade em ambiente de producao.

Critérios de Aceitacao:

- monitoramento e logs devem permitir identificar falhas
- infraestrutura deve suportar operacao continua

Status atual:
Dependente de deploy, observabilidade e configuracoes de producao.

## 5. Estado Atual do Sistema

### 5.1 Implementado

- autenticacao
- perfil de paciente
- perfil de profissional
- busca e filtro de profissionais
- visualizacao de perfil profissional
- solicitacao de consulta
- aceite de consulta pelo profissional
- reagendamento
- cancelamento
- historico
- chat em tempo real
- sala de video por consulta
- disponibilidade baseada em agenda recorrente

### 5.2 Parcialmente Implementado

- cadastro com validacao profissional completa
- confirmacao por e-mail
- recorrencia funcional de consultas
- configuracao de agenda pelo profissional via interface
- robustez de producao para videoconferencia

### 5.3 Pendente

- notificacoes por e-mail ou SMS
- confirmacao de cadastro por e-mail
- filtros avancados de historico
- TURN para video em redes restritas
- recorrencia real de consultas

## 6. Conclusao

O sistema atualmente ja atende o nucleo do produto para descoberta de profissionais, agendamento, aceite profissional, acompanhamento de consultas, mensageria em tempo real e entrada em sala de video. A modelagem atual e compativel com evolucao para producao, desde que sejam concluidos os itens de endurecimento operacional, notificacoes, configuracao de agenda em tela e infraestrutura robusta para videoconferencia.
