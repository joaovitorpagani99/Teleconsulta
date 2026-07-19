---
status: superseded by docs/adr/0002-volta-para-webrtc-p2p.md
---

# Substituir WebRTC P2P por relay de audio/video via WebSocket (ActionCable)

> **Revertida em 2026-07-18 pela [ADR 0002](0002-volta-para-webrtc-p2p.md).**
> A premissa central desta ADR — de que o bug de video exigia TURN — estava
> errada: uma versao anterior do produto rodava no Render com P2P e apenas
> STUN publico, e a falha real era um defeito na perfect negotiation. O
> levantamento sobre o Render nao rotear UDP/TCP continua valido, mas e
> irrelevante para P2P, onde a midia nao passa pelo servidor.

## Contexto

Em producao, video nao chega ao outro participante (audio ok) porque a
negociacao ICE depende so de STUN publico — sem TURN, ~15-20% das chamadas
falham quando um dos lados esta atras de NAT simetrico/rede restritiva.
`docs/prd-video-p2p-sem-turn.md` investigou TURN dentro do Render e concluiu
que e inviavel: o proxy publico de Web Services do Render so roteia
HTTP/WebSocket, nunca UDP/TCP cru — reconfirmado em 2026-07-18 (feature
requests "Support UDP" e "Allow connecting to non-HTTP services from outside
Render" seguem abertos, sem previsao). Este projeto e um TCC: custo zero e
tudo dentro do Render sao requisitos duros, o que elimina as duas unicas
opcoes tecnicamente viaveis com TURN (gerenciado ou VPS propria), ambas fora
do Render.

## Decisao

Abandonar WebRTC/ICE P2P. Audio e video passam a ser capturados com
`MediaRecorder`, enviados em pedacos pelo `VideoRoomChannel`
(ActionCable/solid_cable, ja em producao) e remontados do outro lado com
`MediaSource`/`SourceBuffer`. Audio migra junto com o video (nao fica em
WebRTC separado) para evitar dessincronia entre um transporte de baixa
latencia e um com atraso de segundos.

## Opcoes consideradas

- **TURN gerenciado free-tier** (Cloudflare Calls, Metered.ca) — rejeitado:
  servico roda fora do Render, ainda que sem custo em baixo volume.
- **coturn em VPS propria** — rejeitado: custo de hospedagem + fora do Render.
- **Manter P2P sem TURN (status quo do PRD anterior)** — rejeitado: bug
  reportado continua acontecendo.

## Consequencias

- Reescrita quase total de `app/javascript/controllers/video_room_controller.js`
  (hoje majoritariamente logica de `RTCPeerConnection`/ICE).
- Video e audio passam a consumir banda/CPU do servidor Rails proporcional ao
  numero de consultas simultaneas — antes era ~0 (media era P2P entre os
  navegadores). Escalar consultas simultaneas agora tem custo real de
  infraestrutura no Render.
- Latencia perceptivel (pelo menos 1-2s: gravar -> empacotar -> enviar ->
  desempacotar -> bufferizar), pior que WebRTC.
- Risco de incompatibilidade em Safari/iOS — suporte a `MediaSource` com
  WebM e historicamente fragil nesse navegador. Validar cedo em dispositivo
  iOS real antes de dar a funcionalidade como pronta.
