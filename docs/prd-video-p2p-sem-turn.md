# PRD — Videochamada em producao: manter P2P puro, sem TURN

> **Superado por [`docs/adr/0001-video-relay-via-websocket.md`](adr/0001-video-relay-via-websocket.md)**
> (2026-07-18). A decisao de manter P2P sem TURN foi revista: dado que este
> projeto e um TCC com requisito de custo zero e tudo dentro do Render, e as
> unicas opcoes com TURN (gerenciado, VPS) exigem infra fora do Render, a
> nova decisao e abandonar WebRTC/ICE em favor de um relay de audio/video
> via ActionCable. A investigacao das secoes 1-3 abaixo (por que TURN dentro
> do Render e inviavel) continua valida e e a base da nova decisao.

## 1. Contexto

A sala de video da consulta (`app/javascript/controllers/video_room_controller.js` +
`app/channels/video_room_channel.rb`) usa WebRTC nativo do navegador. A
sinalizacao (SDP offer/answer, ICE candidates) passa pelo ActionCable
(`solid_cable`, ja funcional em producao). A midia (audio/video) e P2P direta
entre os dois navegadores, negociada via ICE com um unico servidor STUN
publico (`stun:stun.l.google.com:19302`).

### Bug reportado

Em producao no Render: um participante ve a propria camera (self-view local)
e o audio chega no outro lado, mas o **video nao chega para o outro
participante**.

### Causa provavel

Sem servidor TURN configurado (`TURN_URL`/`TURN_USERNAME`/`TURN_CREDENTIAL`
em `app/views/shared/video_rooms/_room.html.erb:25-27` caem no fallback vazio
`ENV.fetch(..., "")`), a negociacao ICE depende só de STUN. Quando um dos
participantes esta atras de NAT simetrico ou rede restritiva (comum em 4G,
redes corporativas, alguns roteadores residenciais), o caminho P2P que sobra
sustenta o audio (baixa banda, ~40-100kbps) mas nao o video (banda maior,
mais sensivel a perda de pacote/congestionamento).

## 2. Restricao de infraestrutura levantada e confirmada

Investigamos se um TURN server poderia rodar dentro do proprio Render (sem
depender de nenhum servico externo) e a resposta e nao, por limitacao de
plataforma, nao de codigo:

- O proxy publico do Render (Web Service) e HTTP/WebSocket-aware — ele
  termina TLS e só roteia requisicoes HTTP ou upgrades de WebSocket.
- TURN precisa ser alcancavel diretamente por UDP (e TCP/TLS) pela internet
  publica; nao ha passthrough de protocolo cru em Web Services.
- Private Services do Render aceitam qualquer protocolo/porta, mas só na
  rede interna entre servicos Render — nunca sao alcançaveis pelo navegador
  do usuario final.
- "TURN sobre TCP/443" (tecnica usada quando a rede do *cliente* bloqueia
  UDP) nao contorna isso: resolve o lado do cliente, nao resolve o Render
  recusar rotear um protocolo que nao e HTTP.
- Confirmado com a documentacao oficial do Render e com pedidos de feature
  ainda em aberto no forum da comunidade pedindo exatamente esse suporte
  (ver Fontes).

Conclusao: nao existe configuracao dentro do Render que deixe um TURN real
acessivel pelos navegadores de pacientes/profissionais.

## 3. Alternativas consideradas

| Opcao | Descricao | Motivo de rejeicao/aceite |
|---|---|---|
| TURN gerenciado (Twilio NTS, Cloudflare Calls, Metered.ca) | Servico terceirizado, free tier cobre uso baixo | Rejeitada — requisito do time e zero dependencia de servico externo |
| coturn em VPS propria | Self-hosted fora do Render (Hetzner, DigitalOcean, etc) | Rejeitada — requisito e tudo dentro do Render |
| Relay de video via ActionCable/WebSocket (MediaRecorder -> chunks -> MediaSource Extensions) | Abandona WebRTC/ICE, tunela midia pelo mesmo socket que ja funciona | Rejeitada — latencia de segundos, todo trafego de video passa a correr pelo unico servidor Rails (custo de banda/CPU, nao escala), qualidade pior. Inaceitavel para consulta medica ao vivo |
| **P2P puro, sem TURN (manter como esta)** | Nenhuma mudanca de codigo | **Escolhida** — ver secao 4 |

## 4. Decisao

Manter a arquitetura atual: **WebRTC P2P com STUN publico, sem TURN**.
Nenhuma mudanca de codigo agora.

### Trade-off aceito conscientemente

Por estatistica de mercado, conexoes P2P sem TURN falham em ~15-20% das
chamadas reais (par de usuarios onde ao menos um esta atras de NAT
simetrico/rede restritiva). Nesses casos o padrao esperado e o do bug
reportado: audio ok, video quebrado para um ou ambos os lados. Isso e
aceito como limitacao conhecida da versao atual, nao como bug a corrigir
agora.

## 5. Gatilhos para reavaliar

Revisitar esta decisao (voltando a considerar TURN gerenciado ou VPS
propria, unicas opcoes tecnicamente viaveis) se:

- Reclamacoes de video quebrado em consulta virarem recorrentes.
- O volume de consultas simultaneas crescer a ponto do ~15-20% de falha
  virar um numero absoluto de pacientes/profissionais afetados relevante.
- Custo de um TURN gerenciado (free tier ou baixo uso) deixar de ser um
  argumento contra, dado o baixo custo relativo frente ao impacto clinico.

## 6. Fora de escopo

- Trocar o transporte de midia para passar pelo servidor Rails (secao 3).
- Qualquer infraestrutura fora do Render (VPS, servico gerenciado) — fica
  registrado aqui como opcao valida e already-descartada, nao como algo a
  implementar nesta rodada.

## Fontes

- [Private Services – Render Docs](https://render.com/docs/private-services)
- [WebSockets on Render – Render Docs](https://render.com/docs/websocket)
- [Allow connecting to non-HTTP services from outside Render — Render Feature Requests](https://feedback.render.com/features/p/allow-connecting-to-non-http-services-from-outside-render)
- [Webrtc/udp server possible (the render.com server will be the central peer)? — Render Community](https://render.discourse.group/t/webrtc-udp-server-possible-the-render-com-server-will-be-the-central-peer/4109)

## Referencia cruzada

Ver `docs/especificacao-requisitos.md`, secao 5.3 (Pendente), item
"TURN para video em redes restritas" — este PRD documenta a decisao de
manter esse item pendente por ora e o porque.
