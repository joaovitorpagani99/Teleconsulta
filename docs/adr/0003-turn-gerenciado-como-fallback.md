---
status: accepted
---

# Adicionar TURN gerenciado como fallback do WebRTC P2P

A sala continua usando WebRTC P2P para preservar baixa latencia e evitar que a midia passe pelo Rails, mas passa a obter credenciais TURN temporarias no backend para conectar pares bloqueados por CGNAT, NAT simetrico ou firewall. A conexao direta segue preferida pelo ICE; o relay e usado apenas quando necessario, com o token permanente do provedor restrito ao servidor e credenciais de curta duracao entregues somente a participantes autorizados da consulta.

## Consequencias

- A aplicacao ganha uma dependencia externa de TURN e consumo de banda quando o relay for selecionado.
- A Render continua transportando apenas HTML e sinalizacao Action Cable, nao audio ou video.
- Sem configuracao TURN, o sistema degrada explicitamente para os STUN publicos existentes e avisa sobre conectividade limitada.
- A integracao inicial usa a API de credenciais do Cloudflare Realtime TURN, isolada em `VideoRooms::IceServers` para permitir troca futura do provedor.
