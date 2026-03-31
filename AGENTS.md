# AGENTS.md

## Contexto
Este repositório contém uma aplicação Rails de telemedicina em construção.

## Prioridade do momento
Implementar o MVP com:
1. autenticação
2. perfis de paciente e profissional
3. agendamento de consultas
4. cancelamento de consultas

## Como agir neste projeto
- Antes de criar código, verificar se já existe implementação parecida
- Respeitar convenções do Rails
- Evitar refatorações grandes sem necessidade
- Fazer mudanças pequenas e incrementais
- Sempre considerar impacto em rotas, models, controllers, views e testes

## Preferências de arquitetura
- CRUD simples primeiro
- Services apenas quando a regra realmente justificar
- Policies com Pundit para autorização
- Turbo/Stimulus preferidos a JS complexo

## Checklist para qualquer mudança
- A mudança está alinhada ao MVP?
- Existe teste ou deveria existir?
- A modelagem continua simples?
- O nome das entidades está consistente?