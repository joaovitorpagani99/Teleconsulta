# Analise de video, audio e hospedagem na Render

> A decisao de operar somente com STUN foi superada pela
> [ADR 0003](adr/0003-turn-gerenciado-como-fallback.md). O WebRTC continua
> P2P, mas agora usa TURN gerenciado como fallback quando a rede direta falha.

Data da verificacao: 2026-08-06.

## Resumo executivo

O desenho atual e o mais adequado para o MVP 1:1 sem contratar uma
plataforma de video:

- Rails e Action Cable, hospedados na Render, fazem somente autenticacao,
  autorizacao e sinalizacao (`ready`, SDP e candidatos ICE);
- os navegadores capturam camera e microfone com `getUserMedia()`;
- audio e video trafegam diretamente entre paciente e profissional por
  WebRTC P2P, com criptografia obrigatoria do transporte;
- STUN ajuda a descobrir uma rota direta e nao retransmite a midia;
- a chamada nao e gravada.

Isso evita custo de um SaaS de video e quase elimina o consumo de banda de
midia na Render. A limitacao consciente e que, sem TURN, algumas combinacoes
de NAT, CGNAT, VPN e firewall nao conseguem criar uma rota P2P. Nao ha uma
porcentagem universal defensavel para essa falha; ela precisa ser medida com
os usuarios e redes reais do produto.

Uma aplicacao de demonstracao pode usar o Web Service gratuito da Render. Um
sistema duravel inteiramente gratuito na Render, entretanto, nao e possivel:
o PostgreSQL gratuito expira 30 dias depois da criacao. A propria Render
declara que instancias gratuitas servem para experimentar a plataforma, nao
para producao.

## Arquitetura atual encontrada

```text
Paciente                         Render                          Profissional
camera/microfone   -- SDP/ICE --> Rails + Action Cable <-- SDP/ICE -- camera/microfone
       |                                                        |
       +============ WebRTC P2P (audio/video cifrados) =========+
```

Evidencias no repositorio:

- `app/javascript/controllers/video_room_controller.js` configura somente
  STUN publico, captura audio/video, implementa negociacao WebRTC e envia a
  sinalizacao pelo Action Cable.
- `app/channels/video_room_channel.rb` aceita apenas `ready`, `offer`,
  `answer` e `ice_candidate`, e rejeita usuarios que nao participam da
  consulta.
- `app/channels/application_cable/connection.rb` autentica o WebSocket pela
  sessao do Devise/Warden.
- `config/cable.yml` usa Solid Cable e PostgreSQL.
- `app/views/shared/video_rooms/_room.html.erb` tem preview local, video
  remoto e controles de camera, microfone e saida.
- `docs/adr/0002-volta-para-webrtc-p2p.md` e a decisao arquitetural vigente. A
  ADR 0001, de relay por WebSocket, esta superada.

O WebRTC nao define um protocolo de sinalizacao; usar WebSocket/Action Cable
para essa troca e coerente com o padrao. Camera e microfone exigem contexto
seguro (HTTPS) e permissao explicita do usuario. Fontes:
[W3C WebRTC](https://www.w3.org/TR/webrtc/),
[W3C Media Capture and Streams](https://www.w3.org/TR/mediacapture-streams/),
[Rails Action Cable](https://guides.rubyonrails.org/action_cable_overview.html)
e [RFC 8827](https://www.rfc-editor.org/rfc/rfc8827.html).

## O que STUN e TURN resolvem

STUN informa ao navegador o endereco atribuido pelo NAT; nao carrega o audio
ou o video. TURN e o relay usado quando ICE nao encontra um caminho direto.
Fontes normativas: [RFC 8489 (STUN)](https://www.rfc-editor.org/rfc/rfc8489.html),
[RFC 8445 (ICE)](https://www.rfc-editor.org/rfc/rfc8445.html) e
[RFC 8656 (TURN)](https://www.rfc-editor.org/rfc/rfc8656.html).

O projeto usa `stun.l.google.com` e `stun1.l.google.com`. Esse servico nao
cobra do projeto e nao retransmite a consulta, mas e uma dependencia externa
sem SLA contratado. Ele tambem recebe metadados de rede, como o IP de origem,
o que deve ser considerado no mapeamento de operadores e no aviso de
privacidade.

Para confiabilidade de producao, TURN continua sendo a evolucao correta.
`coturn` e software livre, mas precisa de uma maquina com IP publico, UDP/TCP
acessivel e banda. Suas credenciais devem ser temporarias, geradas pelo
backend; credenciais permanentes no JavaScript transformariam o servidor em
um relay abusavel. Fontes:
[coturn](https://github.com/coturn/coturn) e
[TURN REST API do coturn](https://github.com/coturn/coturn/blob/master/README.turnserver).

## Por que coturn, Jitsi ou LiveKit nao cabem no Web Service da Render

A Render aceita WebSocket, mas um Web Service publica uma unica porta HTTP.
Outras portas ficam apenas na rede privada, e Private Services nao sao
alcancaveis pelos navegadores na internet. Isso atende perfeitamente a
sinalizacao, mas nao a um TURN ou SFU, que precisa receber trafego de midia e
UDP diretamente. Fontes oficiais:
[Web Services](https://render.com/docs/web-services),
[WebSockets](https://render.com/docs/websocket) e
[Private Services](https://render.com/docs/private-services).

Por isso:

- coturn dentro da Render nao oferece um endpoint TURN publico utilizavel;
- Jitsi Meet e LiveKit exigem portas UDP de midia e sao grandes demais para
  este MVP 1:1;
- mediasoup, Janus e Pion sao blocos para construir/operar um servidor de
  midia, nao hospedagem gratuita;
- retransmitir chunks de `MediaRecorder` pelo Action Cable transfere toda a
  banda para Rails/PostgreSQL, aumenta latencia e custo e nao deve ser
  retomado.

Open source elimina licenca, nao o custo de CPU, IP publico e banda.

## Limites atuais da Render

- O tipo gratuito de Web Service tem 512 MB de RAM e 0,1 CPU.
- Servicos gratuitos podem suspender apos 15 minutos sem requisicao HTTP ou
  mensagem WebSocket, reiniciar a qualquer momento e usam filesystem efemero.
- O PostgreSQL gratuito tem 256 MB/0,1 CPU e expira 30 dias depois de criado.
  Depois disso, manter os dados exige upgrade; recriar o banco perde a
  continuidade e nao e aceitavel para dados de pacientes.
- O trafego de WebSocket conta como saida, mas a sinalizacao P2P e pequena.
  Se a midia passasse pelo servidor, o consumo seria varias ordens de
  grandeza maior.

Fontes oficiais:
[Free instances](https://render.com/docs/free),
[tipos de instancia](https://render.com/docs/compute-plans),
[primeiro deploy e expiracao do PostgreSQL](https://render.com/docs/your-first-deploy)
e [banda de saida](https://render.com/docs/outbound-bandwidth).

Conclusao de custo:

- sem pagar um provedor de video: sim;
- demonstracao temporaria com Web Service e banco gratuitos: sim;
- producao continua, confiavel e toda dentro da Render a custo total zero:
  nao, principalmente pela expiracao do banco e pelas garantias do plano
  gratuito;
- producao na Render sem SaaS de video: sim, pagando apenas a infraestrutura
  persistente necessaria para a aplicacao e o banco; TURN, se exigido, fica
  fora da Render.

## Auditoria da sala de video e microfone

### Pontos positivos

- A midia nao toca Rails nem PostgreSQL.
- A conexao WebRTC usa o fluxo de `perfect negotiation` e trickle ICE.
- Ha fallback para video sem audio, audio sem video e recepcao sem midia
  local.
- As restricoes pedem cancelamento de eco, supressao de ruido e ganho
  automatico.
- A qualidade preferida (640x360, 15 fps, com limite de 720p/24 fps) e
  prudente para redes e dispositivos modestos.
- O canal autentica o usuario e isola o stream pela consulta.
- O diagnostico `?debug=1` usa `getStats()` sem gravar o conteudo da chamada.
- A especificacao atual permite que os participantes testem a sala fora do
  horario. `Appointment#video_room_accessible?` implementa esse acesso
  permanente para consultas de video nao canceladas; o parametro
  `force_testing` hoje nao muda o resultado.

### Lacunas antes de considerar a sala robusta

1. **Sem TURN.** A chamada pode nao conectar em redes restritivas. Para o
   MVP/demo, manter STUN-only com mensagem clara e fallback telefonico. Para
   uso clinico real, medir falhas e orcar coturn externo ou TURN gerenciado.
2. **Nao existe teste real de duas pontas.** Os testes Ruby validam acesso e
   relay de sinalizacao, mas nao camera, microfone, autoplay, ICE, Safari/iOS
   ou a exibicao da faixa remota. E necessario um roteiro automatizado com
   APIs WebRTC simuladas e uma matriz manual com dois dispositivos/redes.
3. **Autoplay remoto e silenciosamente ignorado.** `play().catch(() => {})`
   pode esconder um bloqueio do navegador. A UI deve oferecer um botao
   explicito para iniciar audio/video quando `play()` for rejeitado.
4. **Ciclo de vida do Action Cable.** O controller cancela a subscription,
   mas nao chama `consumer.disconnect()`. Entrar e sair repetidamente pode
   deixar WebSockets/monitores vivos ate coleta de lixo.
5. **Multiplas abas/dispositivos.** Cada pagina mantem um unico
   `RTCPeerConnection`, mas o canal transmite para todos os clientes da sala.
   Duas abas do mesmo participante podem negociar com a ponta errada ou fazer
   um `participant_left` apagar um participante ainda conectado. O MVP deve
   limitar uma sessao ativa por papel/consulta ou enderecar sinais a um
   `client_id` selecionado.
6. **Payload e frequencia do canal.** O tipo e filtrado, mas campos extras,
   tamanho e taxa nao sao. Um participante autenticado pode inflar o banco do
   Solid Cable. Aceitar somente as chaves esperadas e impor limites.
7. **Retencao de sinalizacao.** Solid Cable guarda os broadcasts por um dia.
   Isso inclui SDP, candidatos ICE, nome e identificador do remetente. Para
   sinalizacao efemera, reduzir a retencao e evitar esses dados em logs.
8. **Camadas visuais — resolvido em 2026-08-06.** O gradiente cobria o video
   remoto. A pilha agora e explicita: fundo `z-0`, video e placeholder `z-10`,
   preview local e controles `z-20`. Um teste de regressao verifica essas
   camadas na pagina da sala.
9. **Botao de configuracoes sem acao.** Nao ha selecao de camera, microfone,
   saida de audio nem troca de camera frontal/traseira. Para o primeiro corte,
   remover o botao morto ou implementar a selecao incrementalmente.
10. **Estado dos controles.** Camera/microfone ausentes deixam os botoes com
    estado visual inicialmente ativo. Eles devem refletir as tracks existentes
    e exibir orientacao por tipo de erro de permissao.

## Deploy e seguranca encontrados no repositorio

O projeto ja tem Dockerfile de producao, precompilacao de assets, health check
`/up`, Puma/Thruster e `db:prepare` no entrypoint. `config/database.yml`
permite que primary, cache, queue e cable usem a mesma `DATABASE_URL`, o que e
uma simplificacao valida para o MVP.

Antes de publicar:

- configurar `DATABASE_URL`, `SECRET_KEY_BASE` (ou `RAILS_MASTER_KEY`) e
  `APP_HOST`;
- validar HTTPS/WSS e configurar Rails para o proxy TLS da Render
  (`assume_ssl`/`force_ssl` conforme a estrategia); `getUserMedia()` nao
  funciona em origem HTTP comum;
- nao depender do disco local da instancia para uploads;
- decidir se Solid Queue sera realmente executado; hoje o plugin no Puma so
  liga com `SOLID_QUEUE_IN_PUMA=1`;
- criar configuracao reproduzivel de deploy (`render.yaml`) depois que o
  desenho de banco/plano estiver decidido.

Checagens executadas nesta analise:

- `bin/rubocop`: 153 arquivos, sem ofensas;
- `node --check app/javascript/controllers/video_room_controller.js`: OK;
- eager load/`zeitwerk:check` em configuracao de producao: OK;
- `bundle exec brakeman`: sem alertas de codigo;
- `git diff --check`: OK;
- `bin/rails test`: nao executou porque nao existe PostgreSQL local ativo;
- `bin/bundler-audit check`: encontrou dependencias vulneraveis no lockfile,
  inclusive Puma 7.2.0, Rack 3.2.5, Devise 5.0.3,
  `rack-session` 2.1.1 e `websocket-driver` 0.8.0. Atualizar as dependencias e
  repetir toda a CI e bloqueador de deploy, especialmente por HTTP/WebSocket
  e autenticacao estarem no caminho da videochamada.

## Privacidade e exercicio profissional da Psicologia

Dados de saude sao dados pessoais sensiveis. A arquitetura P2P reduz o numero
de sistemas que recebem o conteudo da consulta, mas nao elimina obrigacoes de
LGPD, sigilo, seguranca, registro das operacoes, resposta a incidentes e
transferencia internacional. A Render nao oferece regiao brasileira; esse
tratamento fora do Brasil precisa de avaliacao juridica e contratual.

Para este projeto, a referencia profissional correta e a Psicologia, nao a
regra especifica de telemedicina do CFM. A Resolucao CFP 9/2024 regulamenta o
exercicio da Psicologia mediado por TDICs e atribui a profissional a avaliacao
da adequacao, privacidade, confidencialidade, identificacao, manejo de
urgencias e informacao contratual sobre os recursos tecnologicos usados.

Recomendacoes para o MVP:

- nao gravar audio ou video por padrao;
- obter e registrar ciencia/consentimento sobre atendimento remoto e recursos
  tecnologicos;
- manter um plano de queda da chamada e de urgencia/emergencia;
- exibir identidade e CRP do profissional;
- documentar STUN, P2P, ausencia de gravacao, riscos de conectividade e
  operadores externos no aviso de privacidade;
- nao persistir SDP/candidatos ICE alem do estritamente necessario;
- revisar a base legal, o contrato/DPA da Render e a transferencia
  internacional com assessoria juridica antes de operar com pacientes reais.

Fontes:
[LGPD](https://www.planalto.gov.br/ccivil_03/_ato2015-2018/2018/lei/l13709compilado.htm),
[Resolucao CFP 9/2024](https://atosoficiais.com.br/cfp/resolucao-do-exercicio-profissional-n-9-2024-regulamenta-o-exercicio-profissional-da-psicologia-mediado-por-tecnologias-digitais-da-informacao-e-da-comunicacao-tdics-em-territorio-nacional-e-revoga-as-resolucao-cfp-n%C2%BA-11-de-11-de-maio-de-2018-e-resolucao-cfp-n%C2%BA-04-de-26-de-marco-de-2020),
[orientacao do CFP sobre sigilo e gravacao](https://site.cfp.org.br/servicos/orientacao-e-etica/duvidas-frequentes-de-orientacao-e-etica/),
[ANPD: transferencia internacional](https://www.gov.br/anpd/pt-br/assuntos/assuntos-internacionais/transferencia-internacional-de-dados) e
[regioes da Render](https://render.com/docs/regions).

## Recomendacao incremental

1. Corrigir o lockfile vulneravel e rodar a CI com PostgreSQL.
2. Fechar os problemas locais restantes de autoplay, encerramento do consumer
   e payload do canal; a camada visual ja foi corrigida.
3. Criar testes do controller Stimulus/WebRTC e validar dois dispositivos em
   Chrome, Firefox e Safari, incluindo Wi-Fi versus 4G/5G.
4. Hospedar Rails + Action Cable na Render e manter WebRTC P2P + STUN para a
   demonstracao/MVP, sem relay e sem gravacao.
5. Oferecer fallback telefonico quando ICE falhar e medir a taxa de sucesso
   por tipo de rede, sem registrar IP ou conteudo desnecessario.
6. Se o produto passar a atender pacientes reais, usar infraestrutura
   persistente e adicionar TURN externo antes de prometer confiabilidade de
   teleconsulta. O software pode ser coturn; a maquina e a banda nao sao
   realisticamente gratuitas.
