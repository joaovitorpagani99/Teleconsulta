---
name: telemedicina-rails-project
description: Trabalhar no projeto Rails de telemedicina localizado em /home/pagani/Desktop/telemedicina. Use quando a tarefa envolver autenticacao com Devise, fluxo de paciente e profissional, agendamento e cancelamento de consultas, mensagens em tempo real, sala de video com Turbo/Stimulus/ActionCable, ou deploy na Render. Tambem use quando for importante seguir as convencoes locais do AGENTS.md e preservar o MVP com mudancas pequenas, incrementais e cobertas por teste.
---

# Telemedicina Rails Project

## Fluxo

1. Ler `AGENTS.md` e confirmar que a mudanca continua alinhada ao MVP.
2. Buscar implementacoes existentes antes de criar codigo novo.
3. Preferir CRUD simples, Rails convencional e Turbo/Stimulus em vez de JS complexo.
4. Fazer mudancas pequenas e considerar impacto em rotas, models, controllers, views e testes.
5. Rodar testes relevantes no final. Se a mudanca tocar comportamento central, preferir `bundle exec rails test`.

## Regras do Projeto

- Tratar o login como fluxo unico. O sistema identifica automaticamente o destino pelo `User#role`.
- Manter a separacao entre areas por namespace:
  `patient_area` em `/app/paciente`
  `professional_area` em `/app/profissional`
- Preservar a modelagem simples primeiro. Criar service object apenas quando a regra justificar.
- Nao introduzir login social ou fluxos paralelos de autenticacao sem pedido explicito.

## Areas Principais

- Autenticacao: Devise com cadastro em duas etapas (`account` e `profile`) em `Users::RegistrationsController`.
- Perfis: `User` possui `patient` e `professional`; o `role` define redirecionamento e autorizacao.
- Consultas: `Appointment` usa `session_mode` (`video_call`, `phone_call`) e `status` (`scheduled`, `cancelled`, `pending_acceptance`).
- Mensagens: listas e painel em tempo real entre paciente e profissional.
- Video: sala com Stimulus + ActionCable; signaling no canal e midia via WebRTC.

## Video e Tempo Real

- Tratar o signaling WebRTC como sensivel a corrida de estado. Ao mexer nele, revisar o controller de video por inteiro antes de simplificar.
- Em producao, `solid_cable` usa o banco `cable`; ler `references/render-production.md` antes de alterar deploy ou ActionCable.
- Quando houver relato de audio sem video entre redes diferentes, considerar falta de TURN antes de culpar apenas o controller.

## Referencias

- Ler `references/project-map.md` para mapa rapido do dominio, rotas e arquivos principais.
- Ler `references/render-production.md` ao mexer em Render, banco de producao, seeds, Solid Queue, Solid Cable ou WebRTC em producao.
