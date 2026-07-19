---
status: accepted — supersedes docs/adr/0001-video-relay-via-websocket.md
---

# Voltar para WebRTC P2P com STUN publico e abandonar o rele via WebSocket

## Contexto

A ADR 0001 trocou WebRTC P2P por um rele de audio/video via ActionCable,
partindo da premissa de que o bug de producao ("video nao chega, audio
chega") vinha da falta de um servidor TURN, e de que TURN nao roda dentro
do Render. A parte sobre o Render continua correta. **A premissa sobre o
bug estava errada.**

Duas evidencias derrubaram a decisao:

1. **Uma versao anterior deste mesmo produto (React + NestJS, em
   `/home/pagani/Desktop/psi`) rodava no Render com WebRTC P2P e apenas
   STUN publico, sem TURN, e funcionava.** O backend so repassava
   sinalizacao por socket.io — midia nenhuma passava pelo servidor. Ou
   seja: o Render nunca foi obstaculo para WebRTC, porque **na arquitetura
   P2P o Render nao carrega midia**, so sinalizacao por WebSocket, que ele
   suporta plenamente. Os ~15-20% de falha citados na ADR 0001 eram
   estatistica de mercado, nao medicao deste sistema.

2. **A implementacao Rails do WebRTC tinha um defeito concreto na
   "perfect negotiation"**, suficiente para explicar a falha em producao
   sem invocar NAT:

   ```js
   this.ignoreOffer = !isPolitePeer && offerCollision  // setado…
   async acceptCandidate(candidate) {
     if (this.ignoreOffer) return                      // …e nunca mais limpo
   ```

   No padrao canonico do W3C, `ignoreOffer` suprime apenas o *erro* de
   `addIceCandidate`; o candidato continua sendo oferecido ao ICE. A versao
   Rails **descartava o candidato** e nunca resetava a flag — uma unica
   colisao de ofertas e aquela ponta parava de aceitar candidatos ICE para
   sempre. A versao React, ingenua demais para ter esse codigo, nao tinha
   como sofrer do mesmo problema.

Alem disso, o rele da ADR 0001 se mostrou inviavel na infraestrutura atual
por um motivo independente dos bugs de decodificacao: `config/cable.yml`
usa `solid_cable`, que **persiste cada broadcast como uma linha no
Postgres** (`solid_cable_messages.payload`), com `message_retention: 1.day`.
Com os parametros que estavam em producao (350kbps + audio, base64, dois
participantes), uma consulta de 50 minutos escreve ~415 MB no banco. O
Postgres free do Render tem 1 GB. Duas consultas e meia enchiam o banco.

A arquitetura da ADR 0001 movia o sistema de "o Render nao carrega midia"
para "o Render carrega toda a midia" — exatamente a direcao contraria a
restricao de plataforma que a motivou.

## Decisao

Voltar para **WebRTC P2P com STUN publico**, com a sinalizacao (offer,
answer, ice_candidate, ready) passando pelo `VideoRoomChannel`. O rele via
`media_chunk` e removido por completo.

A "perfect negotiation" e reimplementada seguindo o padrao canonico do W3C,
com as correcoes:

- `addIceCandidate` sempre e tentado; `ignoreOffer` suprime apenas o erro.
- Colisao so e considerada quando `description.type === "offer"` (antes,
  uma *answer* chegando era tratada como colisao).
- A `RTCPeerConnection` e criada preguicosamente, quando ha um peer na sala
  — evita emitir uma oferta na sala vazia e ficar preso em
  `have-local-offer`.
- O stream remoto e montado manualmente a partir de `event.track`, em vez
  de depender de `event.streams[0]`, que vem vazio em algumas negociacoes.

Os servidores STUN ficam declarados direto no codigo
(`ICE_SERVERS` em `video_room_controller.js`). Nao ha configuracao por
variavel de ambiente: STUN publico nao usa credencial, entao nao ha segredo
a proteger.

## Consequencias

- A midia volta a nao tocar o servidor: o Render carrega apenas sinalizacao
  (alguns KB por chamada), e o problema do Postgres desaparece junto.
- Latencia volta a ser de tempo real (~100ms), contra ~1-2s do rele.
- Permanece a limitacao classica do P2P sem TURN: pares em que ao menos um
  lado esta atras de NAT simetrico podem nao conectar. A evidencia empirica
  disponivel (a versao React em producao no Render) indica que isso e
  tolerave para este uso; se virar problema recorrente, a saida e um TURN
  gerenciado de tier gratuito.
- Se um dia um TURN for adicionado, suas credenciais **nao** devem ser
  hardcoded como os STUN: elas sao segredo e vazariam no bundle do cliente.

## Nota sobre solid_cable

O problema de volume descrito acima era causado pelo rele e some com ele.
`solid_cable` segue adequado para sinalizacao e Turbo Streams. Vale notar
que o Postgres free do Render **expira 30 dias apos a criacao** — foi o que
derrubou o banco apontado por `CACHE_DATABASE_URL` em 2026-07-18.
