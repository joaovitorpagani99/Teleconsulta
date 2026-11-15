# Deploy no Droplet

Servidor: `143.244.154.84`. Os serviços são administrados por Docker Compose
em `/opt/telemedicina`, com a configuração de `compose.production.yml`.
Endereço: https://soul-tele.duckdns.org.

O registro DNS aponta para o IP do Droplet. O Caddy atende nas portas 80 e 443,
redireciona HTTP para HTTPS e renova o certificado automaticamente. Seus dados
persistem nos volumes `caddy_data` e `caddy_config`. O Rails só é acessível pela
rede interna dos containers e recebe `HTTPS_ENABLED=1`. O `.env` define
`APP_HOST=soul-tele.duckdns.org`. Não é necessário token DuckDNS no servidor.

O arquivo `.env` existe somente no servidor, com permissão `600`. Contém
`POSTGRES_PASSWORD`, `SECRET_KEY_BASE`, `SEED_PROFESSIONAL_PASSWORD` e `APP_HOST`.
As senhas são geradas aleatoriamente. Não adicionar esse arquivo ao Git.
O pool usa cinco conexões para comportar os três threads de trabalho e as
duas conexões adicionais exigidas pelo Solid Queue.

## Operação

```bash
ssh root@143.244.154.84
cd /opt/telemedicina
docker compose ps
docker compose logs --tail=100 web
docker compose exec web bin/rails console
```

O PostgreSQL fica acessível apenas pela rede interna dos containers. Os bancos
principal, cache, fila e Action Cable são separados. Os volumes `postgres_data`
e `uploads` persistem entre recriações dos containers. Não executar
`docker compose down -v`, pois isso remove os volumes.

## Atualizar a aplicação

Um push na `main` aciona os dois provedores por caminhos independentes:

- **DigitalOcean:** a workflow `.github/workflows/ci.yml` aguarda testes, lint e
  verificações de segurança e publica uma imagem identificada pelo SHA.
- **Render:** o serviço existente `telemedicina-rails`, ligado à `main`, usa
  seu Auto-Deploy nativo. Não é necessário Deploy Hook nem secret da Render.
  A política de aguardar checks da CI é controlada no painel Render.

A execução manual da workflow publica somente na DigitalOcean. Para um deploy
manual na Render, use o painel do serviço.

Configuração no GitHub:

- Secrets `DO_DEPLOY_SSH_KEY` e `DO_DEPLOY_KNOWN_HOSTS`: chave dedicada ao deploy
  e identidade SSH conhecida do servidor.
- Variables `DO_DEPLOY_HOST` e `DO_DEPLOY_URL`: IP e origem HTTPS.

Não desative o Auto-Deploy da Render: ele é responsável pela publicação nesse
provedor. Acompanhe os resultados na Action e no painel Render separadamente.

Na máquina local, com Docker e SSH disponíveis:

```bash
image="telemedicina:$(git rev-parse HEAD)"
docker build -t "$image" .
DEPLOY_HOST=143.244.154.84 DEPLOY_URL=https://soul-tele.duckdns.org bin/deploy-digitalocean "$image"
```

O entrypoint executa `db:prepare` antes de iniciar o Rails. Em banco novo,
os seeds criam profissionais de demonstração usando a senha aleatória do
ambiente. As fixtures de teste não são importadas. A tarefa de demonstração
`after_party` não deve ser executada automaticamente: ela define senha fixa.

Os schemas de cache e fila foram alinhados às respectivas migrações de
2026-04-04. A versão antiga `1` causava `PG::DuplicateTable` no primeiro
`db:prepare`. Após a correção, a preparação foi executada novamente sem erro.

## Pendências para uso real

- Configurar SMTP para recuperação de senha.
- Configurar TURN para chamadas em redes restritas.
- Configurar e testar backups externos do PostgreSQL e dos arquivos enviados.

Use o endereço HTTPS para permitir câmera e microfone no navegador.

## Compatibilidade com Render

O serviço Render existente usa o runtime Ruby e o mesmo código Rails; não usa
o Compose nem o Caddy. Preserve seus comandos de build/start e variáveis.
O HTTPS é terminado pela própria plataforma. `RENDER_EXTERNAL_HOSTNAME`
ativa a configuração HTTPS do Rails e fornece o domínio padrão dos links.
`APP_HOST` substitui esse domínio quando houver domínio personalizado;
`HTTPS_ENABLED=0` desativa explicitamente a suposição de HTTPS, se necessário.
Na DigitalOcean, o Compose define `HTTPS_ENABLED=1`.

Preserve as variáveis de banco e `SECRET_KEY_BASE` de cada ambiente. O plugin
Solid Queue só inicia quando `SOLID_QUEUE_IN_PUMA=1`; nesse caso configure
`RAILS_MAX_THREADS` com pelo menos 5.

Os bancos e arquivos dos provedores são independentes. Fazer deploy nos dois
não replica pacientes, profissionais ou consultas: uma troca com continuidade
dos dados exige migração ou uma estratégia de banco compartilhado.
